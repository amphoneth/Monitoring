#!/usr/bin/env python3
"""
Glances Monitoring - Auto Cleaner
Automatically archives and cleans old data based on retention period
Compatible with management console
"""

import os
import sys
import time
import signal
import logging
import mysql.connector
from datetime import datetime, timedelta

# Configure logging
LOG_DIR = os.getenv('LOG_DIR', '/var/log/glances-monitoring')
os.makedirs(LOG_DIR, exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(os.path.join(LOG_DIR, 'cleaner.log')),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# Database configuration
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', 3306)),
    'user': os.getenv('DB_USER', 'glances_user'),
    'password': os.getenv('DB_PASSWORD', '@m1n@psv'),
    'database': os.getenv('DB_NAME', 'glances_monitoring')
}

# Parse command line arguments
# Format: auto_cleaner.py [keep_period] [cleanup_interval_seconds]
# Example: auto_cleaner.py 7days 3600
keep_period_arg = sys.argv[1] if len(sys.argv) > 1 else '7days'
cleanup_interval_arg = int(sys.argv[2]) if len(sys.argv) > 2 else 3600

# Convert keep_period to days
def parse_keep_period(period_str):
    """Convert period string to days"""
    period_lower = period_str.lower()
    
    if 'min' in period_lower:
        # Extract minutes
        mins = int(''.join(filter(str.isdigit, period_lower)))
        return mins / 1440  # Convert to days
    elif 'hour' in period_lower or 'h' == period_lower[-1]:
        hours = int(''.join(filter(str.isdigit, period_lower)))
        return hours / 24
    elif 'day' in period_lower or 'd' == period_lower[-1]:
        return int(''.join(filter(str.isdigit, period_lower)))
    elif 'week' in period_lower or 'w' == period_lower[-1]:
        weeks = int(''.join(filter(str.isdigit, period_lower)))
        return weeks * 7
    elif 'month' in period_lower or 'm' == period_lower[-1]:
        months = int(''.join(filter(str.isdigit, period_lower)))
        return months * 30
    else:
        return 7  # Default to 7 days

KEEP_DAYS = parse_keep_period(keep_period_arg)
CLEANUP_INTERVAL = cleanup_interval_arg
DRY_RUN = os.getenv('DRY_RUN', 'false').lower() == 'true'

# Shutdown flag
shutdown_requested = False

def signal_handler(signum, frame):
    """Handle shutdown signals gracefully"""
    global shutdown_requested
    logger.info("\n🛑 Shutdown signal received...")
    shutdown_requested = True

class AutoCleaner:
    def __init__(self):
        self.db = None
        self.keep_days = KEEP_DAYS
        self.cleanup_interval = CLEANUP_INTERVAL
        self.dry_run = DRY_RUN
        
    def connect(self):
        """Connect to database"""
        try:
            self.db = mysql.connector.connect(**DB_CONFIG)
            logger.info("✅ Connected to MySQL Database")
            return True
        except mysql.connector.Error as err:
            logger.error(f"❌ Database connection failed: {err}")
            return False
    
    def ensure_archive_tables(self):
        """Create archive tables if they don't exist"""
        try:
            cursor = self.db.cursor()
            
            archive_tables = [
                "CREATE TABLE IF NOT EXISTS system_metrics_archive LIKE system_metrics",
                "CREATE TABLE IF NOT EXISTS disk_metrics_archive LIKE disk_metrics",
                "CREATE TABLE IF NOT EXISTS network_metrics_archive LIKE network_metrics",
                "CREATE TABLE IF NOT EXISTS process_metrics_archive LIKE process_metrics"
            ]
            
            for query in archive_tables:
                cursor.execute(query)
            
            self.db.commit()
            cursor.close()
            logger.info("✅ Archive tables verified/created")
            return True
            
        except mysql.connector.Error as err:
            logger.error(f"❌ Failed to create archive tables: {err}")
            return False
    
    def get_table_stats(self, table_name: str) -> dict:
        """Get statistics for a table"""
        try:
            cursor = self.db.cursor(dictionary=True)
            
            # Get record count
            cursor.execute(f"SELECT COUNT(*) as count FROM {table_name}")
            result = cursor.fetchone()
            count = result['count'] if result else 0
            
            # Get table size
            cursor.execute(f"""
                SELECT 
                    ROUND(((data_length + index_length) / 1024 / 1024), 2) AS size_mb
                FROM information_schema.TABLES
                WHERE table_schema = '{DB_CONFIG['database']}'
                AND table_name = '{table_name}'
            """)
            result = cursor.fetchone()
            size_mb = result['size_mb'] if result and result['size_mb'] else 0
            
            # Get oldest and newest records
            oldest = newest = None
            if count > 0:
                cursor.execute(f"""
                    SELECT 
                        MIN(collected_at) as oldest,
                        MAX(collected_at) as newest
                    FROM {table_name}
                """)
                result = cursor.fetchone()
                oldest = result['oldest']
                newest = result['newest']
            
            cursor.close()
            
            return {
                'count': count,
                'size_mb': size_mb,
                'oldest': oldest,
                'newest': newest
            }
            
        except mysql.connector.Error as err:
            logger.error(f"❌ Failed to get stats for {table_name}: {err}")
            return {'count': 0, 'size_mb': 0, 'oldest': None, 'newest': None}
    
    def archive_old_data(self, table_name: str, archive_table: str) -> int:
        """Archive old data from main table to archive table"""
        try:
            cursor = self.db.cursor()
            cutoff_date = datetime.now() - timedelta(days=self.keep_days)
            
            # Count records to archive
            cursor.execute(f"""
                SELECT COUNT(*) as count
                FROM {table_name}
                WHERE collected_at < %s
            """, (cutoff_date,))
            
            result = cursor.fetchone()
            count = result[0] if result else 0
            
            if count == 0:
                cursor.close()
                return 0
            
            if self.dry_run:
                logger.info(f"   [DRY RUN] Would archive {count:,} records from {table_name}")
                cursor.close()
                return count
            
            # Move to archive
            cursor.execute(f"""
                INSERT INTO {archive_table}
                SELECT * FROM {table_name}
                WHERE collected_at < %s
            """, (cutoff_date,))
            
            archived = cursor.rowcount
            
            # Delete from main table
            cursor.execute(f"""
                DELETE FROM {table_name}
                WHERE collected_at < %s
            """, (cutoff_date,))
            
            deleted = cursor.rowcount
            
            self.db.commit()
            cursor.close()
            
            logger.info(f"   ✅ {table_name}: Archived {archived:,} → Deleted {deleted:,} records")
            return deleted
            
        except mysql.connector.Error as err:
            logger.error(f"❌ Failed to archive {table_name}: {err}")
            self.db.rollback()
            return 0
    
    def optimize_tables(self, tables: list):
        """Optimize tables after cleanup"""
        try:
            cursor = self.db.cursor()
            
            for table in tables:
                if self.dry_run:
                    logger.info(f"   [DRY RUN] Would optimize {table}")
                else:
                    logger.info(f"   🔧 Optimizing {table}...")
                    cursor.execute(f"OPTIMIZE TABLE {table}")
            
            cursor.close()
            logger.info("✅ Table optimization complete")
            
        except mysql.connector.Error as err:
            logger.warning(f"⚠️  Optimization warning: {err}")
    
    def format_period(self):
        """Format keep period for display"""
        if self.keep_days < 1:
            hours = self.keep_days * 24
            if hours < 1:
                minutes = hours * 60
                return f"{int(minutes)} minutes"
            return f"{int(hours)} hours"
        elif self.keep_days < 7:
            return f"{int(self.keep_days)} days"
        elif self.keep_days < 30:
            weeks = self.keep_days / 7
            return f"{weeks:.1f} weeks"
        else:
            months = self.keep_days / 30
            return f"{months:.1f} months"
    
    def run_cleanup(self):
        """Run a single cleanup cycle"""
        logger.info("="*70)
        logger.info("🧹 Starting cleanup cycle...")
        logger.info(f"   Keep period: {self.format_period()}")
        logger.info(f"   Cutoff date: {datetime.now() - timedelta(days=self.keep_days)}")
        if self.dry_run:
            logger.info("   Mode: DRY RUN (no changes will be made)")
        logger.info("="*70)
        
        # Reconnect if needed
        if not self.db or not self.db.is_connected():
            if not self.connect():
                return False
        
        # Ensure archive tables exist
        if not self.ensure_archive_tables():
            return False
        
        # Get stats before cleanup
        logger.info("\n📊 Before Cleanup:")
        tables_to_clean = [
            'system_metrics',
            'disk_metrics',
            'network_metrics',
            'process_metrics'
        ]
        
        before_stats = {}
        for table in tables_to_clean:
            stats = self.get_table_stats(table)
            before_stats[table] = stats
            logger.info(f"   {table}: {stats['count']:,} records, {stats['size_mb']} MB")
        
        # Archive old data
        logger.info("\n🗄️  Archiving old data...")
        total_archived = 0
        
        archive_pairs = [
            ('system_metrics', 'system_metrics_archive'),
            ('disk_metrics', 'disk_metrics_archive'),
            ('network_metrics', 'network_metrics_archive'),
            ('process_metrics', 'process_metrics_archive')
        ]
        
        for main_table, archive_table in archive_pairs:
            archived = self.archive_old_data(main_table, archive_table)
            total_archived += archived
        
        # Optimize tables
        if total_archived > 0 and not self.dry_run:
            logger.info("\n🔧 Optimizing tables...")
            self.optimize_tables(tables_to_clean)
        
        # Get stats after cleanup
        logger.info("\n📊 After Cleanup:")
        for table in tables_to_clean:
            stats = self.get_table_stats(table)
            freed = before_stats[table]['size_mb'] - stats['size_mb']
            logger.info(
                f"   {table}: {stats['count']:,} records, "
                f"{stats['size_mb']} MB (freed {freed:.2f} MB)"
            )
        
        # Summary
        logger.info("\n" + "="*70)
        if self.dry_run:
            logger.info(f"✅ Dry run complete - would have processed {total_archived:,} records")
        else:
            logger.info(f"✅ Cleanup complete - processed {total_archived:,} records")
        
        # Format interval for display
        interval_mins = self.cleanup_interval / 60
        if interval_mins < 60:
            interval_str = f"{int(interval_mins)} minutes"
        else:
            interval_str = f"{interval_mins/60:.1f} hours"
        
        logger.info(f"   Next cleanup in {interval_str}")
        logger.info("="*70)
        
        return True
    
    def run(self):
        """Main loop - run cleanup periodically"""
        logger.info("\n" + "="*70)
        logger.info("🚀 Auto Cleaner Started")
        logger.info(f"   Keep period: {self.format_period()}")
        
        interval_mins = self.cleanup_interval / 60
        if interval_mins < 60:
            interval_str = f"{int(interval_mins)} minutes"
        else:
            interval_str = f"{interval_mins/60:.1f} hours"
        
        logger.info(f"   Cleanup interval: {interval_str}")
        logger.info(f"   Dry run: {self.dry_run}")
        logger.info(f"   Started at: {datetime.now()}")
        logger.info("="*70 + "\n")
        
        # Register signal handlers
        signal.signal(signal.SIGTERM, signal_handler)
        signal.signal(signal.SIGINT, signal_handler)
        
        # Initial cleanup
        self.run_cleanup()
        
        # Continuous loop
        while not shutdown_requested:
            try:
                # Sleep in small intervals to check for shutdown
                sleep_seconds = self.cleanup_interval
                for _ in range(sleep_seconds):
                    if shutdown_requested:
                        break
                    time.sleep(1)
                
                if not shutdown_requested:
                    self.run_cleanup()
                    
            except Exception as e:
                logger.error(f"❌ Error in cleanup cycle: {e}")
                time.sleep(60)  # Wait a bit before retrying
        
        # Cleanup
        logger.info("\n" + "="*70)
        logger.info("👋 Auto Cleaner stopped gracefully")
        logger.info(f"   Stopped at: {datetime.now()}")
        logger.info("="*70)
        
        if self.db and self.db.is_connected():
            self.db.close()


def main():
    """Main entry point"""
    cleaner = AutoCleaner()
    cleaner.run()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        logger.info("\n👋 Auto Cleaner stopped by user")
    except Exception as e:
        logger.error(f"❌ Fatal error: {e}")
        sys.exit(1)

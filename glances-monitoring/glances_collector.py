#!/usr/bin/env python3
"""
Glances Monitoring - Data Collector (Production)
Supports Glances API v2, v3, and v4
Optimized for reliability and performance
"""

import os
import sys
import time
import logging
import requests
import mysql.connector
from datetime import datetime
from typing import Optional, Dict, Any
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

# Configure logging
LOG_DIR = os.getenv('LOG_DIR', '/var/log/glances-monitoring')
os.makedirs(LOG_DIR, exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(os.path.join(LOG_DIR, 'collector.log')),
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
    'database': os.getenv('DB_NAME', 'glances_monitoring'),
    'autocommit': True
}

# Collection settings
COLLECTION_INTERVAL = int(os.getenv('COLLECTION_INTERVAL', 60))
REQUEST_TIMEOUT = int(os.getenv('REQUEST_TIMEOUT', 8))

# API version cache - persists across collection cycles
API_VERSION_CACHE = {}

# Create a session with retry logic
def create_session():
    """Create requests session with retry logic"""
    session = requests.Session()
    retry = Retry(
        total=2,
        backoff_factor=0.3,
        status_forcelist=[500, 502, 503, 504]
    )
    adapter = HTTPAdapter(max_retries=retry)
    session.mount('http://', adapter)
    session.mount('https://', adapter)
    return session

SESSION = create_session()


def get_db():
    """Get database connection"""
    try:
        return mysql.connector.connect(**DB_CONFIG)
    except mysql.connector.Error as err:
        logger.error(f"Database connection failed: {err}")
        return None


def detect_api_version(base_url: str) -> Optional[int]:
    """Detect which Glances API version the server supports"""
    # Check cache first
    if base_url in API_VERSION_CACHE:
        return API_VERSION_CACHE[base_url]
    
    logger.debug(f"Detecting API version for {base_url}")
    
    # Try versions 4, 3, 2 in order
    for version in [4, 3, 2]:
        try:
            test_url = f"{base_url}/api/{version}/system"
            response = SESSION.get(test_url, timeout=REQUEST_TIMEOUT)
            
            if response.status_code == 200:
                data = response.json()
                # Verify it's valid Glances data
                if isinstance(data, dict) and ('hostname' in data or 'os_name' in data):
                    logger.info(f"✓ Detected API v{version} for {base_url}")
                    API_VERSION_CACHE[base_url] = version
                    return version
                    
        except requests.exceptions.Timeout:
            logger.debug(f"Timeout testing API v{version} for {base_url}")
            continue
        except requests.exceptions.ConnectionError:
            logger.debug(f"Connection error testing API v{version} for {base_url}")
            continue
        except Exception as e:
            logger.debug(f"Error testing API v{version} for {base_url}: {e}")
            continue
    
    logger.error(f"❌ Could not detect working API version for {base_url}")
    return None


def fetch_glances_data(url: str, endpoint: str) -> Optional[Dict[Any, Any]]:
    """Fetch data from Glances API with version detection"""
    try:
        # Detect API version
        api_version = detect_api_version(url)
        
        if api_version is None:
            return None
        
        # Build full URL
        full_url = f"{url}/api/{api_version}/{endpoint}"
        
        response = SESSION.get(full_url, timeout=REQUEST_TIMEOUT)
        response.raise_for_status()
        return response.json()
        
    except requests.exceptions.Timeout:
        logger.warning(f"Timeout fetching {endpoint} from {url}")
        return None
    except requests.exceptions.ConnectionError:
        logger.warning(f"Connection error fetching {endpoint} from {url}")
        return None
    except requests.exceptions.RequestException as e:
        logger.warning(f"Request error fetching {endpoint} from {url}: {e}")
        return None
    except Exception as e:
        logger.error(f"Unexpected error fetching {endpoint} from {url}: {e}")
        return None


def collect_system_metrics(db, server_id: int, url: str) -> bool:
    """Collect system metrics (CPU, memory, load)"""
    try:
        # Fetch multiple endpoints
        cpu_data = fetch_glances_data(url, 'cpu')
        mem_data = fetch_glances_data(url, 'mem')
        load_data = fetch_glances_data(url, 'load')
        system_data = fetch_glances_data(url, 'system')
        
        if not all([cpu_data, mem_data]):
            logger.warning(f"Missing critical system data for server {server_id}")
            return False
        
        # Extract values
        cpu_percent = cpu_data.get('total', 0)
        mem_percent = mem_data.get('percent', 0)
        
        # Load average (might not exist on Windows)
        load_avg_1 = 0
        load_avg_5 = 0
        load_avg_15 = 0
        if load_data and isinstance(load_data, dict):
            if 'min1' in load_data:
                load_avg_1 = load_data.get('min1', 0)
                load_avg_5 = load_data.get('min5', 0)
                load_avg_15 = load_data.get('min15', 0)
        
        # Hostname
        hostname = 'unknown'
        if system_data and isinstance(system_data, dict):
            hostname = system_data.get('hostname', 'unknown')
        
        # Calculate disk usage (highest percentage)
        disk_percent = 0
        disk_data = fetch_glances_data(url, 'fs')
        if disk_data and isinstance(disk_data, list):
            for disk in disk_data:
                percent = disk.get('percent', 0)
                if percent > disk_percent:
                    disk_percent = percent
        
        # Insert into database
        cursor = db.cursor()
        cursor.execute("""
            INSERT INTO system_metrics (
                server_id, hostname, cpu_percent, memory_percent, 
                load_avg_1, load_avg_5, load_avg_15, disk_percent, collected_at
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, NOW())
        """, (
            server_id, hostname, cpu_percent, mem_percent,
            load_avg_1, load_avg_5, load_avg_15, disk_percent
        ))
        cursor.close()
        
        logger.info(f"✓ System: CPU={cpu_percent:.1f}% MEM={mem_percent:.1f}% DISK={disk_percent:.1f}%")
        return True
        
    except Exception as e:
        logger.error(f"Error collecting system metrics for server {server_id}: {e}")
        return False


def collect_disk_metrics(db, server_id: int, url: str) -> bool:
    """Collect disk/filesystem metrics"""
    try:
        data = fetch_glances_data(url, 'fs')
        if not data or not isinstance(data, list):
            return False
        
        cursor = db.cursor()
        collected_count = 0
        
        for disk in data:
            mount_point = disk.get('mnt_point', '/')
            device = disk.get('device_name', 'unknown')  # FIX: เพิ่ม device
            device_name = disk.get('device_name', 'unknown')
            fs_type = disk.get('fs_type', 'unknown')
            
            # Size in bytes, convert to GB
            total_bytes = disk.get('size', 0)
            used_bytes = disk.get('used', 0)
            
            total_gb = total_bytes / (1024**3) if total_bytes else 0
            used_gb = used_bytes / (1024**3) if used_bytes else 0
            percent = disk.get('percent', 0)
            
            # FIX: เพิ่ม device ในการ INSERT
            cursor.execute("""
                INSERT INTO disk_metrics (
                    server_id, mount_point, device, device_name, fs_type,
                    total_gb, used_gb, percent_used, collected_at
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, NOW())
            """, (
                server_id, mount_point, device, device_name, fs_type,
                total_gb, used_gb, percent
            ))
            collected_count += 1
        
        cursor.close()
        logger.info(f"✓ Disk: {collected_count} partitions")
        return True
        
    except Exception as e:
        logger.error(f"Error collecting disk metrics for server {server_id}: {e}")
        return False


def collect_network_metrics(db, server_id: int, url: str) -> bool:
    """Collect network interface metrics"""
    try:
        data = fetch_glances_data(url, 'network')
        if not data or not isinstance(data, list):
            return False
        
        cursor = db.cursor()
        collected_count = 0
        
        for interface in data:
            interface_name = interface.get('interface_name', 'unknown')
            
            # FIX: ใช้ค่าที่ถูกต้อง
            # rx/tx = total bytes since boot
            # cumulative_{rx,tx} = bytes per second (current rate)
            rx_bytes = interface.get('rx', 0)  # Total received
            tx_bytes = interface.get('tx', 0)  # Total sent
            
            # Rate metrics (bytes per second)
            bytes_recv = interface.get('cumulative_rx', rx_bytes)
            bytes_sent = interface.get('cumulative_tx', tx_bytes)
            
            # Errors
            rx_errors = interface.get('rx_errors', 0)
            tx_errors = interface.get('tx_errors', 0)
            
            cursor.execute("""
                INSERT INTO network_metrics (
                    server_id, interface_name, rx_bytes, tx_bytes,
                    bytes_received, bytes_sent, rx_errors, tx_errors, collected_at
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, NOW())
            """, (
                server_id, interface_name, rx_bytes, tx_bytes,
                bytes_recv, bytes_sent, rx_errors, tx_errors
            ))
            collected_count += 1
        
        cursor.close()
        logger.info(f"✓ Network: {collected_count} interfaces")
        return True
        
    except Exception as e:
        logger.error(f"Error collecting network metrics for server {server_id}: {e}")
        return False


def collect_process_metrics(db, server_id: int, url: str) -> bool:
    """Collect top process metrics"""
    try:
        data = fetch_glances_data(url, 'processlist')
        if not data or not isinstance(data, list):
            return False
        
        cursor = db.cursor()
        collected_count = 0
        
        # Limit to top 20 processes by CPU
        top_processes = sorted(data, key=lambda x: x.get('cpu_percent', 0), reverse=True)[:20]
        
        for process in top_processes:
            process_name = process.get('name', 'unknown')
            pid = process.get('pid', 0)
            cpu_percent = process.get('cpu_percent', 0)
            memory_percent = process.get('memory_percent', 0)
            username = process.get('username', 'unknown')
            status = process.get('status', 'unknown')  # FIX: เพิ่ม status
            
            # Skip system idle process
            if process_name.lower() in ['system idle process', 'idle']:
                continue
            
            # FIX: เพิ่ม status ในการ INSERT
            cursor.execute("""
                INSERT INTO process_metrics (
                    server_id, process_name, pid, cpu_percent,
                    memory_percent, username, status, collected_at
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, NOW())
            """, (
                server_id, process_name, pid, cpu_percent,
                memory_percent, username, status
            ))
            collected_count += 1
        
        cursor.close()
        logger.info(f"✓ Process: {collected_count} top processes")
        return True
        
    except Exception as e:
        logger.error(f"Error collecting process metrics for server {server_id}: {e}")
        return False


def get_active_servers(db):
    """Get list of active servers to monitor"""
    try:
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT id, name, url, type, os
            FROM servers
            WHERE is_active = 1
            ORDER BY id
        """)
        servers = cursor.fetchall()
        cursor.close()
        return servers
    except Exception as e:
        logger.error(f"Error getting active servers: {e}")
        return []


def collect_server_metrics(db, server: dict):
    """Collect all metrics for a single server"""
    server_id = server['id']
    server_name = server['name']
    url = server['url']
    
    logger.info(f"\n→ {server_name} ({server['os']})")
    
    success_count = 0
    
    # Collect all metric types
    if collect_system_metrics(db, server_id, url):
        success_count += 1
    
    if collect_disk_metrics(db, server_id, url):
        success_count += 1
    
    if collect_network_metrics(db, server_id, url):
        success_count += 1
    
    if collect_process_metrics(db, server_id, url):
        success_count += 1
    
    return success_count > 0


def collect_all_metrics():
    """Main collection loop"""
    db = get_db()
    if not db:
        logger.error("Failed to connect to database")
        return
    
    try:
        servers = get_active_servers(db)
        
        if not servers:
            logger.warning("No active servers to monitor")
            return
        
        logger.info(f"{'='*70}")
        logger.info(f"📊 Collecting metrics for {len(servers)} servers")
        logger.info(f"{'='*70}")
        
        success_count = 0
        fail_count = 0
        
        for server in servers:
            try:
                if collect_server_metrics(db, server):
                    success_count += 1
                else:
                    fail_count += 1
                    logger.warning(f"✗ Failed to collect from {server['name']}")
            except Exception as e:
                fail_count += 1
                logger.error(f"✗ Error with {server['name']}: {e}")
        
        logger.info(f"\n{'='*70}")
        logger.info(f"✅ Completed: {success_count} success, {fail_count} failed")
        logger.info(f"{'='*70}\n")
        
    except Exception as e:
        logger.error(f"Error in collection cycle: {e}")
    finally:
        if db:
            db.close()


def cleanup_old_data(db, days: int = 7):
    """Clean up old metrics data"""
    try:
        cursor = db.cursor()
        tables = ['system_metrics', 'disk_metrics', 'network_metrics', 'process_metrics']
        
        total_deleted = 0
        for table in tables:
            cursor.execute(f"""
                DELETE FROM {table}
                WHERE collected_at < DATE_SUB(NOW(), INTERVAL %s DAY)
            """, (days,))
            
            deleted = cursor.rowcount
            total_deleted += deleted
            if deleted > 0:
                logger.info(f"🧹 Cleaned {deleted} records from {table}")
        
        cursor.close()
        
        if total_deleted > 0:
            logger.info(f"🧹 Total cleaned: {total_deleted} records")
        
    except Exception as e:
        logger.error(f"Error cleaning up old data: {e}")


def main():
    """Main entry point"""
    logger.info("="*70)
    logger.info("🚀 Glances Monitoring Collector")
    logger.info(f"   Collection interval: {COLLECTION_INTERVAL}s")
    logger.info(f"   Request timeout: {REQUEST_TIMEOUT}s")
    logger.info(f"   Database: {DB_CONFIG['host']}:{DB_CONFIG['port']}")
    logger.info(f"   Multi-version API support: v2, v3, v4")
    logger.info("="*70)
    
    # Test database connection
    db = get_db()
    if not db:
        logger.error("❌ Database connection failed")
        sys.exit(1)
    
    logger.info("✅ Database connection successful")
    
    # Initial cleanup
    cleanup_old_data(db, days=7)
    db.close()
    
    # Main collection loop
    cycle = 0
    while True:
        try:
            cycle += 1
            logger.info(f"\n{'='*70}")
            logger.info(f"📈 Collection Cycle #{cycle} - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
            logger.info(f"{'='*70}")
            
            collect_all_metrics()
            
            # Cleanup every 6 hours
            if cycle % (360 // (COLLECTION_INTERVAL // 60)) == 0:
                db = get_db()
                if db:
                    logger.info("\n🧹 Running scheduled cleanup...")
                    cleanup_old_data(db, days=7)
                    db.close()
            
            logger.info(f"⏸  Next cycle in {COLLECTION_INTERVAL}s...")
            time.sleep(COLLECTION_INTERVAL)
            
        except KeyboardInterrupt:
            logger.info("\n\n👋 Collector stopped by user")
            break
        except Exception as e:
            logger.error(f"❌ Fatal error in main loop: {e}")
            logger.info("Waiting 60s before retry...")
            time.sleep(60)


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        logger.error(f"❌ Fatal error: {e}")
        sys.exit(1)
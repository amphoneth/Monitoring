#!/usr/bin/env python3
"""
Alert Manager for Glances Monitoring
Monitors thresholds and triggers alerts/cleanup based on .env config
FIXED: Check disk usage from disk_metrics table directly
AUTO-RESOLVE: Automatically resolves outdated alerts on startup
"""

import os
import sys
import time
import logging
import mysql.connector
from datetime import datetime
from dotenv import load_dotenv

load_dotenv()

# Logging
LOG_DIR = os.getenv('LOG_DIR', '/var/log/glances-monitoring')
os.makedirs(LOG_DIR, exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(os.path.join(LOG_DIR, 'alert_manager.log')),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# Database
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', 3306)),
    'user': os.getenv('DB_USER', 'glances_user'),
    'password': os.getenv('DB_PASSWORD', '@m1n@psv'),
    'database': os.getenv('DB_NAME', 'glances_monitoring'),
    'autocommit': True
}

# Thresholds from .env
CPU_WARNING = float(os.getenv('ALERT_CPU_WARNING', '75'))
CPU_CRITICAL = float(os.getenv('ALERT_CPU_CRITICAL', '90'))
MEM_WARNING = float(os.getenv('ALERT_MEMORY_WARNING', '75'))
MEM_CRITICAL = float(os.getenv('ALERT_MEMORY_CRITICAL', '85'))
DISK_WARNING = float(os.getenv('ALERT_DISK_WARNING', '75'))
DISK_CRITICAL = float(os.getenv('ALERT_DISK_CRITICAL', '90'))

CHECK_INTERVAL = int(os.getenv('ALERT_CHECK_INTERVAL', '60'))
ALERT_COOLDOWN = int(os.getenv('ALERT_COOLDOWN_MINUTES', '15')) * 60

# ✅ Important partitions to monitor (ignore snap, dev, loop, etc.)
IMPORTANT_PARTITIONS = ['/', '/home', '/var', '/opt', '/usr', '/boot', 'C:', 'D:', 'E:', 'C:\\', 'D:\\', 'E:\\']


def get_db():
    """Get database connection"""
    try:
        return mysql.connector.connect(**DB_CONFIG)
    except mysql.connector.Error as err:
        logger.error(f"Database connection failed: {err}")
        return None


def check_threshold(value, warning, critical):
    """Check if value exceeds thresholds"""
    if value >= critical:
        return 'critical'
    elif value >= warning:
        return 'warning'
    return 'ok'


def auto_resolve_outdated_alerts(db):
    """Auto-resolve alerts that have outdated thresholds"""
    try:
        cursor = db.cursor()
        resolved_count = 0
        
        # Resolve CPU alerts with old thresholds
        cursor.execute("""
            UPDATE alerts 
            SET is_resolved = 1, resolved_at = NOW()
            WHERE alert_type = 'CPU'
            AND is_resolved = 0
            AND threshold_value NOT IN (%s, %s)
        """, (CPU_WARNING, CPU_CRITICAL))
        resolved_count += cursor.rowcount
        
        # Resolve Memory alerts with old thresholds
        cursor.execute("""
            UPDATE alerts 
            SET is_resolved = 1, resolved_at = NOW()
            WHERE alert_type = 'Memory'
            AND is_resolved = 0
            AND threshold_value NOT IN (%s, %s)
        """, (MEM_WARNING, MEM_CRITICAL))
        resolved_count += cursor.rowcount
        
        # Resolve Disk alerts with old thresholds
        cursor.execute("""
            UPDATE alerts 
            SET is_resolved = 1, resolved_at = NOW()
            WHERE alert_type = 'Disk'
            AND is_resolved = 0
            AND threshold_value NOT IN (%s, %s)
        """, (DISK_WARNING, DISK_CRITICAL))
        resolved_count += cursor.rowcount
        
        if resolved_count > 0:
            logger.info(f"🧹 Auto-resolved {resolved_count} outdated alerts")
        
        cursor.close()
        
    except Exception as e:
        logger.error(f"Error auto-resolving alerts: {e}")


def get_latest_system_metrics(db):
    """Get latest CPU and Memory metrics for all active servers"""
    try:
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                s.id as server_id,
                s.name as server_name,
                s.os as server_os,
                sm.cpu_percent,
                sm.memory_percent,
                sm.collected_at
            FROM servers s
            LEFT JOIN (
                SELECT 
                    server_id, 
                    cpu_percent, 
                    memory_percent, 
                    collected_at
                FROM system_metrics sm1
                WHERE collected_at = (
                    SELECT MAX(collected_at)
                    FROM system_metrics sm2
                    WHERE sm2.server_id = sm1.server_id
                )
            ) sm ON s.id = sm.server_id
            WHERE s.is_active = 1
            AND sm.collected_at >= DATE_SUB(NOW(), INTERVAL 5 MINUTE)
        """)
        
        servers = cursor.fetchall()
        cursor.close()
        return servers
        
    except Exception as e:
        logger.error(f"Error getting system metrics: {e}")
        return []


def get_latest_disk_metrics(db):
    """Get latest disk metrics for all active servers (important partitions only)"""
    try:
        cursor = db.cursor(dictionary=True)
        
        # Build partition filter with proper escaping for Windows paths
        conditions = []
        for p in IMPORTANT_PARTITIONS:
            if '\\' in p:
                # For Windows paths with backslash, use LIKE and double-escape
                escaped = p.replace('\\', '\\\\')
                conditions.append(f"dm.mount_point = '{escaped}'")
            else:
                # For Unix paths, use simple equality
                conditions.append(f"dm.mount_point = '{p}'")
        
        partition_conditions = " OR ".join(conditions)
        
        cursor.execute(f"""
            SELECT 
                s.id as server_id,
                s.name as server_name,
                dm.mount_point,
                dm.percent_used,
                dm.collected_at
            FROM servers s
            JOIN disk_metrics dm ON s.id = dm.server_id
            WHERE s.is_active = 1
            AND dm.collected_at = (
                SELECT MAX(collected_at)
                FROM disk_metrics dm2
                WHERE dm2.server_id = dm.server_id
                AND dm2.mount_point = dm.mount_point
            )
            AND ({partition_conditions})
            AND dm.collected_at >= DATE_SUB(NOW(), INTERVAL 5 MINUTE)
            ORDER BY dm.percent_used DESC
        """)
        
        disks = cursor.fetchall()
        cursor.close()
        return disks
        
    except Exception as e:
        logger.error(f"Error getting disk metrics: {e}")
        return []


def check_system_alerts(servers):
    """Check CPU and Memory alerts"""
    alerts = []
    
    for server in servers:
        server_id = server['server_id']
        server_name = server['server_name']
        
        cpu = float(server['cpu_percent'] or 0)
        mem = float(server['memory_percent'] or 0)
        
        # Check CPU
        cpu_status = check_threshold(cpu, CPU_WARNING, CPU_CRITICAL)
        if cpu_status != 'ok':
            alerts.append({
                'server_id': server_id,
                'server_name': server_name,
                'metric': 'CPU',
                'value': cpu,
                'level': cpu_status,
                'threshold': CPU_CRITICAL if cpu_status == 'critical' else CPU_WARNING,
                'details': None
            })
        
        # Check Memory
        mem_status = check_threshold(mem, MEM_WARNING, MEM_CRITICAL)
        if mem_status != 'ok':
            alerts.append({
                'server_id': server_id,
                'server_name': server_name,
                'metric': 'Memory',
                'value': mem,
                'level': mem_status,
                'threshold': MEM_CRITICAL if mem_status == 'critical' else MEM_WARNING,
                'details': None
            })
    
    return alerts


def check_disk_alerts(disks):
    """Check disk alerts for important partitions"""
    alerts = []
    
    for disk in disks:
        server_id = disk['server_id']
        server_name = disk['server_name']
        mount_point = disk['mount_point']
        usage = float(disk['percent_used'] or 0)
        
        # Check Disk
        disk_status = check_threshold(usage, DISK_WARNING, DISK_CRITICAL)
        if disk_status != 'ok':
            alerts.append({
                'server_id': server_id,
                'server_name': server_name,
                'metric': 'Disk',
                'value': usage,
                'level': disk_status,
                'threshold': DISK_CRITICAL if disk_status == 'critical' else DISK_WARNING,
                'details': mount_point  # ✅ Include mount point
            })
    
    return alerts


def save_alerts(db, alerts):
    """Save alerts to database"""
    if not alerts:
        return
    
    try:
        cursor = db.cursor()
        
        for alert in alerts:
            # For disk alerts, include mount_point in uniqueness check
            if alert['metric'] == 'Disk' and alert['details']:
                # Check if similar disk alert exists for this specific mount point
                cursor.execute("""
                    SELECT id FROM alerts 
                    WHERE server_id = %s 
                    AND alert_type = %s
                    AND message LIKE %s
                    AND is_resolved = 0
                    AND created_at >= DATE_SUB(NOW(), INTERVAL 15 MINUTE)
                    LIMIT 1
                """, (alert['server_id'], alert['metric'], f"%{alert['details']}%"))
            else:
                # Regular check for CPU/Memory
                cursor.execute("""
                    SELECT id FROM alerts 
                    WHERE server_id = %s 
                    AND alert_type = %s
                    AND is_resolved = 0
                    AND created_at >= DATE_SUB(NOW(), INTERVAL 15 MINUTE)
                    LIMIT 1
                """, (alert['server_id'], alert['metric']))
            
            existing = cursor.fetchone()
            
            # Only insert if no recent similar alert
            if not existing:
                # Build message
                if alert['details']:
                    message = f"{alert['server_name']} {alert['metric']} ({alert['details']}) at {alert['value']:.1f}% (threshold: {alert['threshold']}%)"
                else:
                    message = f"{alert['server_name']} {alert['metric']} at {alert['value']:.1f}% (threshold: {alert['threshold']}%)"
                
                cursor.execute("""
                    INSERT INTO alerts (
                        server_id, 
                        alert_type, 
                        severity,
                        metric_value, 
                        threshold_value, 
                        message,
                        is_resolved,
                        created_at
                    ) VALUES (%s, %s, %s, %s, %s, %s, 0, NOW())
                """, (
                    alert['server_id'],
                    alert['metric'],
                    alert['level'],
                    alert['value'],
                    alert['threshold'],
                    message
                ))
                
                logger.info(f"   💾 Saved alert: {message}")
        
        cursor.close()
        
    except Exception as e:
        logger.error(f"Error saving alerts: {e}")


def trigger_cleanup(server_id, server_name, mount_point):
    """Trigger cleanup for a specific server"""
    logger.warning(f"🧹 CRITICAL: Triggering cleanup for {server_name} ({mount_point})")
    
    # You can implement actual cleanup logic here
    # For example: SSH to server and run cleanup commands
    # Or call auto_cleaner with specific server ID
    
    # For now, just log it
    logger.info(f"   Cleanup would run for server_id={server_id}, mount={mount_point}")


def main():
    """Main monitoring loop"""
    logger.info("="*70)
    logger.info("🚨 Alert Manager Started (FIXED VERSION + AUTO-RESOLVE)")
    logger.info(f"   Thresholds - CPU: {CPU_WARNING}/{CPU_CRITICAL}%")
    logger.info(f"   Thresholds - MEM: {MEM_WARNING}/{MEM_CRITICAL}%")
    logger.info(f"   Thresholds - DISK: {DISK_WARNING}/{DISK_CRITICAL}%")
    logger.info(f"   Important partitions: {', '.join(IMPORTANT_PARTITIONS)}")
    logger.info(f"   Check interval: {CHECK_INTERVAL}s")
    logger.info("="*70)
    
    # Auto-resolve outdated alerts on startup
    db_startup = get_db()
    if db_startup:
        auto_resolve_outdated_alerts(db_startup)
        db_startup.close()
    
    # Main loop
    cycle = 0
    last_alert_time = {}
    
    while True:
        try:
            cycle += 1
            logger.info(f"\n{'='*70}")
            logger.info(f"🔍 Check Cycle #{cycle} - {datetime.now().strftime('%H:%M:%S')}")
            
            db = get_db()
            if not db:
                logger.error("Database connection failed, retrying...")
                time.sleep(60)
                continue
            
            # Get latest system metrics (CPU, Memory)
            servers = get_latest_system_metrics(db)
            logger.info(f"📊 Checking {len(servers)} servers (CPU/Memory)")
            
            # Get latest disk metrics
            disks = get_latest_disk_metrics(db)
            logger.info(f"💿 Checking {len(disks)} disk partitions")
            
            # Check for alerts
            system_alerts = check_system_alerts(servers)
            disk_alerts = check_disk_alerts(disks)
            all_alerts = system_alerts + disk_alerts
            
            if all_alerts:
                logger.warning(f"\n⚠️  ALERTS DETECTED: {len(all_alerts)}")
                
                for alert in all_alerts:
                    # Create unique alert key
                    if alert['details']:
                        alert_key = f"{alert['server_id']}_{alert['metric']}_{alert['details']}"
                    else:
                        alert_key = f"{alert['server_id']}_{alert['metric']}"
                    
                    current_time = time.time()
                    
                    # Check cooldown
                    if alert_key in last_alert_time:
                        if current_time - last_alert_time[alert_key] < ALERT_COOLDOWN:
                            logger.debug(f"   Skipping {alert_key} (cooldown)")
                            continue
                    
                    # Log alert
                    level_emoji = "🔴" if alert['level'] == 'critical' else "🟡"
                    detail_str = f" ({alert['details']})" if alert['details'] else ""
                    logger.warning(
                        f"   {level_emoji} {alert['server_name']} | "
                        f"{alert['metric']}{detail_str}: {alert['value']:.1f}% "
                        f"(threshold: {alert['threshold']}%)"
                    )
                    
                    # Update last alert time
                    last_alert_time[alert_key] = current_time
                    
                    # Trigger cleanup if disk is critical
                    if alert['metric'] == 'Disk' and alert['level'] == 'critical':
                        trigger_cleanup(alert['server_id'], alert['server_name'], alert['details'])
                
                # Save to database
                save_alerts(db, all_alerts)
                
            else:
                logger.info("✅ All systems normal")
            
            db.close()
            
            logger.info(f"⏸  Next check in {CHECK_INTERVAL}s")
            time.sleep(CHECK_INTERVAL)
            
        except KeyboardInterrupt:
            logger.info("\n\n👋 Alert Manager stopped by user")
            break
        except Exception as e:
            logger.error(f"❌ Error in main loop: {e}")
            time.sleep(60)


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        logger.error(f"❌ Fatal error: {e}")
        sys.exit(1)
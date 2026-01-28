#!/usr/bin/env python3
"""
Glances Monitoring - REST API Server (COMPLETE VERSION)
"""

import os
import sys
import logging
import mysql.connector
from datetime import datetime
from flask import Flask, jsonify, request
from flask_cors import CORS
from dotenv import load_dotenv

load_dotenv()

# Configure logging
LOG_DIR = os.getenv('LOG_DIR', '/var/log/glances-monitoring')
os.makedirs(LOG_DIR, exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(os.path.join(LOG_DIR, 'api.log')),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# Database configuration
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', 3306)),
    'user': os.getenv('DB_USER', 'glances_user'),
    'password': os.getenv('DB_PASSWORD', ''),
    'database': os.getenv('DB_NAME', 'glances_monitoring'),
    'autocommit': True
}

# Flask app
app = Flask(__name__)
CORS(app)

def get_db():
    """Get database connection"""
    try:
        return mysql.connector.connect(**DB_CONFIG)
    except mysql.connector.Error as err:
        logger.error(f"Database connection failed: {err}")
        return None

@app.route('/api/health', methods=['GET'])
def health():
    """Health check endpoint"""
    try:
        db = get_db()
        if db:
            cursor = db.cursor()
            cursor.execute("SELECT 1")
            cursor.fetchone()
            cursor.close()
            db.close()
            return jsonify({
                'status': 'healthy',
                'timestamp': datetime.now().isoformat(),
                'database': 'connected'
            }), 200
        else:
            return jsonify({
                'status': 'unhealthy',
                'timestamp': datetime.now().isoformat(),
                'database': 'disconnected'
            }), 503
    except Exception as e:
        logger.error(f"Health check failed: {e}")
        return jsonify({'status': 'unhealthy', 'error': str(e)}), 503

@app.route('/api/servers', methods=['GET'])
def get_servers():
    """Get list of monitored servers"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT id, name, url, type, os, is_active
            FROM servers
            WHERE is_active = 1
            ORDER BY name
        """)
        
        servers = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(servers), 200
        
    except Exception as e:
        logger.error(f"Error getting servers: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/latest', methods=['GET'])
def get_latest():
    """Get latest metrics for all servers"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT 
                s.id as server_id,
                s.name as server_name,
                s.type as server_type,
                s.os as server_os,
                s.is_active as status,
                sm.hostname,
                sm.cpu_percent,
                sm.memory_percent,
                sm.disk_percent,
                sm.network_rx as network_rx_bytes,
                sm.network_tx as network_tx_bytes,
                sm.load_avg_1 as load_1min,
                sm.load_avg_5 as load_5min,
                sm.load_avg_15 as load_15min,
                sm.uptime,
                sm.collected_at as timestamp
            FROM servers s
            LEFT JOIN (
                SELECT server_id, MAX(collected_at) as max_ts
                FROM system_metrics
                GROUP BY server_id
            ) latest ON s.id = latest.server_id
            LEFT JOIN system_metrics sm ON s.id = sm.server_id 
                AND sm.collected_at = latest.max_ts
            WHERE s.is_active = 1
            ORDER BY s.name
        """)
        
        data = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(data), 200
        
    except Exception as e:
        logger.error(f"Error getting latest metrics: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/server/<int:server_id>/history', methods=['GET'])
def get_server_history(server_id):
    """Get historical metrics for a server"""
    try:
        hours = request.args.get('hours', default=24, type=int)
        
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT 
                collected_at as timestamp,
                cpu_percent,
                memory_percent,
                disk_percent,
                load_avg_1 as load_1min,
                load_avg_5 as load_5min,
                load_avg_15 as load_15min
            FROM system_metrics
            WHERE server_id = %s
            AND collected_at >= DATE_SUB(NOW(), INTERVAL %s HOUR)
            ORDER BY collected_at DESC
            LIMIT 1000
        """, (server_id, hours))
        
        data = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(data), 200
        
    except Exception as e:
        logger.error(f"Error getting server history: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/alerts/active', methods=['GET'])
def get_active_alerts():
    """Get active alerts"""
    try:
        limit = request.args.get('limit', default=100, type=int)
        
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT 
                a.id,
                a.server_id,
                s.name as server_name,
                s.os as server_os,
                a.alert_type as metric_type,
                a.severity as alert_level,
                a.metric_value,
                a.threshold_value,
                a.message as alert_message,
                a.created_at,
                a.resolved_at,
                a.is_resolved
            FROM alerts a
            JOIN servers s ON a.server_id = s.id
            WHERE a.is_resolved = 0
            ORDER BY 
                CASE a.severity
                    WHEN 'critical' THEN 1
                    WHEN 'warning' THEN 2
                    ELSE 3
                END,
                a.created_at DESC
            LIMIT %s
        """, (limit,))
        
        alerts = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(alerts), 200
        
    except Exception as e:
        logger.error(f"Error getting active alerts: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/alerts/summary', methods=['GET'])
def get_alerts_summary():
    """Get alerts summary"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("SELECT COUNT(*) as count FROM alerts WHERE is_resolved = 0")
        total = cursor.fetchone()['count']
        
        cursor.execute("""
            SELECT severity, COUNT(*) as count
            FROM alerts
            WHERE is_resolved = 0
            GROUP BY severity
        """)
        by_severity = {row['severity']: row['count'] for row in cursor.fetchall()}
        
        cursor.execute("""
            SELECT s.name, COUNT(*) as count
            FROM alerts a
            JOIN servers s ON a.server_id = s.id
            WHERE a.is_resolved = 0
            GROUP BY s.name
            ORDER BY count DESC
            LIMIT 10
        """)
        by_server = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({
            'total': total,
            'by_severity': {
                'critical': by_severity.get('critical', 0),
                'warning': by_severity.get('warning', 0),
                'info': by_severity.get('info', 0)
            },
            'by_server': by_server
        }), 200
        
    except Exception as e:
        logger.error(f"Error getting alerts summary: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/alerts/<int:alert_id>/resolve', methods=['POST'])
def resolve_alert(alert_id):
    """Resolve an alert"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor()
        cursor.execute("""
            UPDATE alerts
            SET is_resolved = 1, resolved_at = NOW()
            WHERE id = %s
        """, (alert_id,))
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True}), 200
        
    except Exception as e:
        logger.error(f"Error resolving alert: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/alerts/resolve-all', methods=['POST'])
def resolve_all_alerts():
    """Resolve all active alerts"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor()
        cursor.execute("""
            UPDATE alerts
            SET is_resolved = 1, resolved_at = NOW()
            WHERE is_resolved = 0
        """)
        
        affected = cursor.rowcount
        cursor.close()
        db.close()
        
        logger.info(f"Resolved {affected} alerts")
        
        return jsonify({
            'success': True,
            'message': f'Resolved {affected} alerts',
            'count': affected
        }), 200
        
    except Exception as e:
        logger.error(f"Error resolving all alerts: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/alerts/create-all', methods=['POST'])
def create_active_alerts():
    """Create alerts for servers exceeding thresholds"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        CPU_WARNING = float(os.getenv('ALERT_CPU_WARNING', '70'))
        CPU_CRITICAL = float(os.getenv('ALERT_CPU_CRITICAL', '90'))
        MEM_WARNING = float(os.getenv('ALERT_MEMORY_WARNING', '80'))
        MEM_CRITICAL = float(os.getenv('ALERT_MEMORY_CRITICAL', '95'))
        DISK_WARNING = float(os.getenv('ALERT_DISK_WARNING', '80'))
        DISK_CRITICAL = float(os.getenv('ALERT_DISK_CRITICAL', '90'))
        
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                s.id as server_id,
                s.name as server_name,
                sm.cpu_percent,
                sm.memory_percent,
                sm.disk_percent
            FROM servers s
            LEFT JOIN (
                SELECT server_id, cpu_percent, memory_percent, disk_percent, collected_at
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
        alerts_created = 0
        
        for server in servers:
            server_id = server['server_id']
            server_name = server['server_name']
            cpu = float(server['cpu_percent'] or 0)
            mem = float(server['memory_percent'] or 0)
            disk = float(server['disk_percent'] or 0)
            
            if cpu >= CPU_CRITICAL:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'CPU', 'critical', %s, %s, %s, 0, NOW())
                """, (server_id, cpu, CPU_CRITICAL, 
                      f"{server_name} CPU at {cpu:.1f}% (threshold: {CPU_CRITICAL}%)"))
                alerts_created += 1
            elif cpu >= CPU_WARNING:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'CPU', 'warning', %s, %s, %s, 0, NOW())
                """, (server_id, cpu, CPU_WARNING,
                      f"{server_name} CPU at {cpu:.1f}% (threshold: {CPU_WARNING}%)"))
                alerts_created += 1
            
            if mem >= MEM_CRITICAL:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'Memory', 'critical', %s, %s, %s, 0, NOW())
                """, (server_id, mem, MEM_CRITICAL,
                      f"{server_name} Memory at {mem:.1f}% (threshold: {MEM_CRITICAL}%)"))
                alerts_created += 1
            elif mem >= MEM_WARNING:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'Memory', 'warning', %s, %s, %s, 0, NOW())
                """, (server_id, mem, MEM_WARNING,
                      f"{server_name} Memory at {mem:.1f}% (threshold: {MEM_WARNING}%)"))
                alerts_created += 1
            
            if disk >= DISK_CRITICAL:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'Disk', 'critical', %s, %s, %s, 0, NOW())
                """, (server_id, disk, DISK_CRITICAL,
                      f"{server_name} Disk at {disk:.1f}% (threshold: {DISK_CRITICAL}%)"))
                alerts_created += 1
            elif disk >= DISK_WARNING:
                cursor.execute("""
                    INSERT INTO alerts (server_id, alert_type, severity, metric_value, 
                        threshold_value, message, is_resolved, created_at)
                    VALUES (%s, 'Disk', 'warning', %s, %s, %s, 0, NOW())
                """, (server_id, disk, DISK_WARNING,
                      f"{server_name} Disk at {disk:.1f}% (threshold: {DISK_WARNING}%)"))
                alerts_created += 1
        
        cursor.close()
        db.close()
        
        logger.info(f"Created {alerts_created} new alerts")
        
        return jsonify({
            'success': True,
            'message': f'Created {alerts_created} alerts',
            'count': alerts_created
        }), 200
        
    except Exception as e:
        logger.error(f"Error creating alerts: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/processes', methods=['GET'])
def get_all_processes():
    """Get latest processes for all servers"""
    try:
        limit = request.args.get('limit', default=20, type=int)
        server_id = request.args.get('server_id', type=int)
        
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        
        if server_id:
            cursor.execute("""
                SELECT pm.server_id, s.name as server_name, s.os as server_os,
                    pm.pid, pm.process_name, pm.username, pm.cpu_percent,
                    pm.memory_percent, pm.status, pm.collected_at as timestamp
                FROM process_metrics pm
                JOIN servers s ON pm.server_id = s.id
                WHERE pm.server_id = %s
                AND pm.collected_at = (
                    SELECT MAX(collected_at)
                    FROM process_metrics
                    WHERE server_id = %s
                )
                ORDER BY pm.cpu_percent DESC
                LIMIT %s
            """, (server_id, server_id, limit))
        else:
            cursor.execute("""
                SELECT pm.server_id, s.name as server_name, s.os as server_os,
                    pm.pid, pm.process_name, pm.username, pm.cpu_percent,
                    pm.memory_percent, pm.status, pm.collected_at as timestamp
                FROM process_metrics pm
                JOIN servers s ON pm.server_id = s.id
                JOIN (
                    SELECT server_id, MAX(collected_at) as max_ts
                    FROM process_metrics
                    GROUP BY server_id
                ) latest ON pm.server_id = latest.server_id 
                         AND pm.collected_at = latest.max_ts
                ORDER BY pm.cpu_percent DESC
                LIMIT %s
            """, (limit,))
        
        processes = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(processes), 200
        
    except Exception as e:
        logger.error(f"Error getting processes: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/disk/latest', methods=['GET'])
def get_disk_latest():
    """Get latest disk metrics"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT dm.server_id, s.name as server_name,
                ROUND(SUM(dm.used_gb) / NULLIF(SUM(dm.total_gb), 0) * 100, 2) as percent
            FROM disk_metrics dm
            JOIN servers s ON dm.server_id = s.id
            JOIN (
                SELECT server_id, MAX(collected_at) as max_ts
                FROM disk_metrics
                GROUP BY server_id
            ) latest ON dm.server_id = latest.server_id 
                     AND dm.collected_at = latest.max_ts
            WHERE s.is_active = 1
            GROUP BY dm.server_id, s.name
            ORDER BY s.name
        """)
        
        disks = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(disks), 200
        
    except Exception as e:
        logger.error(f"Error getting disk data: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/disk/details', methods=['GET'])
def get_disk_details():
    """Get detailed disk metrics"""
    try:
        server_id = request.args.get('server_id', type=int)
        
        if not server_id:
            return jsonify({'error': 'server_id required'}), 400
        
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        cursor.execute("""
            SELECT dm.mount_point, dm.device, dm.device_name,
                dm.total_gb, dm.used_gb,
                (dm.total_gb - dm.used_gb) as free_gb,
                dm.percent_used as percent
            FROM disk_metrics dm
            WHERE dm.server_id = %s
            AND dm.collected_at = (
                SELECT MAX(collected_at)
                FROM disk_metrics
                WHERE server_id = %s
            )
            ORDER BY dm.mount_point
        """, (server_id, server_id))
        
        disks = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(disks), 200
        
    except Exception as e:
        logger.error(f"Error getting disk details: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/network/latest', methods=['GET'])
def get_network_latest():
    """Get latest network metrics"""
    try:
        server_id = request.args.get('server_id', type=int)
        
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        
        if server_id:
            cursor.execute("""
                SELECT nm.server_id, s.name as server_name, nm.interface_name,
                    nm.bytes_sent, nm.bytes_received as bytes_recv,
                    nm.tx_errors, nm.rx_errors, nm.collected_at as timestamp
                FROM network_metrics nm
                JOIN servers s ON nm.server_id = s.id
                WHERE nm.server_id = %s
                AND nm.collected_at = (
                    SELECT MAX(collected_at)
                    FROM network_metrics
                    WHERE server_id = %s
                )
                ORDER BY nm.interface_name
            """, (server_id, server_id))
        else:
            cursor.execute("""
                SELECT nm.server_id, s.name as server_name, nm.interface_name,
                    nm.bytes_sent, nm.bytes_received as bytes_recv,
                    nm.tx_errors, nm.rx_errors, nm.collected_at as timestamp
                FROM network_metrics nm
                JOIN servers s ON nm.server_id = s.id
                JOIN (
                    SELECT server_id, interface_name, MAX(collected_at) as max_ts
                    FROM network_metrics
                    GROUP BY server_id, interface_name
                ) latest ON nm.server_id = latest.server_id 
                         AND nm.interface_name = latest.interface_name 
                         AND nm.collected_at = latest.max_ts
                WHERE s.is_active = 1
                ORDER BY s.name, nm.interface_name
            """)
        
        network = cursor.fetchall()
        cursor.close()
        db.close()
        
        return jsonify(network), 200
        
    except Exception as e:
        logger.error(f"Error getting network data: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/thresholds', methods=['GET'])
def get_thresholds():
    """Get monitoring thresholds"""
    try:
        thresholds = {
            'cpu': {
                'warning': float(os.getenv('ALERT_CPU_WARNING', '70')),
                'critical': float(os.getenv('ALERT_CPU_CRITICAL', '90'))
            },
            'memory': {
                'warning': float(os.getenv('ALERT_MEMORY_WARNING', '80')),
                'critical': float(os.getenv('ALERT_MEMORY_CRITICAL', '95'))
            },
            'disk': {
                'warning': float(os.getenv('ALERT_DISK_WARNING', '80')),
                'critical': float(os.getenv('ALERT_DISK_CRITICAL', '90'))
            },
            'load': {
                'warning': 4.0,
                'critical': 8.0
            }
        }
        
        return jsonify(thresholds), 200
        
    except Exception as e:
        logger.error(f"Error getting thresholds: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/stats', methods=['GET'])
def get_stats():
    """Get overall statistics"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("SELECT COUNT(*) as count FROM servers WHERE is_active = 1")
        total_servers = cursor.fetchone()['count']
        
        cursor.execute("SELECT COUNT(*) as count FROM system_metrics")
        total_metrics = cursor.fetchone()['count']
        
        cursor.execute("SELECT COUNT(*) as count FROM alerts")
        total_alerts = cursor.fetchone()['count']
        
        cursor.execute("SELECT COUNT(*) as count FROM alerts WHERE is_resolved = 0")
        active_alerts = cursor.fetchone()['count']
        
        cursor.close()
        db.close()
        
        return jsonify({
            'total_servers': total_servers,
            'total_metrics': total_metrics,
            'total_alerts': total_alerts,
            'active_alerts': active_alerts
        }), 200
        
    except Exception as e:
        logger.error(f"Error getting stats: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/api/summary', methods=['GET'])
def get_summary():
    """Get summary statistics"""
    try:
        db = get_db()
        if not db:
            return jsonify({'error': 'Database connection failed'}), 500
        
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                COUNT(DISTINCT s.id) as total_servers,
                COUNT(DISTINCT sm.server_id) as online,
                COALESCE(AVG(sm.cpu_percent), 0) as avg_cpu
            FROM servers s
            LEFT JOIN (
                SELECT sm1.server_id, sm1.cpu_percent
                FROM system_metrics sm1
                INNER JOIN (
                    SELECT server_id, MAX(collected_at) as max_ts
                    FROM system_metrics
                    GROUP BY server_id
                ) sm2 ON sm1.server_id = sm2.server_id 
                     AND sm1.collected_at = sm2.max_ts
            ) sm ON s.id = sm.server_id
            WHERE s.is_active = 1
        """)
        
        result = cursor.fetchone()
        
        alert_count = 0
        try:
            cursor.execute("SELECT COUNT(*) as alert_count FROM alerts WHERE is_resolved = 0")
            alert_result = cursor.fetchone()
            alert_count = alert_result['alert_count'] or 0
        except Exception as alert_error:
            logger.warning(f"Could not get alerts: {alert_error}")
        
        cursor.close()
        db.close()
        
        return jsonify({
            'total_servers': result['total_servers'] or 0,
            'online': result['online'] or 0,
            'avg_cpu': round(result['avg_cpu'] or 0, 1),
            'alerts': alert_count
        }), 200
        
    except Exception as e:
        logger.error(f"Error getting summary: {e}")
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    port = int(os.getenv('API_PORT', 5000))
    debug = os.getenv('FLASK_DEBUG', 'False').lower() == 'true'
    
    logger.info("=" * 70)
    logger.info("🚀 Glances Monitoring API Server")
    logger.info(f"   Port: {port}")
    logger.info(f"   Debug: {debug}")
    logger.info(f"   Database: {DB_CONFIG['host']}:{DB_CONFIG['port']}")
    logger.info("=" * 70)
    
    logger.info("\n📍 Registered Routes:")
    for rule in app.url_map.iter_rules():
        if rule.endpoint != 'static':
            methods = ','.join(sorted(rule.methods - {'HEAD', 'OPTIONS'}))
            logger.info(f"   {methods:7s} {rule.rule}")
    logger.info("=" * 70)
    
    app.run(host='0.0.0.0', port=port, debug=debug)

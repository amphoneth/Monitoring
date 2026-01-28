#!/bin/bash

# ==============================================
# Glances Monitoring System - Auto Installer
# Server IP: 10.0.66.111
# Version: 2.1
# Password: @m1n@psv (for all MySQL users)
# ==============================================

set -e

echo "======================================"
echo "Glances Monitoring - Auto Installer"
echo "Server IP: 10.0.66.111"
echo "======================================"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "❌ Please run as root (use sudo)"
    exit 1
fi

# Variables
INSTALL_DIR="/opt/glances-monitoring"
WEB_DIR="/var/www/glances-dashboard"
LOG_DIR="/var/log/glances-monitoring"
DB_NAME="glances_monitoring"
DB_USER="glances_user"
DB_PASS="@m1n@psv"
SERVER_IP="10.0.66.111"

echo "📦 Step 1: Installing required packages..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    mysql-server \
    nginx \
    glances \
    curl \
    ufw \
    net-tools \
    > /dev/null 2>&1

echo "✅ Packages installed successfully"
echo ""

echo "📁 Step 2: Creating directories..."
mkdir -p $INSTALL_DIR
mkdir -p $WEB_DIR
mkdir -p $LOG_DIR
echo "✅ Directories created"
echo ""

echo "🐍 Step 3: Setting up Python virtual environment..."
python3 -m venv $INSTALL_DIR/venv
source $INSTALL_DIR/venv/bin/activate
echo "✅ Virtual environment created"
echo ""

echo "📚 Step 4: Installing Python dependencies..."
pip install --upgrade pip > /dev/null 2>&1
pip install requests mysql-connector-python flask flask-cors python-dotenv > /dev/null 2>&1
echo "✅ Python packages installed"
echo ""

echo "🗄️  Step 5: Setting up MySQL database..."

# Stop MySQL temporarily for configuration
systemctl stop mysql

# Configure MySQL to accept connections
cat > /etc/mysql/mysql.conf.d/glances.cnf << 'EOF'
[mysqld]
bind-address = 127.0.0.1
max_connections = 200
EOF

# Start MySQL
systemctl start mysql

# Wait for MySQL to be ready
sleep 3

# Secure MySQL installation and create database
mysql << MYSQL_SCRIPT
-- Set root password
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '$DB_PASS';

-- Remove anonymous users
DELETE FROM mysql.user WHERE User='';

-- Remove test database
DROP DATABASE IF EXISTS test;

-- Flush privileges
FLUSH PRIVILEGES;

-- Create database
CREATE DATABASE IF NOT EXISTS $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Create user
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';

-- Grant privileges
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';

-- Flush privileges
FLUSH PRIVILEGES;
MYSQL_SCRIPT

echo "✅ Database created successfully"
echo "   Root password: $DB_PASS"
echo "   User password: $DB_PASS"

# Import schema if exists
if [ -f "mysql_schema_queries.sql" ]; then
    echo "📊 Importing database schema..."
    mysql -u root -p"$DB_PASS" $DB_NAME < mysql_schema_queries.sql
    echo "✅ Schema imported successfully"
else
    echo "⚠️  WARNING: mysql_schema_queries.sql not found"
    echo "   Creating basic schema..."
    
    # Create basic schema
    mysql -u root -p"$DB_PASS" $DB_NAME << 'SCHEMA_SQL'
-- Servers table
CREATE TABLE IF NOT EXISTS servers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    url VARCHAR(255) NOT NULL,
    type VARCHAR(50) NOT NULL,
    os VARCHAR(20) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_name (name),
    INDEX idx_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- System metrics table
CREATE TABLE IF NOT EXISTS system_metrics (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NOT NULL,
    cpu_percent DECIMAL(5,2),
    memory_percent DECIMAL(5,2),
    memory_used_mb BIGINT,
    memory_total_mb BIGINT,
    disk_percent DECIMAL(5,2),
    disk_used_gb BIGINT,
    disk_total_gb BIGINT,
    load_avg_1 DECIMAL(5,2),
    load_avg_5 DECIMAL(5,2),
    load_avg_15 DECIMAL(5,2),
    collected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_server_time (server_id, collected_at),
    INDEX idx_collected (collected_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Network metrics table
CREATE TABLE IF NOT EXISTS network_metrics (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NOT NULL,
    interface_name VARCHAR(50),
    bytes_sent BIGINT,
    bytes_received BIGINT,
    collected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_server_time (server_id, collected_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Disk metrics table
CREATE TABLE IF NOT EXISTS disk_metrics (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NOT NULL,
    mount_point VARCHAR(255),
    device_name VARCHAR(100),
    percent_used DECIMAL(5,2),
    used_gb DECIMAL(12,2),
    total_gb DECIMAL(12,2),
    collected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_server_time (server_id, collected_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Processes table
CREATE TABLE IF NOT EXISTS processes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NOT NULL,
    pid INT,
    name VARCHAR(255),
    cpu_percent DECIMAL(5,2),
    memory_percent DECIMAL(5,2),
    status VARCHAR(20),
    collected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_server_time (server_id, collected_at),
    INDEX idx_cpu (cpu_percent)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Alerts table
CREATE TABLE IF NOT EXISTS alerts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NOT NULL,
    alert_type VARCHAR(50) NOT NULL,
    severity VARCHAR(20) NOT NULL,
    message TEXT NOT NULL,
    metric_value DECIMAL(10,2),
    threshold_value DECIMAL(10,2),
    is_resolved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    FOREIGN KEY (server_id) REFERENCES servers(id) ON DELETE CASCADE,
    INDEX idx_server_resolved (server_id, is_resolved),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Server status view
CREATE OR REPLACE VIEW v_server_status AS
SELECT 
    s.id,
    s.name,
    s.type,
    s.os,
    s.url,
    s.is_active,
    sm.cpu_percent,
    sm.memory_percent,
    sm.disk_percent,
    sm.collected_at as last_update,
    CASE 
        WHEN sm.collected_at >= DATE_SUB(NOW(), INTERVAL 5 MINUTE) THEN 'online'
        ELSE 'offline'
    END as status
FROM servers s
LEFT JOIN (
    SELECT server_id, cpu_percent, memory_percent, disk_percent, collected_at
    FROM system_metrics
    WHERE (server_id, collected_at) IN (
        SELECT server_id, MAX(collected_at)
        FROM system_metrics
        GROUP BY server_id
    )
) sm ON s.id = sm.server_id
WHERE s.is_active = TRUE;

-- Latest metrics view
CREATE OR REPLACE VIEW v_latest_metrics AS
SELECT 
    s.id as server_id,
    s.name as server_name,
    s.type as server_type,
    s.os as server_os,
    sm.cpu_percent,
    sm.memory_percent,
    sm.memory_used_mb,
    sm.memory_total_mb,
    sm.disk_percent,
    sm.disk_used_gb,
    sm.disk_total_gb,
    sm.load_avg_1,
    sm.load_avg_5,
    sm.load_avg_15,
    nm.bytes_sent as network_sent,
    nm.bytes_received as network_received,
    sm.collected_at
FROM servers s
LEFT JOIN (
    SELECT * FROM system_metrics
    WHERE (server_id, collected_at) IN (
        SELECT server_id, MAX(collected_at)
        FROM system_metrics
        GROUP BY server_id
    )
) sm ON s.id = sm.server_id
LEFT JOIN (
    SELECT * FROM network_metrics
    WHERE (server_id, collected_at) IN (
        SELECT server_id, MAX(collected_at)
        FROM network_metrics
        GROUP BY server_id
    )
) nm ON s.id = nm.server_id
WHERE s.is_active = TRUE;
SCHEMA_SQL
    
    echo "✅ Basic schema created"
fi
echo ""

echo "⚙️  Step 6: Creating .env configuration..."
cat > $INSTALL_DIR/.env << 'EOF'
# ==============================================
# Glances Monitoring System - Configuration
# Server IP: 10.0.66.111
# ==============================================

# Database Configuration
MYSQL_HOST=localhost
MYSQL_PORT=3306
MYSQL_USER=glances_user
MYSQL_PASSWORD=@m1n@psv
MYSQL_DATABASE=glances_monitoring

# API Configuration
API_HOST=0.0.0.0
API_PORT=5000
API_DEBUG=False

# Glances Servers Configuration
# Format: name|url|type|os;name2|url2|type2|os2
# OS options: linux, windows
# Type: Any description (Web Server, Database Server, File Server, etc.)
#
# Monitor this server + Windows PC
GLANCES_SERVERS=Monitor-Server|http://10.0.66.111:61208|Monitoring Server|linux;Windows-PC|http://10.0.66.150:61209|Windows Workstation|windows

# Collection Configuration
COLLECTION_INTERVAL=60
TOP_PROCESSES_COUNT=20
EXCLUDED_NETWORK_INTERFACES=lo,docker0,veth

# Alert Thresholds
ALERT_CPU_THRESHOLD=80
ALERT_MEMORY_THRESHOLD=85
ALERT_DISK_THRESHOLD=90
ALERT_NETWORK_RX_THRESHOLD=100000000
ALERT_NETWORK_TX_THRESHOLD=100000000

# Alert Configuration
ALERT_COOLDOWN_MINUTES=15

# Data Retention
DATA_RETENTION_DAYS=30
CLEANUP_INTERVAL_HOURS=24
SERVER_OFFLINE_THRESHOLD_MINUTES=2

# Logging Configuration
LOG_LEVEL=INFO
LOG_FILE=/var/log/glances-monitoring/collector.log
LOG_MAX_BYTES=10485760
LOG_BACKUP_COUNT=5
API_LOG_FILE=/var/log/glances-monitoring/api.log

# Timezone
TZ=Asia/Bangkok

# Performance Tuning
MAX_CONCURRENT_CONNECTIONS=10
GLANCES_REQUEST_TIMEOUT=5
DB_POOL_SIZE=5
DB_POOL_MAX_OVERFLOW=10

# Feature Flags
COLLECT_SYSTEM_METRICS=true
COLLECT_DISK_METRICS=true
COLLECT_NETWORK_METRICS=true
COLLECT_PROCESS_METRICS=true

# Dashboard Configuration
DASHBOARD_REFRESH_INTERVAL=30000
CHART_DATA_POINTS=60
EOF

echo "✅ Configuration file created"
echo "   Password: @m1n@psv"
echo ""

echo "🔧 Step 7: Setting up Glances service..."
cat > /etc/systemd/system/glances.service << 'EOF'
[Unit]
Description=Glances System Monitoring
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/glances -w -B 0.0.0.0 -p 61208
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable glances > /dev/null 2>&1
systemctl start glances
echo "✅ Glances service configured and started"
echo ""

echo "🔧 Step 8: Creating systemd service for collector..."
cat > /etc/systemd/system/glances-collector.service << EOF
[Unit]
Description=Glances Monitoring Collector
After=network.target mysql.service glances.service
Requires=mysql.service

[Service]
Type=simple
User=root
WorkingDirectory=$INSTALL_DIR
Environment="PATH=$INSTALL_DIR/venv/bin"
EnvironmentFile=$INSTALL_DIR/.env
ExecStart=$INSTALL_DIR/venv/bin/python3 $INSTALL_DIR/glances_collector.py
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

echo "✅ Collector service created"
echo ""

echo "🔧 Step 9: Creating systemd service for API..."
cat > /etc/systemd/system/glances-api.service << EOF
[Unit]
Description=Glances Monitoring API
After=network.target mysql.service
Requires=mysql.service

[Service]
Type=simple
User=root
WorkingDirectory=$INSTALL_DIR
Environment="PATH=$INSTALL_DIR/venv/bin"
EnvironmentFile=$INSTALL_DIR/.env
ExecStart=$INSTALL_DIR/venv/bin/python3 $INSTALL_DIR/glances_api.py
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

echo "✅ API service created"
echo ""

echo "🌐 Step 10: Configuring Nginx..."
cat > /etc/nginx/sites-available/glances-dashboard << 'EOF'
server {
    listen 80;
    server_name 10.0.66.111 _;
    
    root /var/www/glances-dashboard;
    index index.html;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    
    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml text/javascript;
    
    location / {
        try_files $uri $uri/ =404;
    }
    
    # API Proxy
    location /api/ {
        proxy_pass http://127.0.0.1:5000/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # CORS headers
        add_header Access-Control-Allow-Origin *;
        add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
        add_header Access-Control-Allow-Headers 'DNT,User-Agent,X-Requested-With,If-Modified-Since,Cache-Control,Content-Type,Range';
    }
    
    # Access logs
    access_log /var/log/nginx/glances-dashboard-access.log;
    error_log /var/log/nginx/glances-dashboard-error.log;
}
EOF

# Enable site
ln -sf /etc/nginx/sites-available/glances-dashboard /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# Test nginx configuration
nginx -t
systemctl restart nginx

echo "✅ Nginx configured successfully"
echo ""

echo "🔒 Step 11: Configuring firewall..."
ufw --force enable > /dev/null 2>&1 || true
ufw allow 22/tcp > /dev/null 2>&1
ufw allow 80/tcp > /dev/null 2>&1
ufw allow 61208/tcp > /dev/null 2>&1
ufw --force reload > /dev/null 2>&1
echo "✅ Firewall configured (SSH:22, HTTP:80, Glances:61208)"
echo ""

echo "🔐 Step 12: Setting permissions..."
chown -R root:root $INSTALL_DIR
chown -R www-data:www-data $WEB_DIR
chmod -R 755 $WEB_DIR
chmod 600 $INSTALL_DIR/.env
chmod -R 755 $LOG_DIR
echo "✅ Permissions set"
echo ""

echo "🔄 Step 13: Reloading systemd..."
systemctl daemon-reload
echo "✅ Systemd reloaded"
echo ""

# Create setup guide HTML
echo "📄 Creating setup guide..."
cat > $WEB_DIR/index.html << 'HTMLEOF'
<!DOCTYPE html>
<html lang="th">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>NOC - Setup Guide</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: 'Inter', 'Segoe UI', sans-serif;
            background: #0a0e27;
            color: #e4e4e7;
            padding: 40px 20px;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background: rgba(15, 23, 42, 0.8);
            border-radius: 16px;
            padding: 40px;
            border: 1px solid rgba(59, 130, 246, 0.2);
        }
        h1 {
            font-size: 2.5em;
            background: linear-gradient(to right, #3b82f6, #10b981);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            margin-bottom: 30px;
        }
        .warning {
            background: rgba(251, 191, 36, 0.2);
            border: 2px solid #fbbf24;
            border-radius: 12px;
            padding: 20px;
            margin-bottom: 30px;
        }
        .step {
            background: rgba(59, 130, 246, 0.1);
            border-left: 4px solid #3b82f6;
            padding: 20px;
            margin-bottom: 20px;
            border-radius: 8px;
        }
        code {
            background: rgba(0, 0, 0, 0.5);
            padding: 4px 8px;
            border-radius: 4px;
            font-family: 'Courier New', monospace;
            color: #10b981;
        }
        pre {
            background: rgba(0, 0, 0, 0.5);
            padding: 15px;
            border-radius: 8px;
            overflow-x: auto;
            margin: 10px 0;
        }
        .success { color: #10b981; }
        .info { color: #3b82f6; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Glances Monitoring - Setup Guide</h1>
        
        <div class="warning">
            <h2 style="color: #fbbf24; margin-bottom: 10px;">⚙️ Configuration Required</h2>
            <p>The system is installed. Please complete the setup steps below.</p>
        </div>

        <div class="step">
            <h3 class="info">Step 1: Copy Python Scripts</h3>
            <pre>sudo cp glances_collector.py /opt/glances-monitoring/
sudo cp glances_api.py /opt/glances-monitoring/
sudo cp test_collector.py /opt/glances-monitoring/</pre>
        </div>

        <div class="step">
            <h3 class="info">Step 2: Test Configuration</h3>
            <pre>cd /opt/glances-monitoring
python test_collector.py</pre>
        </div>

        <div class="step">
            <h3 class="info">Step 3: Start Services</h3>
            <pre>sudo systemctl start glances-collector
sudo systemctl start glances-api
sudo systemctl enable glances-collector
sudo systemctl enable glances-api</pre>
        </div>

        <div class="step">
            <h3 class="info">Step 4: Copy Dashboard HTML</h3>
            <pre>sudo cp index.html /var/www/glances-dashboard/</pre>
        </div>

        <div class="step">
            <h3 class="info">Step 5: Verify Installation</h3>
            <pre># Check services
sudo systemctl status glances glances-collector glances-api

# Check API
curl http://10.0.66.111:5000/api/health
curl http://10.0.66.111:5000/api/servers

# View logs
sudo tail -f /var/log/glances-monitoring/collector.log</pre>
        </div>

        <div class="step">
            <h3 class="success">✅ Access Points</h3>
            <ul style="list-style: none; padding-left: 0; margin-top: 15px;">
                <li style="padding: 10px 0;">🌐 Dashboard: <code>http://10.0.66.111/</code></li>
                <li style="padding: 10px 0;">📊 Glances API: <code>http://10.0.66.111:61208</code></li>
                <li style="padding: 10px 0;">🔌 Flask API: <code>http://10.0.66.111/api/</code></li>
            </ul>
        </div>

        <div class="step">
            <h3 class="info">Database Info</h3>
            <ul style="list-style: none; padding-left: 0; margin-top: 15px;">
                <li style="padding: 5px 0;">Database: <code>glances_monitoring</code></li>
                <li style="padding: 5px 0;">User: <code>glances_user</code></li>
                <li style="padding: 5px 0;">Password: <code>@m1n@psv</code></li>
                <li style="padding: 5px 0;">Root Password: <code>@m1n@psv</code></li>
            </ul>
        </div>

        <div class="step">
            <h3 class="info">Configured Servers</h3>
            <ul style="list-style: none; padding-left: 0; margin-top: 15px;">
                <li style="padding: 5px 0;">🐧 Monitor-Server: <code>http://10.0.66.111:61208</code></li>
                <li style="padding: 5px 0;">🪟 Windows-PC: <code>http://10.0.66.150:61209</code></li>
            </ul>
        </div>
    </div>
</body>
</html>
HTMLEOF

chown www-data:www-data $WEB_DIR/index.html

echo ""
echo "======================================"
echo "✅ Installation Complete!"
echo "======================================"
echo ""
echo "📊 Server Information:"
echo "  IP Address: $SERVER_IP"
echo "  Setup Guide: http://$SERVER_IP/"
echo "  Glances API: http://$SERVER_IP:61208"
echo ""
echo "🗄️  Database Information:"
echo "  Database: $DB_NAME"
echo "  User: $DB_USER"
echo "  Root Password: $DB_PASS"
echo "  User Password: $DB_PASS"
echo ""
echo "📁 Important Paths:"
echo "  Application: $INSTALL_DIR"
echo "  Web Root: $WEB_DIR"
echo "  Logs: $LOG_DIR"
echo "  Config: $INSTALL_DIR/.env"
echo ""
echo "🖥️  Configured Servers:"
echo "  - Monitor-Server (Linux): http://10.0.66.111:61208"
echo "  - Windows-PC: http://10.0.66.150:61209"
echo ""
echo "======================================"
echo "📋 Next Steps:"
echo "======================================"
echo ""
echo "1️⃣  Copy Python scripts:"
echo "   sudo cp glances_collector.py $INSTALL_DIR/"
echo "   sudo cp glances_api.py $INSTALL_DIR/"
echo "   sudo cp test_collector.py $INSTALL_DIR/"
echo ""
echo "2️⃣  Test configuration:"
echo "   cd $INSTALL_DIR"
echo "   python test_collector.py"
echo ""
echo "3️⃣  Start services:"
echo "   sudo systemctl start glances-collector"
echo "   sudo systemctl start glances-api"
echo "   sudo systemctl enable glances-collector"
echo "   sudo systemctl enable glances-api"
echo ""
echo "4️⃣  Copy dashboard HTML:"
echo "   sudo cp index.html $WEB_DIR/"
echo ""
echo "5️⃣  Check status:"
echo "   sudo systemctl status glances-collector"
echo "   sudo tail -f $LOG_DIR/collector.log"
echo ""
echo "======================================"
echo "🔍 Useful Commands:"
echo "======================================"
echo ""
echo "# Test APIs"
echo "curl http://$SERVER_IP:61208/api/4/cpu"
echo "curl http://$SERVER_IP/api/health"
echo "curl http://$SERVER_IP/api/servers"
echo ""
echo "# View logs"
echo "sudo tail -f $LOG_DIR/collector.log"
echo "sudo journalctl -u glances-collector -f"
echo ""
echo "# Database access"
echo "mysql -u $DB_USER -p$DB_PASS $DB_NAME"
echo "mysql -u root -p$DB_PASS"
echo ""
echo "# Restart services"
echo "sudo systemctl restart glances glances-collector glances-api nginx"
echo ""
echo "======================================"
echo "📊 Current Service Status:"
echo "======================================"
echo ""

systemctl is-active --quiet glances && echo "  ✅ Glances: Running" || echo "  ❌ Glances: Not running"
systemctl is-active --quiet nginx && echo "  ✅ Nginx: Running" || echo "  ❌ Nginx: Not running"
systemctl is-active --quiet mysql && echo "  ✅ MySQL: Running" || echo "  ❌ MySQL: Not running"

if [ -f "$INSTALL_DIR/glances_collector.py" ]; then
    systemctl is-active --quiet glances-collector && echo "  ✅ Collector: Running" || echo "  ⚠️  Collector: Stopped (start with: systemctl start glances-collector)"
else
    echo "  ⏳ Collector: Waiting for glances_collector.py"
fi

if [ -f "$INSTALL_DIR/glances_api.py" ]; then
    systemctl is-active --quiet glances-api && echo "  ✅ API: Running" || echo "  ⚠️  API: Stopped (start with: systemctl start glances-api)"
else
    echo "  ⏳ API: Waiting for glances_api.py"
fi

echo ""
echo "======================================"
echo "🎉 Access your setup guide at:"
echo "   http://$SERVER_IP/"
echo "======================================"
echo ""
echo "🔑 MySQL Password (all users): $DB_PASS"
echo "💾 Configuration saved in: $INSTALL_DIR/.env"
echo "🎊 Installation completed successfully!"
echo ""
#!/bin/bash
# ==========================================
# Glances Monitoring Management Script
# Standalone Version with systemd support
# ==========================================
# Location: /opt/glances-monitoring/
# Usage: ./manage.sh [command]
# ==========================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
GRAY='\033[0;37m'
NC='\033[0m' # No Color

# Paths
SCRIPT_DIR="/opt/glances-monitoring"
DASHBOARD_DIR="/var/www/glances-dashboard"
LOG_DIR="/var/log/glances-monitoring"
COLLECTOR_LOG="$LOG_DIR/collector.log"
API_LOG="$LOG_DIR/api.log"
CLEANER_LOG="$LOG_DIR/cleaner.log"

# Systemd service names
SERVICE_COLLECTOR="glances-collector.service"
SERVICE_API="glances-api.service"
SERVICE_CLEANER="glances-cleaner.service"
SERVICE_ALERT="glances-alert.service"

# Python virtual environment (ถ้ามี)
VENV_PATH="$SCRIPT_DIR/venv"
if [ -d "$VENV_PATH" ]; then
    PYTHON="$VENV_PATH/bin/python3"
else
    PYTHON=$(which python3)
fi

# Database config
DB_USER="glances_user"
DB_PASS="@m1n@psv"
DB_NAME="glances_monitoring"

# ==========================================
# Functions
# ==========================================

banner() {
    clear
    echo -e "${CYAN}"
    echo "╔════════════════════════════════════════════════╗"
    echo "║   Glances Monitoring Management Console       ║"
    echo "║   Server: 10.0.66.111 (Standalone Mode)       ║"
    echo "╚════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

menu() {
    echo -e "${CYAN}📋 Main Menu:${NC}"
    echo ""
    echo -e "  ${GREEN}1)${NC} Start All Services      ${GRAY}(Collector + API + Cleaner)${NC}"
    echo -e "  ${RED}2)${NC} Stop All Services       ${GRAY}(Collector + API + Cleaner)${NC}"
    echo -e "  ${YELLOW}3)${NC} Restart All Services    ${GRAY}(Collector + API + Cleaner)${NC}"
    echo -e "  ${CYAN}4)${NC} Service Status          ${GRAY}(Check status)${NC}"
    echo ""
    echo -e "  ${MAGENTA}5)${NC} View Collector Logs     ${GRAY}(Last 50 lines)${NC}"
    echo -e "  ${MAGENTA}6)${NC} View API Logs           ${GRAY}(Last 50 lines)${NC}"
    echo -e "  ${MAGENTA}7)${NC} View Cleaner Logs       ${GRAY}(Last 50 lines)${NC}"
    echo -e "  ${MAGENTA}8)${NC} Monitor Logs (Live)     ${GRAY}(Real-time)${NC}"
    echo ""
    echo -e "  ${BLUE}9)${NC} 📡 Manage Servers         ${GRAY}(Add/Remove/Edit)${NC}"
    echo -e "  ${BLUE}10)${NC} List All Servers        ${GRAY}(Show all)${NC}"
    echo -e "  ${BLUE}11)${NC} Check Server Metrics    ${GRAY}(Verify data)${NC}"
    echo -e "  ${BLUE}12)${NC} Test Server Connection  ${GRAY}(Connectivity)${NC}"
    echo ""
    echo -e "  ${GREEN}13)${NC} 🗑️  Auto Cleaner Menu     ${GRAY}(Manage cleanup)${NC}"
    echo -e "  ${RED}17)${NC} 🚨 Alert Manager         ${GRAY}(Manage alerts)${NC}"
    echo -e "  ${GREEN}14)${NC} Open Dashboard          ${GRAY}(Browser)${NC}"
    echo -e "  ${YELLOW}15)${NC} Reload Configuration    ${GRAY}(Restart services)${NC}"
    echo -e "  ${RED}16)${NC} Clean Old Logs          ${GRAY}(Rotate logs)${NC}"
    echo ""
    echo -e "  ${GRAY}0)${NC} Exit"
    echo ""
}

cleaner_menu() {
    while true; do
        banner
        echo -e "${CYAN}🗑️  Auto Cleaner Management${NC}"
        echo -e "${GRAY}==================================================${NC}"
        echo ""
        
        # Check cleaner status via systemctl
        if systemctl is-active --quiet $SERVICE_CLEANER; then
            local uptime=$(systemctl show $SERVICE_CLEANER -p ActiveEnterTimestamp --value)
            echo -e "  Status: ${GREEN}✅ Running${NC}"
            echo -e "  Since: ${CYAN}$uptime${NC}"
        else
            echo -e "  Status: ${RED}❌ Not Running${NC}"
        fi
        echo ""
        
        echo -e "${CYAN}Options:${NC}"
        echo ""
        echo -e "  ${GREEN}1)${NC} Start Auto Cleaner      ${GRAY}(Run continuously)${NC}"
        echo -e "  ${RED}2)${NC} Stop Auto Cleaner       ${GRAY}(Stop service)${NC}"
        echo -e "  ${YELLOW}3)${NC} Restart Auto Cleaner    ${GRAY}(Restart service)${NC}"
        echo -e "  ${CYAN}4)${NC} View Cleaner Status     ${GRAY}(Check status)${NC}"
        echo -e "  ${MAGENTA}5)${NC} View Cleaner Logs       ${GRAY}(Last 50 lines)${NC}"
        echo ""
        echo -e "  ${GRAY}0)${NC} Back to Main Menu"
        echo ""
        
        read -p "Enter your choice: " choice
        
        case $choice in
            1)
                banner
                start_cleaner
                echo ""
                read -p "Press Enter to continue..."
                ;;
            2)
                banner
                stop_cleaner
                echo ""
                read -p "Press Enter to continue..."
                ;;
            3)
                banner
                echo -e "${YELLOW}🔄 Restarting Auto Cleaner...${NC}"
                systemctl restart $SERVICE_CLEANER
                sleep 2
                if systemctl is-active --quiet $SERVICE_CLEANER; then
                    echo -e "${GREEN}✅ Auto Cleaner restarted successfully${NC}"
                else
                    echo -e "${RED}❌ Failed to restart Auto Cleaner${NC}"
                fi
                echo ""
                read -p "Press Enter to continue..."
                ;;
            4)
                banner
                cleaner_status
                echo ""
                read -p "Press Enter to continue..."
                ;;
            5)
                banner
                view_logs "$CLEANER_LOG" 50
                echo ""
                read -p "Press Enter to continue..."
                ;;
            0)
                return
                ;;
            *)
                echo -e "${RED}❌ Invalid choice${NC}"
                sleep 2
                ;;
        esac
    done
}

server_menu() {
    while true; do
        banner
        echo -e "${CYAN}📡 Server Management${NC}"
        echo -e "${GRAY}==================================================${NC}"
        echo ""
        
        # Show current servers count
        local server_count=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT COUNT(*) FROM servers WHERE is_active=1;" 2>/dev/null)
        echo -e "  Active Servers: ${GREEN}$server_count${NC}"
        echo ""
        
        echo -e "${CYAN}Options:${NC}"
        echo ""
        echo -e "  ${GREEN}1)${NC} ➕ Add New Server        ${GRAY}(Add to monitoring)${NC}"
        echo -e "  ${RED}2)${NC} ➖ Remove Server         ${GRAY}(Delete from list)${NC}"
        echo -e "  ${YELLOW}3)${NC} 🔄 Enable/Disable Server ${GRAY}(Toggle active status)${NC}"
        echo -e "  ${BLUE}4)${NC} 📋 List All Servers      ${GRAY}(Show details)${NC}"
        echo -e "  ${CYAN}5)${NC} 🔌 Test Connection       ${GRAY}(Check connectivity)${NC}"
        echo ""
        echo -e "  ${GRAY}0)${NC} Back to Main Menu"
        echo ""
        
        read -p "Enter your choice: " choice
        
        case $choice in
            1)
                add_server
                ;;
            2)
                remove_server
                ;;
            3)
                toggle_server
                ;;
            4)
                list_servers
                echo ""
                read -p "Press Enter to continue..."
                ;;
            5)
                test_server_connection
                read -p "Press Enter to continue..."
                ;;
            0)
                return
                ;;
            *)
                echo -e "${RED}❌ Invalid choice${NC}"
                sleep 2
                ;;
        esac
    done
}

add_server() {
    banner
    echo -e "${CYAN}➕ Add New Server${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    # Input server details
    read -p "Enter server name [e.g., Server-188]: " server_name
    if [ -z "$server_name" ]; then
        echo -e "${RED}❌ Server name cannot be empty${NC}"
        sleep 2
        return
    fi
    
    read -p "Enter server IP address [e.g., 10.0.66.188]: " server_ip
    if [ -z "$server_ip" ]; then
        echo -e "${RED}❌ IP address cannot be empty${NC}"
        sleep 2
        return
    fi
    
    read -p "Enter Glances port [default: 61208]: " server_port
    server_port=${server_port:-61208}
    
    read -p "Enter server type [production/staging/development]: " server_type
    server_type=${server_type:-production}
    
    read -p "Enter OS [Linux/Windows/macOS]: " server_os
    server_os=${server_os:-Linux}
    
    local server_url="http://${server_ip}:${server_port}"
    
    echo ""
    echo -e "${YELLOW}📋 Server Details:${NC}"
    echo -e "  Name: ${CYAN}$server_name${NC}"
    echo -e "  URL:  ${CYAN}$server_url${NC}"
    echo -e "  Type: ${CYAN}$server_type${NC}"
    echo -e "  OS:   ${CYAN}$server_os${NC}"
    echo ""
    
    read -p "Confirm add this server? [y/N]: " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}❌ Cancelled${NC}"
        sleep 2
        return
    fi
    
    # Test connection first
    echo ""
    echo -e "${YELLOW}🔌 Testing connection to $server_url...${NC}"
    if curl -s --connect-timeout 5 "${server_url}/api/3/system" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Connection successful${NC}"
    else
        echo -e "${RED}⚠️  Cannot connect to server${NC}"
        echo -e "${YELLOW}   Make sure Glances is running: glances -w -p $server_port${NC}"
        read -p "Continue anyway? [y/N]: " force_add
        if [[ ! "$force_add" =~ ^[Yy]$ ]]; then
            echo -e "${YELLOW}❌ Cancelled${NC}"
            sleep 2
            return
        fi
    fi
    
    # Add to database
    echo ""
    echo -e "${YELLOW}💾 Adding to database...${NC}"
    
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << EOF
INSERT INTO servers (name, url, type, os, is_active) 
VALUES ('$server_name', '$server_url', '$server_type', '$server_os', 1);
EOF
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Server added successfully!${NC}"
        echo ""
        echo -e "${CYAN}💡 Next steps:${NC}"
        echo -e "   1. Restart services (Option 3 in main menu)"
        echo -e "   2. Check metrics after 2-3 minutes (Option 11)"
        echo -e "   3. View in dashboard (Option 14)"
    else
        echo -e "${RED}❌ Failed to add server${NC}"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

remove_server() {
    banner
    echo -e "${CYAN}➖ Remove Server${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    # Show all servers
    echo -e "${YELLOW}Current servers:${NC}"
    echo ""
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << 'EOF'
SELECT 
    id,
    name,
    url,
    type,
    CASE WHEN is_active = 1 THEN '✅' ELSE '❌' END AS active
FROM servers
ORDER BY id;
EOF
    
    echo ""
    read -p "Enter server ID to remove [or 0 to cancel]: " server_id
    
    if [ -z "$server_id" ] || [ "$server_id" = "0" ]; then
        echo -e "${YELLOW}❌ Cancelled${NC}"
        sleep 2
        return
    fi
    
    # Get server details
    local server_info=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT name, url FROM servers WHERE id=$server_id;" 2>/dev/null)
    
    if [ -z "$server_info" ]; then
        echo -e "${RED}❌ Server ID not found${NC}"
        sleep 2
        return
    fi
    
    echo ""
    echo -e "${RED}⚠️  WARNING: This will permanently delete:${NC}"
    echo -e "  Server: ${YELLOW}$server_info${NC}"
    echo -e "  ${RED}All historical data for this server will be removed!${NC}"
    echo ""
    
    read -p "Are you sure? Type 'DELETE' to confirm: " confirm
    if [ "$confirm" != "DELETE" ]; then
        echo -e "${YELLOW}❌ Cancelled${NC}"
        sleep 2
        return
    fi
    
    # Delete server and related data
    echo ""
    echo -e "${YELLOW}🗑️  Removing server and data...${NC}"
    
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << EOF
DELETE FROM system_metrics WHERE server_id = $server_id;
DELETE FROM disk_metrics WHERE server_id = $server_id;
DELETE FROM network_metrics WHERE server_id = $server_id;
DELETE FROM process_metrics WHERE server_id = $server_id;
DELETE FROM servers WHERE id = $server_id;
EOF
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Server removed successfully!${NC}"
        echo ""
        echo -e "${CYAN}💡 Restart services to apply changes (Option 3 in main menu)${NC}"
    else
        echo -e "${RED}❌ Failed to remove server${NC}"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

toggle_server() {
    banner
    echo -e "${CYAN}🔄 Enable/Disable Server${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    # Show all servers
    echo -e "${YELLOW}Current servers:${NC}"
    echo ""
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << 'EOF'
SELECT 
    id,
    name,
    url,
    CASE WHEN is_active = 1 THEN '✅ Active' ELSE '❌ Disabled' END AS status
FROM servers
ORDER BY id;
EOF
    
    echo ""
    read -p "Enter server ID to toggle [or 0 to cancel]: " server_id
    
    if [ -z "$server_id" ] || [ "$server_id" = "0" ]; then
        echo -e "${YELLOW}❌ Cancelled${NC}"
        sleep 2
        return
    fi
    
    # Toggle active status
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << EOF
UPDATE servers 
SET is_active = NOT is_active 
WHERE id = $server_id;
EOF
    
    if [ $? -eq 0 ]; then
        local new_status=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT is_active FROM servers WHERE id=$server_id;" 2>/dev/null)
        
        if [ "$new_status" = "1" ]; then
            echo -e "${GREEN}✅ Server enabled${NC}"
        else
            echo -e "${YELLOW}⚠️  Server disabled${NC}"
        fi
        
        echo ""
        echo -e "${CYAN}💡 Restart services to apply changes (Option 3 in main menu)${NC}"
    else
        echo -e "${RED}❌ Failed to toggle server status${NC}"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

start_collector() {
    echo -e "${YELLOW}🚀 Starting Collector...${NC}"
    
    if systemctl is-active --quiet $SERVICE_COLLECTOR; then
        echo -e "${YELLOW}⚠️  Collector is already running${NC}"
        return 0
    fi
    
    systemctl start $SERVICE_COLLECTOR
    sleep 2
    
    if systemctl is-active --quiet $SERVICE_COLLECTOR; then
        echo -e "${GREEN}✅ Collector started successfully${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to start Collector${NC}"
        echo -e "${YELLOW}   Check status: systemctl status $SERVICE_COLLECTOR${NC}"
        return 1
    fi
}

start_api() {
    echo -e "${YELLOW}🚀 Starting API...${NC}"
    
    if systemctl is-active --quiet $SERVICE_API; then
        echo -e "${YELLOW}⚠️  API is already running${NC}"
        return 0
    fi
    
    systemctl start $SERVICE_API
    sleep 3
    
    if systemctl is-active --quiet $SERVICE_API; then
        # Test API endpoint
        if curl -s http://localhost:5000/api/health > /dev/null 2>&1; then
            echo -e "${GREEN}✅ API started successfully${NC}"
            echo -e "${CYAN}   🌐 API URL: http://10.0.66.111:5000${NC}"
            return 0
        else
            echo -e "${YELLOW}⚠️  API started but not responding${NC}"
            echo -e "${YELLOW}   Check logs: journalctl -u $SERVICE_API -n 20${NC}"
            return 1
        fi
    else
        echo -e "${RED}❌ Failed to start API${NC}"
        echo -e "${YELLOW}   Check status: systemctl status $SERVICE_API${NC}"
        return 1
    fi
}

start_cleaner() {
    echo -e "${YELLOW}🚀 Starting Auto Cleaner...${NC}"
    
    if systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "${YELLOW}⚠️  Auto Cleaner is already running${NC}"
        return 0
    fi
    
    systemctl start $SERVICE_CLEANER
    sleep 2
    
    if systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "${GREEN}✅ Auto Cleaner started successfully${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to start Auto Cleaner${NC}"
        echo -e "${YELLOW}   Check status: systemctl status $SERVICE_CLEANER${NC}"
        return 1
    fi
}

stop_collector() {
    echo -e "${YELLOW}🛑 Stopping Collector...${NC}"
    
    if ! systemctl is-active --quiet $SERVICE_COLLECTOR; then
        echo -e "${YELLOW}⚠️  Collector is not running${NC}"
        return 0
    fi
    
    systemctl stop $SERVICE_COLLECTOR
    sleep 2
    
    if ! systemctl is-active --quiet $SERVICE_COLLECTOR; then
        echo -e "${GREEN}✅ Collector stopped${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to stop Collector${NC}"
        return 1
    fi
}

stop_api() {
    echo -e "${YELLOW}🛑 Stopping API...${NC}"
    
    if ! systemctl is-active --quiet $SERVICE_API; then
        echo -e "${YELLOW}⚠️  API is not running${NC}"
        return 0
    fi
    
    systemctl stop $SERVICE_API
    sleep 2
    
    if ! systemctl is-active --quiet $SERVICE_API; then
        echo -e "${GREEN}✅ API stopped${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to stop API${NC}"
        return 1
    fi
}

start_alert() {
    echo -e "${YELLOW}🚀 Starting Alert Manager...${NC}"
    
    if systemctl is-active --quiet $SERVICE_ALERT; then
        echo -e "${YELLOW}⚠️  Alert Manager is already running${NC}"
        return 0
    fi
    
    systemctl start $SERVICE_ALERT
    sleep 2
    
    if systemctl is-active --quiet $SERVICE_ALERT; then
        echo -e "${GREEN}✅ Alert Manager started successfully${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to start Alert Manager${NC}"
        echo -e "${YELLOW}   Check status: systemctl status $SERVICE_ALERT${NC}"
        return 1
    fi
}

stop_alert() {
    echo -e "${YELLOW}🛑 Stopping Alert Manager...${NC}"
    
    if ! systemctl is-active --quiet $SERVICE_ALERT; then
        echo -e "${YELLOW}⚠️  Alert Manager is not running${NC}"
        return 0
    fi
    
    systemctl stop $SERVICE_ALERT
    sleep 2
    
    if ! systemctl is-active --quiet $SERVICE_ALERT; then
        echo -e "${GREEN}✅ Alert Manager stopped${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to stop Alert Manager${NC}"
        return 1
    fi
}

stop_cleaner() {
    echo -e "${YELLOW}🛑 Stopping Auto Cleaner...${NC}"
    
    if ! systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "${YELLOW}⚠️  Auto Cleaner is not running${NC}"
        return 0
    fi
    
    systemctl stop $SERVICE_CLEANER
    sleep 2
    
    if ! systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "${GREEN}✅ Auto Cleaner stopped${NC}"
        return 0
    else
        echo -e "${RED}❌ Failed to stop Auto Cleaner${NC}"
        return 1
    fi
}

cleaner_status() {
    echo -e "${CYAN}🗑️  Auto Cleaner Status${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    if systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "   Status: ${GREEN}✅ Running${NC}"
        systemctl status $SERVICE_CLEANER --no-pager | grep -E "Active:|Main PID:|Memory:|CPU:" | while read line; do
            echo -e "   $line"
        done
        echo ""
        echo -e "   Log: $CLEANER_LOG"
        echo ""
        
        # Get table stats from database
        echo -e "${CYAN}📊 Database Statistics:${NC}"
        mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << 'EOF'
SELECT 
    table_name,
    CONCAT(ROUND(((data_length + index_length) / 1024 / 1024), 2), ' MB') AS size,
    table_rows
FROM information_schema.TABLES
WHERE table_schema = 'glances_monitoring'
AND table_name IN ('system_metrics', 'disk_metrics', 'network_metrics', 'process_metrics')
ORDER BY table_name;
EOF
    else
        echo -e "   Status: ${RED}❌ Not Running${NC}"
        echo ""
        echo -e "${YELLOW}💡 Start Auto Cleaner from the menu to enable automatic cleanup${NC}"
    fi
    echo ""
}

status_check() {
    banner
    echo -e "${CYAN}📊 Service Status${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    # Collector Status
    echo -e "${CYAN}🔄 Collector:${NC}"
    if systemctl is-active --quiet $SERVICE_COLLECTOR; then
        echo -e "   Status: ${GREEN}✅ Running${NC}"
        systemctl status $SERVICE_COLLECTOR --no-pager | grep -E "Active:|Main PID:" | while read line; do
            echo -e "   $line"
        done
        echo -e "   Log: $COLLECTOR_LOG"
    else
        echo -e "   Status: ${RED}❌ Not Running${NC}"
    fi
    echo ""
    
    # API Status
    echo -e "${CYAN}🌐 API Server:${NC}"
    if systemctl is-active --quiet $SERVICE_API; then
        echo -e "   Status: ${GREEN}✅ Running${NC}"
        systemctl status $SERVICE_API --no-pager | grep -E "Active:|Main PID:" | while read line; do
            echo -e "   $line"
        done
        echo -e "   URL: ${CYAN}http://10.0.66.111:5000${NC}"
        echo -e "   Log: $API_LOG"
        
        # Test API
        if curl -s http://localhost:5000/api/health > /dev/null 2>&1; then
            echo -e "   API Test: ${GREEN}✅ Responding${NC}"
        else
            echo -e "   API Test: ${YELLOW}⚠️  Not Responding${NC}"
        fi
    else
        echo -e "   Status: ${RED}❌ Not Running${NC}"
    fi
    echo ""
    
    # Auto Cleaner Status
    echo -e "${CYAN}🗑️  Auto Cleaner:${NC}"
    if systemctl is-active --quiet $SERVICE_CLEANER; then
        echo -e "   Status: ${GREEN}✅ Running${NC}"
        systemctl status $SERVICE_CLEANER --no-pager | grep -E "Active:|Main PID:" | while read line; do
            echo -e "   $line"
        done
        echo -e "   Log: $CLEANER_LOG"
    else
        echo -e "   Status: ${YELLOW}⚠️  Not Running${NC}"
    fi
    echo ""
    
    # Database Status
    echo -e "${CYAN}🗄️  Database:${NC}"
    if mysql -u"$DB_USER" -p"$DB_PASS" -e "USE $DB_NAME; SELECT 1;" > /dev/null 2>&1; then
        echo -e "   Status: ${GREEN}✅ Connected${NC}"
        
        # Count servers
        local server_count=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT COUNT(*) FROM servers WHERE is_active=1;" 2>/dev/null)
        echo -e "   Active Servers: ${GREEN}$server_count${NC}"
        
        # Latest metric
        local latest=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT MAX(collected_at) FROM system_metrics;" 2>/dev/null)
        if [ ! -z "$latest" ]; then
            echo -e "   Latest Data: ${CYAN}$latest${NC}"
        else
            echo -e "   Latest Data: ${YELLOW}No data yet${NC}"
        fi
    else
        echo -e "   Status: ${RED}❌ Connection Failed${NC}"
    fi
    echo ""
    
    # Dashboard Status
    echo -e "${CYAN}📊 Dashboard:${NC}"
    if [ -f "$DASHBOARD_DIR/index.html" ]; then
        echo -e "   Status: ${GREEN}✅ Installed${NC}"
        echo -e "   Path: $DASHBOARD_DIR"
        echo -e "   URL: ${CYAN}http://10.0.66.111/dashboard/${NC}"
    else
        echo -e "   Status: ${RED}❌ Not Found${NC}"
    fi
    echo ""
    # Auto Cleaner Status
    #echo -e "${CYAN}🗑️  Auto Cleaner:${NC}"
    echo -e "${CYAN}🚨 Alert Manager:${NC}"
if systemctl is-active --quiet $SERVICE_ALERT; then
    echo -e "   Status: ${GREEN}✅ Running${NC}"
    systemctl status $SERVICE_ALERT --no-pager | grep -E "Active:|Main PID:" | while read line; do
        echo -e "   $line"
    done
    echo -e "   Log: $LOG_DIR/alert.log"
else
    echo -e "   Status: ${YELLOW}⚠️  Not Running${NC}"
fi
echo ""
}



list_servers() {
    banner
    echo -e "${CYAN}📋 All Monitored Servers${NC}"
    echo ""
    
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << 'EOF'
SELECT 
    id,
    name,
    url,
    type,
    os,
    CASE WHEN is_active = 1 THEN '✅' ELSE '❌' END AS active,
    created_at
FROM servers
ORDER BY id;
EOF
}

check_metrics() {
    banner
    echo -e "${CYAN}📊 Server Metrics Summary${NC}"
    echo ""
    
    mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" 2>/dev/null << 'EOF'
SELECT 
    s.name,
    s.url,
    COUNT(sm.id) as total_metrics,
    MAX(sm.collected_at) as latest_collection,
    TIMESTAMPDIFF(MINUTE, MAX(sm.collected_at), NOW()) as minutes_ago
FROM servers s
LEFT JOIN system_metrics sm ON s.id = sm.server_id
WHERE s.is_active = 1
GROUP BY s.id, s.name, s.url
ORDER BY s.id;
EOF
    
    echo ""
    echo -e "${GRAY}Note: If minutes_ago > 5, check if Glances is running on that server${NC}"
    echo ""
}

test_server_connection() {
    banner
    echo -e "${CYAN}🔌 Testing Server Connection${NC}"
    echo ""
    
    # Get servers from database
    local servers=$(mysql -u"$DB_USER" -p"$DB_PASS" -D"$DB_NAME" -se "SELECT name, url FROM servers WHERE is_active=1;" 2>/dev/null)
    
    if [ -z "$servers" ]; then
        echo -e "${RED}❌ No servers found in database${NC}"
        return 1
    fi
    
    echo "$servers" | while IFS=$'\t' read -r name url; do
        local host_port=$(echo "$url" | sed 's|http://||' | sed 's|/.*||')
        
        echo -e "${YELLOW}Testing $name ($host_port)...${NC}"
        
        if curl -s --connect-timeout 5 "${url}/api/3/system" > /dev/null 2>&1; then
            echo -e "   ${GREEN}✅ Connected${NC}"
            
            # Get system info
            local sys_info=$(curl -s "${url}/api/3/system" 2>/dev/null)
            local hostname=$(echo "$sys_info" | $PYTHON -c "import sys, json; data=json.load(sys.stdin); print(data.get('hostname', 'N/A'))" 2>/dev/null || echo "N/A")
            local os=$(echo "$sys_info" | $PYTHON -c "import sys, json; data=json.load(sys.stdin); print(data.get('os_name', 'N/A'))" 2>/dev/null || echo "N/A")
            echo -e "   📌 Hostname: $hostname"
            echo -e "   💻 OS: $os"
        else
            echo -e "   ${RED}❌ Connection Failed${NC}"
            local port=$(echo "$host_port" | cut -d: -f2)
            echo -e "   ${GRAY}Check if Glances is running: glances -w -p $port${NC}"
        fi
        echo ""
    done
}

view_logs() {
    local log_file=$1
    local lines=${2:-50}
    
    if [ -f "$log_file" ]; then
        echo -e "${CYAN}📋 Last $lines lines of $(basename $log_file):${NC}"
        echo -e "${GRAY}==================================================${NC}"
        tail -n "$lines" "$log_file" | while IFS= read -r line; do
            if [[ "$line" =~ ERROR|error|Error|Failed|failed ]]; then
                echo -e "${RED}$line${NC}"
            elif [[ "$line" =~ WARNING|warning|Warning|Timeout|timeout ]]; then
                echo -e "${YELLOW}$line${NC}"
            elif [[ "$line" =~ SUCCESS|success|Successfully|started|Started ]]; then
                echo -e "${GREEN}$line${NC}"
            else
                echo "$line"
            fi
        done
    else
        echo -e "${RED}❌ Log file not found: $log_file${NC}"
    fi
}

monitor_logs() {
    banner
    echo -e "${CYAN}📡 Live Log Monitor (Press Ctrl+C to stop)${NC}"
    echo ""
    
    if [ ! -f "$COLLECTOR_LOG" ] && [ ! -f "$API_LOG" ] && [ ! -f "$CLEANER_LOG" ]; then
        echo -e "${RED}❌ No log files found${NC}"
        return 1
    fi
    
    tail -f "$COLLECTOR_LOG" "$API_LOG" "$CLEANER_LOG" 2>/dev/null | while IFS= read -r line; do
        if [[ "$line" =~ "==> /var/log/glances-monitoring/collector.log <==" ]]; then
            echo -e "\n${BLUE}==> Collector Log <==${NC}"
        elif [[ "$line" =~ "==> /var/log/glances-monitoring/api.log <==" ]]; then
            echo -e "\n${MAGENTA}==> API Log <==${NC}"
        elif [[ "$line" =~ "==> /var/log/glances-monitoring/cleaner.log <==" ]]; then
            echo -e "\n${CYAN}==> Cleaner Log <==${NC}"
        elif [[ "$line" =~ ERROR|error|Error|Failed|failed ]]; then
            echo -e "${RED}$line${NC}"
        elif [[ "$line" =~ WARNING|warning|Warning|Timeout|timeout ]]; then
            echo -e "${YELLOW}$line${NC}"
        elif [[ "$line" =~ INFO|info ]]; then
            echo -e "${GREEN}$line${NC}"
        else
            echo "$line"
        fi
    done
}

clean_logs() {
    echo -e "${YELLOW}🧹 Cleaning old logs...${NC}"
    
    local timestamp=$(date +%Y%m%d_%H%M%S)
    
    if [ -f "$COLLECTOR_LOG" ]; then
        cp "$COLLECTOR_LOG" "$LOG_DIR/collector_$timestamp.log.bak"
        echo "" > "$COLLECTOR_LOG"
        echo -e "${GREEN}✅ Collector log rotated${NC}"
    fi
    
    if [ -f "$API_LOG" ]; then
        cp "$API_LOG" "$LOG_DIR/api_$timestamp.log.bak"
        echo "" > "$API_LOG"
        echo -e "${GREEN}✅ API log rotated${NC}"
    fi
    
    if [ -f "$CLEANER_LOG" ]; then
        cp "$CLEANER_LOG" "$LOG_DIR/cleaner_$timestamp.log.bak"
        echo "" > "$CLEANER_LOG"
        echo -e "${GREEN}✅ Cleaner log rotated${NC}"
    fi
    
    find "$LOG_DIR" -name "*.log.bak" -mtime +7 -delete 2>/dev/null
    echo -e "${GREEN}✅ Old logs cleaned (kept last 7 days)${NC}"
}

# ==========================================
# Main Loop
# ==========================================

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${YELLOW}⚠️  This script requires root privileges${NC}"
    echo -e "${YELLOW}   Please run with: sudo ./manage.sh${NC}"
    exit 1
fi

# Command line arguments
case "${1:-}" in
    start)
        banner
        start_collector
        start_api
        start_cleaner
        ;;
    stop)
        banner
        stop_collector
        stop_api
        stop_cleaner
        ;;
    restart)
        banner
        echo -e "${YELLOW}🔄 Restarting all services...${NC}"
        systemctl restart $SERVICE_COLLECTOR
        systemctl restart $SERVICE_API
        systemctl restart $SERVICE_CLEANER
        sleep 3
        echo ""
        status_check
        ;;
    status)
        status_check
        ;;
    logs)
        banner
        view_logs "$COLLECTOR_LOG" 50
        echo ""
        view_logs "$API_LOG" 50
        echo ""
        view_logs "$CLEANER_LOG" 50
        ;;
    *)
        # Interactive menu
        while true; do
            banner
            menu
            read -p "Enter your choice: " choice
            
            case $choice in
                1)
                    banner
                    start_collector
                    echo ""
                    start_api
                    echo ""
                    start_cleaner
                    echo ""
                    start_alert
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                2)
                    banner
                    stop_collector
                    echo ""
                    stop_api
                    echo ""
                    stop_cleaner
                    echo ""
                    stop_alert
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                3)
                    banner
                    echo -e "${YELLOW}🔄 Restarting all services...${NC}"
                    systemctl restart $SERVICE_COLLECTOR
                    systemctl restart $SERVICE_API
                    systemctl restart $SERVICE_CLEANER
                    systemctl restart $SERVICE_ALERT
                    sleep 3
                    echo ""
                    echo -e "${GREEN}✅ All services restarted${NC}"
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                4)
                    status_check
                    read -p "Press Enter to continue..."
                    ;;
                5)
                    banner
                    view_logs "$COLLECTOR_LOG" 50
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                6)
                    banner
                    view_logs "$API_LOG" 50
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                7)
                    banner
                    view_logs "$CLEANER_LOG" 50
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                8)
                    monitor_logs
                    ;;
                9)
                    server_menu
                    ;;
                10)
                    list_servers
                    read -p "Press Enter to continue..."
                    ;;
                11)
                    check_metrics
                    read -p "Press Enter to continue..."
                    ;;
                12)
                    test_server_connection
                    read -p "Press Enter to continue..."
                    ;;
                13)
                    cleaner_menu
                    ;;
                14)
                    banner
                    echo -e "${CYAN}🌐 Opening Dashboard...${NC}"
                    echo -e "   URL: ${CYAN}http://10.0.66.111/dashboard/${NC}"
                    echo ""
                    xdg-open "http://10.0.66.111/dashboard/" 2>/dev/null || \
                        echo -e "${YELLOW}Please open this URL in your browser${NC}"
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                15)
                    banner
                    echo -e "${YELLOW}♻️  Reloading Configuration...${NC}"
                    systemctl restart $SERVICE_COLLECTOR
                    systemctl restart $SERVICE_API
                    systemctl restart $SERVICE_CLEANER
                    sleep 3
                    echo ""
                    echo -e "${GREEN}✅ Configuration reloaded${NC}"
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                16)
                    banner
                    clean_logs
                    echo ""
                    read -p "Press Enter to continue..."
                    ;;
                17)
    banner
    echo -e "${CYAN}🚨 Alert Manager${NC}"
    echo -e "${GRAY}==================================================${NC}"
    echo ""
    
    if systemctl is-active --quiet $SERVICE_ALERT; then
        echo -e "   Status: ${GREEN}✅ Running${NC}"
    else
        echo -e "   Status: ${RED}❌ Not Running${NC}"
    fi
    echo ""
    
    echo -e "${CYAN}Options:${NC}"
    echo -e "  ${GREEN}1)${NC} Start Alert Manager"
    echo -e "  ${RED}2)${NC} Stop Alert Manager"
    echo -e "  ${YELLOW}3)${NC} Restart Alert Manager"
    echo -e "  ${CYAN}4)${NC} View Logs"
    echo ""
    
    read -p "Enter choice: " alert_choice
    
    case $alert_choice in
        1) start_alert ;;
        2) stop_alert ;;
        3) 
            stop_alert
            sleep 1
            start_alert
            ;;
        4) 
            view_logs "$LOG_DIR/alert.log" 50
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
    ;;    
                0)
                    banner
                    echo -e "${CYAN}👋 Goodbye!${NC}"
                    echo ""
                    exit 0
                    ;;
                *)
                    echo -e "${RED}❌ Invalid choice. Please try again.${NC}"
                    sleep 2
                    ;;
            esac
        done
        ;;
esac
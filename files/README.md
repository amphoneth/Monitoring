# 🚀 Glances Monitoring System - Complete Installation Guide

## 📋 ระบบนี้ประกอบด้วย

- **Real-time Monitoring Dashboard** - แสดงผลแบบ real-time
- **Alert System** - แจ้งเตือนอัตโนมัติ (Auto-resolve alerts เก่า)
- **Multi-Server Support** - รองรับทั้ง Linux และ Windows
- **Auto Cleanup** - ลบข้อมูลเก่าอัตโนมัติ
- **REST API** - สำหรับ integration

---

## 🎯 ความต้องการระบบ

### Server Requirements:
- **OS**: Ubuntu 20.04+ / Debian 11+
- **RAM**: 2GB ขึ้นไป
- **Disk**: 20GB ขึ้นไป
- **Network**: เชื่อมต่อ Internet

### Software Requirements (จะติดตั้งอัตโนมัติ):
- Python 3.8+
- MySQL 8.0+
- Nginx
- Glances

---

## 📦 ไฟล์ที่ต้องเตรียม

```
glances-monitoring/
├── install.sh                    # ← Script ติดตั้งอัตโนมัติ
├── alert_manager.py              # ← Alert Manager (Auto-Resolve)
├── auto_cleaner.py               # ← Auto Data Cleaner
├── glances_api.py                # ← REST API Server
├── glances_collector.py          # ← Data Collector
├── manage.sh                     # ← Service Manager
├── glances_monitoring_schema.sql # ← Database Schema
├── dashboard/
│   ├── index.html               # ← Main Dashboard
│   ├── login.html               # ← Login Page
│   └── favicon.svg              # ← Favicon
└── README.md                    # ← This file
```

---

## 🚀 วิธีติดตั้ง (แบบ Step-by-Step)

### **Step 1: เตรียม Server**

```bash
# SSH เข้า server
ssh root@YOUR_SERVER_IP

# Update ระบบ
apt update && apt upgrade -y

# ติดตั้ง Git (ถ้ายังไม่มี)
apt install -y git
```

---

### **Step 2: Download ไฟล์ทั้งหมด**

**Option A: ใช้ Git (แนะนำ)**
```bash
cd /tmp
git clone https://your-repo-url/glances-monitoring.git
cd glances-monitoring
```

**Option B: Upload ด้วย SCP**
```bash
# บน local machine
scp -r glances-monitoring/ root@YOUR_SERVER_IP:/tmp/
```

**Option C: Download แบบ Manual**
```bash
mkdir -p /tmp/glances-monitoring
cd /tmp/glances-monitoring
# จากนั้น upload ไฟล์ทั้งหมดมา
```

---

### **Step 3: รัน Installation Script**

```bash
cd /tmp/glances-monitoring

# ทำให้ script executable
chmod +x install.sh

# รัน installation
./install.sh
```

**Script จะติดตั้ง:**
- ✅ Python และ dependencies
- ✅ MySQL database
- ✅ Nginx web server
- ✅ Glances monitoring tool
- ✅ สร้าง systemd services
- ✅ ตั้งค่า firewall

**เวลาในการติดตั้ง:** ~5-10 นาที

---

### **Step 4: Copy ไฟล์ Python Scripts**

```bash
# Copy scripts ไปยัง installation directory
cp alert_manager.py /opt/glances-monitoring/
cp auto_cleaner.py /opt/glances-monitoring/
cp glances_api.py /opt/glances-monitoring/
cp glances_collector.py /opt/glances-monitoring/
cp manage.sh /opt/glances-monitoring/
cp glances_monitoring_schema.sql /opt/glances-monitoring/

# Set permissions
chmod +x /opt/glances-monitoring/*.py
chmod +x /opt/glances-monitoring/manage.sh
```

---

### **Step 5: Import Database Schema**

```bash
# Import schema
mysql -u root -p'@m1n@psv' glances_monitoring < /opt/glances-monitoring/glances_monitoring_schema.sql

# ตรวจสอบ tables
mysql -u root -p'@m1n@psv' glances_monitoring -e "SHOW TABLES;"
```

---

### **Step 6: แก้ไข Configuration**

```bash
# แก้ไข .env
nano /opt/glances-monitoring/.env
```

**แก้ไขส่วนนี้ให้ตรงกับ environment:**

```bash
# เพิ่ม servers ที่ต้องการ monitor
GLANCES_SERVERS=Server1|http://10.0.66.111:61208|Main Server|linux;Server2|http://10.0.66.150:61209|Windows PC|windows

# ปรับ thresholds ตามต้องการ
ALERT_DISK_WARNING=75
ALERT_DISK_CRITICAL=95
```

---

### **Step 7: Start Services**

```bash
cd /opt/glances-monitoring

# Start ทุก services
./manage.sh start all

# ตรวจสอบ status
./manage.sh status
```

**ควรเห็น:**
```
✅ Collector: Running
✅ API: Running
✅ Alert Manager: Running
✅ Auto Cleaner: Running
✅ Database: Connected
✅ Dashboard: Installed
```

---

### **Step 8: Copy Dashboard Files**

```bash
# Copy dashboard files
cp dashboard/index.html /var/www/glances-dashboard/
cp dashboard/login.html /var/www/glances-dashboard/
cp dashboard/favicon.svg /var/www/glances-dashboard/

# Set permissions
chown -R www-data:www-data /var/www/glances-dashboard/
chmod -R 755 /var/www/glances-dashboard/
```

---

### **Step 9: ทดสอบระบบ**

```bash
# 1. ทดสอบ API
curl http://localhost:5000/api/health
curl http://localhost:5000/api/servers

# 2. ทดสอบ Glances
curl http://localhost:61208/api/4/cpu

# 3. ตรวจสอบ logs
tail -f /var/log/glances-monitoring/collector.log
tail -f /var/log/glances-monitoring/alert_manager.log
```

---

### **Step 10: เข้าใช้งาน Dashboard**

เปิด browser ไปที่: **http://YOUR_SERVER_IP/**

**Login Credentials:**
- Username: `admin`
- Password: `admin`

---

## 🎛️ การจัดการระบบ

### **คำสั่งพื้นฐาน:**

```bash
cd /opt/glances-monitoring

# ดู status ทุก service
./manage.sh status

# Start/Stop/Restart
./manage.sh start all
./manage.sh stop all
./manage.sh restart all

# Start/Stop เฉพาะ service
./manage.sh start collector
./manage.sh start api
./manage.sh start alert
./manage.sh start cleaner

# ดู logs
./manage.sh logs collector
./manage.sh logs alert

# Backup database
./manage.sh backup
```

---

## ⚙️ Configuration Files

### **1. Main Config: `/opt/glances-monitoring/.env`**

```bash
# Alert Thresholds
ALERT_CPU_WARNING=75
ALERT_CPU_CRITICAL=90
ALERT_MEMORY_WARNING=75
ALERT_MEMORY_CRITICAL=85
ALERT_DISK_WARNING=75      # ปรับได้ตามต้องการ
ALERT_DISK_CRITICAL=95     # ปรับได้ตามต้องการ

# Data Retention
DATA_RETENTION_DAYS=7      # เก็บข้อมูล 7 วัน
CLEANUP_INTERVAL_HOURS=24  # ลบทุก 24 ชม.

# Collection Interval
COLLECTION_INTERVAL=60     # เก็บข้อมูลทุก 60 วินาที
```

### **2. Nginx Config: `/etc/nginx/sites-available/glances-dashboard`**

แก้ไข `server_name` ถ้าต้องการใช้ domain name

---

## 📊 Database Information

```
Database: glances_monitoring
User:     glances_user
Password: @m1n@psv
Root PW:  @m1n@psv

Tables:
- servers
- system_metrics
- disk_metrics
- network_metrics
- process_metrics
- alerts
```

**เข้าใช้ MySQL:**
```bash
mysql -u glances_user -p'@m1n@psv' glances_monitoring
```

---

## 🔧 Troubleshooting

### **Problem: Service ไม่ start**

```bash
# ดู log errors
journalctl -u glances-collector -n 50
journalctl -u glances-api -n 50

# ตรวจสอบ permissions
ls -la /opt/glances-monitoring/

# ตรวจสอบ python dependencies
/opt/glances-monitoring/venv/bin/pip list
```

### **Problem: Dashboard ไม่แสดงข้อมูล**

```bash
# ตรวจสอบ API
curl http://localhost:5000/api/servers
curl http://localhost:5000/api/metrics/latest

# ตรวจสอบ nginx
nginx -t
systemctl status nginx

# ดู browser console
# กด F12 → Console → ดู errors
```

### **Problem: Alerts ไม่ทำงาน**

```bash
# ตรวจสอบ alert manager log
tail -f /var/log/glances-monitoring/alert_manager.log

# ตรวจสอบ thresholds
grep ALERT_DISK /opt/glances-monitoring/.env

# Restart alert manager
./manage.sh restart alert
```

### **Problem: เชื่อมต่อ Database ไม่ได้**

```bash
# ตรวจสอบ MySQL
systemctl status mysql

# ทดสอบ connection
mysql -u glances_user -p'@m1n@psv' -e "SHOW DATABASES;"

# Reset password ถ้าจำเป็น
mysql -u root -p'@m1n@psv' -e "ALTER USER 'glances_user'@'localhost' IDENTIFIED BY '@m1n@psv'; FLUSH PRIVILEGES;"
```

---

## 🔄 การอัปเดตระบบ

### **อัปเดต Python Scripts:**

```bash
cd /opt/glances-monitoring

# Backup files เดิม
./manage.sh backup

# Stop services
./manage.sh stop all

# Copy files ใหม่
cp /path/to/new/alert_manager.py ./
cp /path/to/new/auto_cleaner.py ./
# ...

# Start services
./manage.sh start all
```

### **อัปเดต Dashboard:**

```bash
# Copy files ใหม่
cp /path/to/new/index.html /var/www/glances-dashboard/

# Clear browser cache
# Ctrl+F5 ใน browser
```

---

## 🛡️ Security Best Practices

### **1. เปลี่ยน Passwords:**

```bash
# เปลี่ยน MySQL password
mysql -u root -p'@m1n@psv' -e "ALTER USER 'glances_user'@'localhost' IDENTIFIED BY 'NEW_PASSWORD'; FLUSH PRIVILEGES;"

# อัปเดต .env
nano /opt/glances-monitoring/.env
# แก้ไข DB_PASSWORD=NEW_PASSWORD

# Restart services
./manage.sh restart all
```

### **2. ตั้งค่า Firewall:**

```bash
# อนุญาตเฉพาะ IP ที่ต้องการ
ufw allow from 10.0.66.0/24 to any port 80
ufw allow from YOUR_OFFICE_IP to any port 80

# ปิด port ที่ไม่ใช้
ufw deny 61208  # ถ้าไม่ต้องการเปิด Glances API ภายนอก
```

### **3. ใช้ HTTPS (แนะนำ):**

```bash
# ติดตั้ง Certbot
apt install -y certbot python3-certbot-nginx

# สร้าง SSL certificate
certbot --nginx -d your-domain.com

# Auto-renew
systemctl enable certbot.timer
```

---

## 📈 Performance Tuning

### **สำหรับ Server ที่มี traffic สูง:**

```bash
# แก้ไข .env
nano /opt/glances-monitoring/.env
```

```bash
# เพิ่ม collection interval
COLLECTION_INTERVAL=120  # เก็บทุก 2 นาทีแทน 1 นาที

# ลด retention
DATA_RETENTION_DAYS=3   # เก็บแค่ 3 วัน

# เพิ่ม database pool
DB_POOL_SIZE=10
DB_POOL_MAX_OVERFLOW=20
```

---

## 📞 Support & Contact

- **GitHub Issues**: [Your Repo URL]
- **Email**: your-email@example.com
- **Documentation**: [Wiki URL]

---

## 📝 License

MIT License - ใช้งานได้ฟรี แก้ไขได้ตามต้องการ

---

## 🎉 Credits

- **Glances**: https://github.com/nicolargo/glances
- **Flask**: https://flask.palletsprojects.com/
- **MySQL**: https://www.mysql.com/
- **Nginx**: https://nginx.org/

---

**Last Updated:** 2026-01-28  
**Version:** 2.0  
**Author:** Your Name

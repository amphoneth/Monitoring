# ✅ Installation Checklist

## 📋 Pre-Installation

- [ ] Server พร้อมใช้งาน (Ubuntu 20.04+)
- [ ] มี root access
- [ ] เชื่อมต่อ Internet
- [ ] มี RAM อย่างน้อย 2GB
- [ ] มี disk space อย่างน้อย 20GB

---

## 📦 ไฟล์ที่ต้องเตรียม

- [ ] `install.sh` - Installation script
- [ ] `alert_manager.py` - Alert Manager
- [ ] `auto_cleaner.py` - Auto Cleaner
- [ ] `glances_api.py` - API Server
- [ ] `glances_collector.py` - Data Collector
- [ ] `manage.sh` - Service Manager
- [ ] `glances_monitoring_schema.sql` - Database Schema
- [ ] `dashboard/index.html` - Main Dashboard
- [ ] `dashboard/login.html` - Login Page
- [ ] `dashboard/favicon.svg` - Favicon
- [ ] `README.md` - Documentation

---

## 🚀 Installation Steps

### Step 1: เตรียม Server
- [ ] SSH เข้า server
- [ ] `apt update && apt upgrade -y`
- [ ] `apt install -y git`

### Step 2: Download ไฟล์
- [ ] สร้าง directory `/tmp/glances-monitoring`
- [ ] Upload/Download ไฟล์ทั้งหมดมา
- [ ] ตรวจสอบว่าครบทุกไฟล์

### Step 3: Run Installation
- [ ] `chmod +x install.sh`
- [ ] `./install.sh`
- [ ] รอ installation จนเสร็จ (~5-10 นาที)

### Step 4: Copy Python Scripts
```bash
cp alert_manager.py /opt/glances-monitoring/
cp auto_cleaner.py /opt/glances-monitoring/
cp glances_api.py /opt/glances-monitoring/
cp glances_collector.py /opt/glances-monitoring/
cp manage.sh /opt/glances-monitoring/
chmod +x /opt/glances-monitoring/*.py
chmod +x /opt/glances-monitoring/manage.sh
```

- [ ] alert_manager.py copied
- [ ] auto_cleaner.py copied
- [ ] glances_api.py copied
- [ ] glances_collector.py copied
- [ ] manage.sh copied
- [ ] Permissions set

### Step 5: Import Database
```bash
mysql -u root -p'@m1n@psv' glances_monitoring < /opt/glances-monitoring/glances_monitoring_schema.sql
```

- [ ] Schema imported
- [ ] Tables created
- [ ] Verified: `mysql -u root -p'@m1n@psv' glances_monitoring -e "SHOW TABLES;"`

### Step 6: Configure System
```bash
nano /opt/glances-monitoring/.env
```

- [ ] แก้ไข `GLANCES_SERVERS` ให้ถูกต้อง
- [ ] ตั้งค่า `ALERT_DISK_WARNING` และ `ALERT_DISK_CRITICAL`
- [ ] ตั้งค่า `DATA_RETENTION_DAYS`
- [ ] บันทึกไฟล์

### Step 7: Start Services
```bash
cd /opt/glances-monitoring
./manage.sh start all
```

- [ ] Collector started
- [ ] API started
- [ ] Alert Manager started
- [ ] Auto Cleaner started
- [ ] Verified: `./manage.sh status`

### Step 8: Copy Dashboard
```bash
cp dashboard/index.html /var/www/glances-dashboard/
cp dashboard/login.html /var/www/glances-dashboard/
cp dashboard/favicon.svg /var/www/glances-dashboard/
chown -R www-data:www-data /var/www/glances-dashboard/
```

- [ ] index.html copied
- [ ] login.html copied
- [ ] favicon.svg copied
- [ ] Permissions set

---

## ✅ Verification

### Test APIs
```bash
curl http://localhost:5000/api/health
curl http://localhost:5000/api/servers
curl http://localhost:61208/api/4/cpu
```

- [ ] API health check OK
- [ ] Servers list returned
- [ ] Glances API responding

### Check Logs
```bash
tail -20 /var/log/glances-monitoring/collector.log
tail -20 /var/log/glances-monitoring/alert_manager.log
```

- [ ] Collector log OK (no errors)
- [ ] Alert Manager log OK
- [ ] ไม่มี connection errors

### Check Services
```bash
./manage.sh status
```

- [ ] ✅ Collector: Running
- [ ] ✅ API: Running
- [ ] ✅ Alert Manager: Running
- [ ] ✅ Auto Cleaner: Running
- [ ] ✅ Database: Connected
- [ ] ✅ Dashboard: Installed

### Access Dashboard
- [ ] เปิด `http://YOUR_SERVER_IP/`
- [ ] Dashboard โหลดได้
- [ ] Login ได้ (admin/admin)
- [ ] แสดงข้อมูล servers
- [ ] แสดง metrics ได้

---

## 🔧 Post-Installation

### Security
- [ ] เปลี่ยน MySQL root password
- [ ] เปลี่ยน dashboard login password
- [ ] ตั้งค่า firewall
- [ ] ตั้งค่า HTTPS (optional)

### Configuration
- [ ] เพิ่ม servers ที่ต้องการ monitor
- [ ] ปรับ alert thresholds ตามต้องการ
- [ ] ตั้งค่า data retention
- [ ] ทดสอบ alerts

### Documentation
- [ ] บันทึก passwords
- [ ] บันทึก server IPs
- [ ] บันทึก configuration ที่แก้ไข
- [ ] แจ้งทีมว่าระบบพร้อมใช้งาน

---

## 📊 Expected Results

หลังติดตั้งเสร็จ ควรเห็น:

### Dashboard
```
Total Servers: X
Online: X
Active Alerts: X
Avg CPU: XX.X%
```

### Logs
```
2026-01-28 XX:XX:XX - INFO - 🚨 Alert Manager Started (FIXED VERSION + AUTO-RESOLVE)
2026-01-28 XX:XX:XX - INFO -    Thresholds - DISK: 75.0/95.0%
2026-01-28 XX:XX:XX - INFO - 💿 Checking 6 disk partitions
2026-01-28 XX:XX:XX - INFO - ✅ All systems normal
```

### Database
```
mysql> SHOW TABLES;
+-----------------------------+
| Tables_in_glances_monitoring|
+-----------------------------+
| alerts                      |
| disk_metrics                |
| network_metrics             |
| process_metrics             |
| servers                     |
| system_metrics              |
+-----------------------------+
```

---

## 🆘 Troubleshooting

### If installation fails:
1. [ ] ตรวจสอบ error messages
2. [ ] ดู installation log
3. [ ] ตรวจสอบ disk space
4. [ ] ตรวจสอบ internet connection
5. [ ] รัน `./install.sh` อีกครั้ง

### If services won't start:
1. [ ] ตรวจสอบ permissions
2. [ ] ดู service logs
3. [ ] ตรวจสอบ .env configuration
4. [ ] ตรวจสอบ database connection

### If dashboard doesn't load:
1. [ ] ตรวจสอบ nginx status
2. [ ] ตรวจสอบ API status
3. [ ] ดู browser console errors
4. [ ] ตรวจสอบ firewall rules

---

## ✅ Final Checklist

- [ ] ระบบติดตั้งสมบูรณ์
- [ ] ทุก service ทำงานปกติ
- [ ] Dashboard เข้าได้และแสดงข้อมูล
- [ ] Alerts ทำงานถูกต้อง
- [ ] Logs ไม่มี errors
- [ ] Security configured
- [ ] Documentation updated
- [ ] Team notified

---

**Installation Date:** _______________  
**Installed By:** _______________  
**Server IP:** _______________  
**Notes:** _______________

---

🎉 **Installation Complete!**

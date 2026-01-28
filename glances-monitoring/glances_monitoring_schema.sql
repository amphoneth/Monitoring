-- MySQL dump 10.13  Distrib 8.0.44, for Linux (x86_64)
--
-- Host: localhost    Database: glances_monitoring
-- ------------------------------------------------------
-- Server version	8.0.44-0ubuntu0.22.04.2

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `alerts`
--

DROP TABLE IF EXISTS `alerts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `alerts` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `alert_type` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `severity` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `message` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `metric_value` decimal(10,2) DEFAULT NULL,
  `threshold_value` decimal(10,2) DEFAULT NULL,
  `is_resolved` tinyint(1) DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `resolved_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_server_resolved` (`server_id`,`is_resolved`),
  KEY `idx_created` (`created_at`),
  CONSTRAINT `alerts_ibfk_1` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `disk_metrics`
--

DROP TABLE IF EXISTS `disk_metrics`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `disk_metrics` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `mount_point` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `fs_type` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `device_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `percent_used` decimal(5,2) DEFAULT NULL,
  `used_gb` decimal(12,2) DEFAULT NULL,
  `total_gb` decimal(12,2) DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_disk_record` (`server_id`,`mount_point`,`collected_at`),
  KEY `idx_server_time` (`server_id`,`collected_at`),
  CONSTRAINT `disk_metrics_ibfk_1` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=27028 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `disk_metrics_archive`
--

DROP TABLE IF EXISTS `disk_metrics_archive`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `disk_metrics_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `mount_point` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `fs_type` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `device_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `percent_used` decimal(5,2) DEFAULT NULL,
  `used_gb` decimal(12,2) DEFAULT NULL,
  `total_gb` decimal(12,2) DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_time` (`server_id`,`collected_at`)
) ENGINE=InnoDB AUTO_INCREMENT=1947 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `network_metrics`
--

DROP TABLE IF EXISTS `network_metrics`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `network_metrics` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `interface_name` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `rx_bytes` bigint DEFAULT '0',
  `tx_bytes` bigint DEFAULT '0',
  `rx_errors` bigint DEFAULT '0',
  `tx_errors` bigint DEFAULT '0',
  `bytes_sent` bigint DEFAULT NULL,
  `bytes_received` bigint DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_network_record` (`server_id`,`interface_name`,`collected_at`),
  KEY `idx_server_time` (`server_id`,`collected_at`),
  CONSTRAINT `network_metrics_ibfk_1` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=51166 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `network_metrics_archive`
--

DROP TABLE IF EXISTS `network_metrics_archive`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `network_metrics_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `interface_name` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `rx_bytes` bigint DEFAULT '0',
  `tx_bytes` bigint DEFAULT '0',
  `rx_errors` bigint DEFAULT '0',
  `tx_errors` bigint DEFAULT '0',
  `bytes_sent` bigint DEFAULT NULL,
  `bytes_received` bigint DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_time` (`server_id`,`collected_at`)
) ENGINE=InnoDB AUTO_INCREMENT=5043 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `process_metrics`
--

DROP TABLE IF EXISTS `process_metrics`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `process_metrics` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `process_name` varchar(255) NOT NULL,
  `pid` int DEFAULT '0',
  `cpu_percent` decimal(5,2) DEFAULT '0.00',
  `memory_percent` decimal(5,2) DEFAULT '0.00',
  `status` varchar(50) DEFAULT 'unknown',
  `username` varchar(100) DEFAULT 'unknown',
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_collected` (`server_id`,`collected_at`),
  KEY `idx_collected_at` (`collected_at`),
  KEY `idx_cpu` (`cpu_percent`)
) ENGINE=InnoDB AUTO_INCREMENT=194016 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `process_metrics_archive`
--

DROP TABLE IF EXISTS `process_metrics_archive`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `process_metrics_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `process_name` varchar(255) NOT NULL,
  `pid` int DEFAULT '0',
  `cpu_percent` decimal(5,2) DEFAULT '0.00',
  `memory_percent` decimal(5,2) DEFAULT '0.00',
  `status` varchar(50) DEFAULT 'unknown',
  `username` varchar(100) DEFAULT 'unknown',
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_collected` (`server_id`,`collected_at`),
  KEY `idx_collected_at` (`collected_at`),
  KEY `idx_cpu` (`cpu_percent`)
) ENGINE=InnoDB AUTO_INCREMENT=13906 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `processes`
--

DROP TABLE IF EXISTS `processes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `processes` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `pid` int DEFAULT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `cpu_percent` decimal(5,2) DEFAULT NULL,
  `memory_percent` decimal(5,2) DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_time` (`server_id`,`collected_at`),
  KEY `idx_cpu` (`cpu_percent`),
  CONSTRAINT `processes_ibfk_1` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12701 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `servers`
--

DROP TABLE IF EXISTS `servers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `servers` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `url` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `os` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`),
  KEY `idx_name` (`name`),
  KEY `idx_active` (`is_active`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `system_metrics`
--

DROP TABLE IF EXISTS `system_metrics`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_metrics` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `hostname` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `uptime` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `cpu_percent` decimal(5,2) DEFAULT NULL,
  `memory_percent` decimal(5,2) DEFAULT NULL,
  `memory_used` bigint DEFAULT NULL,
  `memory_total` bigint DEFAULT NULL,
  `disk_percent` decimal(5,2) DEFAULT NULL,
  `disk_used` bigint DEFAULT NULL,
  `disk_total` bigint DEFAULT NULL,
  `network_rx` bigint DEFAULT '0',
  `network_tx` bigint DEFAULT '0',
  `load_avg_1` decimal(5,2) DEFAULT NULL,
  `load_avg_5` decimal(5,2) DEFAULT NULL,
  `load_avg_15` decimal(5,2) DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_system_record` (`server_id`,`collected_at`),
  KEY `idx_server_time` (`server_id`,`collected_at`),
  KEY `idx_collected` (`collected_at`),
  CONSTRAINT `system_metrics_ibfk_1` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=10838 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`glances_user`@`localhost`*/ /*!50003 TRIGGER `update_server_timestamp` AFTER INSERT ON `system_metrics` FOR EACH ROW BEGIN
    UPDATE servers 
    SET updated_at = NEW.collected_at 
    WHERE id = NEW.server_id;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `system_metrics_archive`
--

DROP TABLE IF EXISTS `system_metrics_archive`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_metrics_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `server_id` int NOT NULL,
  `hostname` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT 'unknown',
  `uptime` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `cpu_percent` decimal(5,2) DEFAULT NULL,
  `memory_percent` decimal(5,2) DEFAULT NULL,
  `memory_used` bigint DEFAULT NULL,
  `memory_total` bigint DEFAULT NULL,
  `disk_percent` decimal(5,2) DEFAULT NULL,
  `disk_used` bigint DEFAULT NULL,
  `disk_total` bigint DEFAULT NULL,
  `network_rx` bigint DEFAULT '0',
  `network_tx` bigint DEFAULT '0',
  `load_avg_1` decimal(5,2) DEFAULT NULL,
  `load_avg_5` decimal(5,2) DEFAULT NULL,
  `load_avg_15` decimal(5,2) DEFAULT NULL,
  `collected_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_server_time` (`server_id`,`collected_at`),
  KEY `idx_collected` (`collected_at`)
) ENGINE=InnoDB AUTO_INCREMENT=1568 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Temporary view structure for view `v_latest_metrics`
--

DROP TABLE IF EXISTS `v_latest_metrics`;
/*!50001 DROP VIEW IF EXISTS `v_latest_metrics`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_latest_metrics` AS SELECT 
 1 AS `server_id`,
 1 AS `server_name`,
 1 AS `server_type`,
 1 AS `server_os`,
 1 AS `hostname`,
 1 AS `cpu_percent`,
 1 AS `memory_percent`,
 1 AS `memory_used_mb`,
 1 AS `memory_total_mb`,
 1 AS `disk_percent`,
 1 AS `disk_used_bytes`,
 1 AS `disk_total_bytes`,
 1 AS `disk_used_gb`,
 1 AS `disk_total_gb`,
 1 AS `network_rx_bytes`,
 1 AS `network_tx_bytes`,
 1 AS `load_avg_1`,
 1 AS `load_avg_5`,
 1 AS `load_avg_15`,
 1 AS `collected_at`,
 1 AS `status`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_server_status`
--

DROP TABLE IF EXISTS `v_server_status`;
/*!50001 DROP VIEW IF EXISTS `v_server_status`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_server_status` AS SELECT 
 1 AS `id`,
 1 AS `name`,
 1 AS `type`,
 1 AS `os`,
 1 AS `url`,
 1 AS `is_active`,
 1 AS `cpu_percent`,
 1 AS `memory_percent`,
 1 AS `disk_percent`,
 1 AS `last_update`,
 1 AS `status`*/;
SET character_set_client = @saved_cs_client;

--
-- Dumping routines for database 'glances_monitoring'
--
/*!50003 DROP PROCEDURE IF EXISTS `sp_cleanup_old_data` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_cleanup_old_data`(IN days_to_keep INT)
BEGIN
    DECLARE deleted_system INT DEFAULT 0;
    DECLARE deleted_process INT DEFAULT 0;
    DECLARE deleted_disk INT DEFAULT 0;
    DECLARE deleted_network INT DEFAULT 0;
    
    
    INSERT INTO system_metrics_archive
    SELECT * FROM system_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    
    INSERT INTO process_metrics_archive
    SELECT * FROM process_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    
    INSERT INTO disk_metrics_archive
    SELECT * FROM disk_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    
    INSERT INTO network_metrics_archive
    SELECT * FROM network_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    
    
    DELETE FROM system_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    SET deleted_system = ROW_COUNT();
    
    DELETE FROM process_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    SET deleted_process = ROW_COUNT();
    
    DELETE FROM disk_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    SET deleted_disk = ROW_COUNT();
    
    DELETE FROM network_metrics
    WHERE collected_at < DATE_SUB(NOW(), INTERVAL days_to_keep DAY);
    SET deleted_network = ROW_COUNT();
    
    
    SELECT 
        days_to_keep AS days_kept,
        deleted_system AS system_deleted,
        deleted_process AS process_deleted,
        deleted_disk AS disk_deleted,
        deleted_network AS network_deleted,
        (deleted_system + deleted_process + deleted_disk + deleted_network) AS total_deleted;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_create_alert` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`glances_user`@`localhost` PROCEDURE `sp_create_alert`(
    IN p_server_id INT,
    IN p_alert_type VARCHAR(50),
    IN p_severity VARCHAR(20),
    IN p_message TEXT,
    IN p_metric_value DECIMAL(10,2),
    IN p_threshold_value DECIMAL(10,2)
)
BEGIN
    
    DECLARE v_cooldown_minutes INT DEFAULT 15;
    DECLARE v_existing_count INT;
    
    SELECT COUNT(*) INTO v_existing_count
    FROM alerts
    WHERE server_id = p_server_id
      AND alert_type = p_alert_type
      AND is_resolved = FALSE
      AND created_at >= DATE_SUB(NOW(), INTERVAL v_cooldown_minutes MINUTE);
    
    
    IF v_existing_count = 0 THEN
        INSERT INTO alerts (
            server_id, alert_type, severity, message,
            metric_value, threshold_value, is_resolved
        ) VALUES (
            p_server_id, p_alert_type, p_severity, p_message,
            p_metric_value, p_threshold_value, FALSE
        );
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_critical_servers` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_critical_servers`()
BEGIN
    SELECT 
        server_name,
        server_os,
        ROUND(cpu_percent, 1) AS cpu,
        ROUND(memory_percent, 1) AS memory,
        ROUND(disk_percent, 1) AS disk,
        CASE 
            WHEN cpu_percent >= 90 THEN 'CPU CRITICAL'
            WHEN memory_percent >= 85 THEN 'MEMORY CRITICAL'
            WHEN disk_percent >= 90 THEN 'DISK CRITICAL'
            ELSE 'OK'
        END AS critical_type,
        collected_at
    FROM v_latest_metrics
    WHERE status = 'online'
      AND (
          cpu_percent >= 90 OR 
          memory_percent >= 85 OR 
          disk_percent >= 90
      )
    ORDER BY disk_percent DESC, cpu_percent DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_resolve_alert` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`glances_user`@`localhost` PROCEDURE `sp_resolve_alert`(
    IN p_server_id INT,
    IN p_alert_type VARCHAR(50)
)
BEGIN
    UPDATE alerts
    SET is_resolved = TRUE,
        resolved_at = NOW()
    WHERE server_id = p_server_id
      AND alert_type = p_alert_type
      AND is_resolved = FALSE;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_server_status` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_server_status`()
BEGIN
    SELECT 
        server_id,
        server_name,
        server_os,
        ROUND(cpu_percent, 1) AS cpu,
        ROUND(memory_percent, 1) AS memory,
        ROUND(disk_percent, 1) AS disk,
        status,
        collected_at AS last_update
    FROM v_latest_metrics
    ORDER BY status DESC, disk_percent DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_summary_dashboard` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_summary_dashboard`()
BEGIN
    SELECT 
        COUNT(*) AS total_servers,
        SUM(CASE WHEN status = 'online' THEN 1 ELSE 0 END) AS online_servers,
        SUM(CASE WHEN status = 'offline' THEN 1 ELSE 0 END) AS offline_servers,
        ROUND(AVG(cpu_percent), 1) AS avg_cpu,
        ROUND(AVG(memory_percent), 1) AS avg_memory,
        ROUND(AVG(disk_percent), 1) AS avg_disk,
        SUM(CASE WHEN cpu_percent >= 70 THEN 1 ELSE 0 END) AS cpu_warnings,
        SUM(CASE WHEN memory_percent >= 75 THEN 1 ELSE 0 END) AS memory_warnings,
        SUM(CASE WHEN disk_percent >= 75 THEN 1 ELSE 0 END) AS disk_warnings,
        SUM(CASE WHEN cpu_percent >= 90 OR memory_percent >= 85 OR disk_percent >= 90 THEN 1 ELSE 0 END) AS critical_servers
    FROM v_latest_metrics;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_threshold_count` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_threshold_count`()
BEGIN
    SELECT 
        'Total Online' AS category,
        COUNT(*) AS count
    FROM v_latest_metrics WHERE status = 'online'
    UNION ALL
    SELECT 'CPU Warning (>=70%)', 
        COUNT(*) FROM v_latest_metrics 
        WHERE cpu_percent >= 70 AND status = 'online'
    UNION ALL
    SELECT 'Memory Warning (>=75%)', 
        COUNT(*) FROM v_latest_metrics 
        WHERE memory_percent >= 75 AND status = 'online'
    UNION ALL
    SELECT 'Disk Warning (>=75%)', 
        COUNT(*) FROM v_latest_metrics 
        WHERE disk_percent >= 75 AND status = 'online';
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_threshold_count_dynamic` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_threshold_count_dynamic`(
    IN cpu_threshold FLOAT,
    IN mem_threshold FLOAT,
    IN disk_threshold FLOAT
)
BEGIN
    SELECT 
        'Total Online' AS category,
        COUNT(*) AS count
    FROM v_latest_metrics WHERE status = 'online'
    UNION ALL
    SELECT CONCAT('CPU Warning (>=', cpu_threshold, '%)'), 
        COUNT(*) FROM v_latest_metrics 
        WHERE cpu_percent >= cpu_threshold AND status = 'online'
    UNION ALL
    SELECT CONCAT('Memory Warning (>=', mem_threshold, '%)'), 
        COUNT(*) FROM v_latest_metrics 
        WHERE memory_percent >= mem_threshold AND status = 'online'
    UNION ALL
    SELECT CONCAT('Disk Warning (>=', disk_threshold, '%)'), 
        COUNT(*) FROM v_latest_metrics 
        WHERE disk_percent >= disk_threshold AND status = 'online';
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_threshold_details` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_threshold_details`()
BEGIN
    SELECT 
        server_name,
        server_os,
        ROUND(cpu_percent, 1) AS cpu,
        ROUND(memory_percent, 1) AS memory,
        ROUND(disk_percent, 1) AS disk,
        CASE 
            WHEN cpu_percent >= 90 THEN '🔴 CRITICAL'
            WHEN cpu_percent >= 70 THEN '🟡 WARNING'
            ELSE '✅ OK'
        END AS cpu_status,
        CASE 
            WHEN memory_percent >= 85 THEN '🔴 CRITICAL'
            WHEN memory_percent >= 75 THEN '🟡 WARNING'
            ELSE '✅ OK'
        END AS memory_status,
        CASE 
            WHEN disk_percent >= 90 THEN '🔴 CRITICAL'
            WHEN disk_percent >= 75 THEN '🟡 WARNING'
            ELSE '✅ OK'
        END AS disk_status,
        collected_at
    FROM v_latest_metrics
    WHERE status = 'online'
      AND (
          cpu_percent >= 70 OR 
          memory_percent >= 75 OR 
          disk_percent >= 75
      )
    ORDER BY 
        (CASE WHEN cpu_percent >= 90 OR memory_percent >= 85 OR disk_percent >= 90 THEN 1 ELSE 2 END),
        disk_percent DESC,
        cpu_percent DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_top_cpu` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_top_cpu`(IN top_n INT)
BEGIN
    SELECT 
        server_name,
        server_os,
        ROUND(cpu_percent, 1) AS cpu,
        ROUND(memory_percent, 1) AS memory,
        ROUND(disk_percent, 1) AS disk,
        CONCAT(ROUND(cpu_percent, 1), '%') AS cpu_display
    FROM v_latest_metrics
    WHERE status = 'online'
    ORDER BY cpu_percent DESC
    LIMIT top_n;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Final view structure for view `v_latest_metrics`
--

/*!50001 DROP VIEW IF EXISTS `v_latest_metrics`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_latest_metrics` AS select `s`.`id` AS `server_id`,`s`.`name` AS `server_name`,`s`.`type` AS `server_type`,`s`.`os` AS `server_os`,`sm`.`hostname` AS `hostname`,`sm`.`cpu_percent` AS `cpu_percent`,`sm`.`memory_percent` AS `memory_percent`,round(((`sm`.`memory_used` / 1024) / 1024),2) AS `memory_used_mb`,round(((`sm`.`memory_total` / 1024) / 1024),2) AS `memory_total_mb`,`sm`.`disk_percent` AS `disk_percent`,`sm`.`disk_used` AS `disk_used_bytes`,`sm`.`disk_total` AS `disk_total_bytes`,round((((`sm`.`disk_used` / 1024) / 1024) / 1024),2) AS `disk_used_gb`,round((((`sm`.`disk_total` / 1024) / 1024) / 1024),2) AS `disk_total_gb`,`sm`.`network_rx` AS `network_rx_bytes`,`sm`.`network_tx` AS `network_tx_bytes`,`sm`.`load_avg_1` AS `load_avg_1`,`sm`.`load_avg_5` AS `load_avg_5`,`sm`.`load_avg_15` AS `load_avg_15`,`sm`.`collected_at` AS `collected_at`,(case when (`sm`.`collected_at` >= (now() - interval 5 minute)) then 'online' else 'offline' end) AS `status` from (`servers` `s` left join (select `system_metrics`.`server_id` AS `server_id`,`system_metrics`.`hostname` AS `hostname`,`system_metrics`.`cpu_percent` AS `cpu_percent`,`system_metrics`.`memory_percent` AS `memory_percent`,`system_metrics`.`memory_used` AS `memory_used`,`system_metrics`.`memory_total` AS `memory_total`,`system_metrics`.`disk_percent` AS `disk_percent`,`system_metrics`.`disk_used` AS `disk_used`,`system_metrics`.`disk_total` AS `disk_total`,`system_metrics`.`network_rx` AS `network_rx`,`system_metrics`.`network_tx` AS `network_tx`,`system_metrics`.`load_avg_1` AS `load_avg_1`,`system_metrics`.`load_avg_5` AS `load_avg_5`,`system_metrics`.`load_avg_15` AS `load_avg_15`,`system_metrics`.`collected_at` AS `collected_at`,row_number() OVER (PARTITION BY `system_metrics`.`server_id` ORDER BY `system_metrics`.`collected_at` desc )  AS `rn` from `system_metrics`) `sm` on(((`s`.`id` = `sm`.`server_id`) and (`sm`.`rn` = 1)))) where (`s`.`is_active` = 1) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_server_status`
--

/*!50001 DROP VIEW IF EXISTS `v_server_status`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_server_status` AS select `s`.`id` AS `id`,`s`.`name` AS `name`,`s`.`type` AS `type`,`s`.`os` AS `os`,`s`.`url` AS `url`,`s`.`is_active` AS `is_active`,`sm`.`cpu_percent` AS `cpu_percent`,`sm`.`memory_percent` AS `memory_percent`,`sm`.`disk_percent` AS `disk_percent`,`sm`.`collected_at` AS `last_update`,(case when (`sm`.`collected_at` >= (now() - interval 5 minute)) then 'online' else 'offline' end) AS `status` from (`servers` `s` left join (select `system_metrics`.`server_id` AS `server_id`,`system_metrics`.`cpu_percent` AS `cpu_percent`,`system_metrics`.`memory_percent` AS `memory_percent`,`system_metrics`.`disk_percent` AS `disk_percent`,`system_metrics`.`collected_at` AS `collected_at` from `system_metrics` where (`system_metrics`.`server_id`,`system_metrics`.`collected_at`) in (select `system_metrics`.`server_id`,max(`system_metrics`.`collected_at`) from `system_metrics` group by `system_metrics`.`server_id`)) `sm` on((`s`.`id` = `sm`.`server_id`))) where (`s`.`is_active` = true) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-01-28  0:08:36

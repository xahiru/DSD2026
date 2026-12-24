-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: scholarship_db
-- ------------------------------------------------------
-- Server version	8.0.46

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
-- Current Database: `scholarship_db`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `scholarship_db` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `scholarship_db`;

--
-- Table structure for table `academic_term`
--

DROP TABLE IF EXISTS `academic_term`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `academic_term` (
  `term_id` int NOT NULL AUTO_INCREMENT,
  `term_name` varchar(30) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `is_current` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`term_id`),
  UNIQUE KEY `uq_term_name` (`term_name`),
  CONSTRAINT `chk_term_dates` CHECK ((`start_date` < `end_date`))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `academic_term`
--

LOCK TABLES `academic_term` WRITE;
/*!40000 ALTER TABLE `academic_term` DISABLE KEYS */;
INSERT INTO `academic_term` VALUES (1,'2024-2025 Fall','2024-09-01','2025-01-15',0),(2,'2024-2025 Spring','2025-02-20','2025-07-10',0),(3,'2025-2026 Fall','2025-09-01','2026-01-15',0),(4,'2025-2026 Spring','2026-02-20','2026-07-10',0),(5,'2026-2027 Fall','2026-09-01','2027-01-15',1);
/*!40000 ALTER TABLE `academic_term` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `app_account`
--

DROP TABLE IF EXISTS `app_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `app_account` (
  `account_id` int NOT NULL AUTO_INCREMENT,
  `db_username` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  `role_name` enum('student','reviewer','committee','finance','admin') NOT NULL,
  `student_id` varchar(11) DEFAULT NULL,
  `reviewer_id` int DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  PRIMARY KEY (`account_id`),
  UNIQUE KEY `uq_account_username` (`db_username`),
  KEY `fk_account_student` (`student_id`),
  KEY `fk_account_reviewer` (`reviewer_id`),
  CONSTRAINT `fk_account_reviewer` FOREIGN KEY (`reviewer_id`) REFERENCES `reviewer` (`reviewer_id`),
  CONSTRAINT `fk_account_student` FOREIGN KEY (`student_id`) REFERENCES `student` (`student_id`),
  CONSTRAINT `chk_account_identity` CHECK ((((`role_name` = _utf8mb4'student') and (`student_id` is not null) and (`reviewer_id` is null)) or ((`role_name` = _utf8mb4'reviewer') and (`reviewer_id` is not null) and (`student_id` is null)) or ((`role_name` in (_utf8mb4'committee',_utf8mb4'finance',_utf8mb4'admin')) and (`student_id` is null) and (`reviewer_id` is null))))
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `app_account`
--

LOCK TABLES `app_account` WRITE;
/*!40000 ALTER TABLE `app_account` DISABLE KEYS */;
INSERT INTO `app_account` VALUES (1,'s20243120001','Magar Krishna','student','20243120001',NULL,1),(2,'s20243120018','Paudel Sangam','student','20243120018',NULL,1),(3,'s20243120026','Liza Mst Sadia Afrin','student','20243120026',NULL,1),(4,'rev_li','Dr. Li Ming','reviewer',NULL,1,1),(5,'com_wang','Prof. Wang (Committee)','committee',NULL,NULL,1),(6,'fin_zhao','Ms. Zhao (Finance)','finance',NULL,NULL,1),(7,'admin_app','System Administrator','admin',NULL,NULL,1);
/*!40000 ALTER TABLE `app_account` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `application`
--

DROP TABLE IF EXISTS `application`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `application` (
  `application_id` int NOT NULL AUTO_INCREMENT,
  `student_id` varchar(11) NOT NULL,
  `cycle_id` int NOT NULL,
  `statement` text,
  `family_income` decimal(10,2) NOT NULL,
  `status` enum('submitted','under_review','shortlisted','awarded','rejected','withdrawn') NOT NULL DEFAULT 'submitted',
  `submitted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`application_id`),
  UNIQUE KEY `uq_application_student_cycle` (`student_id`,`cycle_id`),
  KEY `idx_application_cycle_status_submitted` (`cycle_id`,`status`,`submitted_at`),
  CONSTRAINT `fk_application_cycle` FOREIGN KEY (`cycle_id`) REFERENCES `scholarship_cycle` (`cycle_id`),
  CONSTRAINT `fk_application_student` FOREIGN KEY (`student_id`) REFERENCES `student` (`student_id`),
  CONSTRAINT `chk_application_income` CHECK ((`family_income` >= 0))
) ENGINE=InnoDB AUTO_INCREMENT=61 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `application`
--

LOCK TABLES `application` WRITE;
/*!40000 ALTER TABLE `application` DISABLE KEYS */;
INSERT INTO `application` VALUES (1,'20243120001',1,'Financial support would reduce my family burden and let me focus on study.',8100.00,'awarded','2024-09-21 09:07:00'),(2,'20243120023',1,'I respectfully apply for this scholarship to support my studies.',8900.00,'awarded','2024-09-13 14:41:00'),(3,'20233120009',1,'Financial support would reduce my family burden and let me focus on study.',8400.00,'awarded','2024-09-22 10:03:00'),(4,'20243120009',1,'Financial support would reduce my family burden and let me focus on study.',8400.00,'awarded','2024-09-23 11:03:00'),(5,'20253120009',1,'Financial support would reduce my family burden and let me focus on study.',8400.00,'rejected','2024-09-24 12:03:00'),(6,'20243120032',1,'I have maintained strong academic results and want to continue my research.',9200.00,'rejected','2024-09-19 09:44:00'),(7,'20233120018',2,'I respectfully apply for this scholarship to support my studies.',16100.00,'awarded','2024-09-29 08:06:00'),(8,'20233120004',2,'Financial support would reduce my family burden and let me focus on study.',15400.00,'awarded','2024-09-13 13:28:00'),(9,'20243120004',2,'Financial support would reduce my family burden and let me focus on study.',15400.00,'awarded','2024-09-14 14:28:00'),(10,'20253120004',2,'Financial support would reduce my family burden and let me focus on study.',15400.00,'rejected','2024-09-15 15:28:00'),(11,'20243120041',2,'I have served the community through volunteering and believe I meet the criteria.',17300.00,'rejected','2024-09-27 08:47:00'),(12,'20243120023',3,'Financial support would reduce my family burden and let me focus on study.',9100.00,'awarded','2025-03-17 13:41:00'),(13,'20233120009',3,'I respectfully apply for this scholarship to support my studies.',8600.00,'awarded','2025-03-26 09:03:00'),(14,'20243120009',3,'I respectfully apply for this scholarship to support my studies.',8600.00,'awarded','2025-03-02 10:03:00'),(15,'20253120009',3,'I respectfully apply for this scholarship to support my studies.',8600.00,'awarded','2025-03-03 11:03:00'),(16,'20243120001',3,'I respectfully apply for this scholarship to support my studies.',8300.00,'rejected','2025-03-05 13:07:00'),(17,'20243120032',3,'I have served the community through volunteering and believe I meet the criteria.',9400.00,'rejected','2025-03-24 09:44:00'),(18,'20233120018',4,'Financial support would reduce my family burden and let me focus on study.',16300.00,'awarded','2025-03-09 08:06:00'),(19,'20233120004',4,'I respectfully apply for this scholarship to support my studies.',15600.00,'awarded','2025-03-18 13:28:00'),(20,'20243120004',4,'I respectfully apply for this scholarship to support my studies.',15600.00,'awarded','2025-03-19 14:28:00'),(21,'20253120004',4,'I respectfully apply for this scholarship to support my studies.',15600.00,'rejected','2025-03-20 15:28:00'),(22,'20243120041',4,'I have maintained strong academic results and want to continue my research.',17500.00,'rejected','2025-03-07 08:47:00'),(23,'20243120027',5,'I respectfully apply for this scholarship to support my studies.',16900.00,'awarded','2025-03-18 08:09:00'),(24,'20243120018',5,'I have served the community through volunteering and believe I meet the criteria.',16400.00,'awarded','2025-03-17 09:06:00'),(25,'20243120026',5,'I have served the community through volunteering and believe I meet the criteria.',16800.00,'rejected','2025-03-17 09:02:00'),(26,'20233120013',5,'Financial support would reduce my family burden and let me focus on study.',16100.00,'rejected','2025-03-04 15:31:00'),(27,'20243120001',6,'I have served the community through volunteering and believe I meet the criteria.',8600.00,'awarded','2025-09-13 09:00:00'),(28,'20243120023',6,'I have maintained strong academic results and want to continue my research.',9400.00,'awarded','2025-09-16 10:00:00'),(29,'20233120009',6,'I have served the community through volunteering and believe I meet the criteria.',8900.00,'awarded','2025-09-23 11:00:00'),(30,'20243120009',6,'I have served the community through volunteering and believe I meet the criteria.',8900.00,'awarded','2025-09-24 12:00:00'),(31,'20253120009',6,'I have served the community through volunteering and believe I meet the criteria.',8900.00,'rejected','2025-09-25 13:00:00'),(32,'20243120032',6,'Financial support would reduce my family burden and let me focus on study.',9700.00,'rejected','2025-09-29 14:00:00'),(33,'20233120018',7,'I have maintained strong academic results and want to continue my research.',16600.00,'awarded','2025-09-14 08:06:00'),(34,'20233120004',7,'I have served the community through volunteering and believe I meet the criteria.',15800.00,'awarded','2025-09-23 13:28:00'),(35,'20243120004',7,'I have served the community through volunteering and believe I meet the criteria.',15800.00,'awarded','2025-09-24 14:28:00'),(36,'20253120004',7,'I have served the community through volunteering and believe I meet the criteria.',15800.00,'rejected','2025-09-25 15:28:00'),(37,'20243120041',7,'I respectfully apply for this scholarship to support my studies.',17800.00,'rejected','2025-09-12 08:47:00'),(38,'20243120027',8,'I have served the community through volunteering and believe I meet the criteria.',17200.00,'awarded','2025-09-23 08:09:00'),(39,'20243120018',8,'Financial support would reduce my family burden and let me focus on study.',16700.00,'awarded','2025-09-22 09:06:00'),(40,'20243120026',8,'Financial support would reduce my family burden and let me focus on study.',17100.00,'rejected','2025-09-22 09:02:00'),(41,'20233120013',8,'I have maintained strong academic results and want to continue my research.',16400.00,'rejected','2025-10-04 15:31:00'),(42,'20243120023',9,'I respectfully apply for this scholarship to support my studies.',9700.00,'under_review','2026-03-03 09:09:00'),(43,'20233120009',9,'Financial support would reduce my family burden and let me focus on study.',9200.00,'under_review','2026-03-04 10:27:00'),(44,'20243120009',9,'Financial support would reduce my family burden and let me focus on study.',9200.00,'under_review','2026-03-05 11:27:00'),(45,'20253120009',9,'Financial support would reduce my family burden and let me focus on study.',9200.00,'under_review','2026-03-06 12:27:00'),(46,'20243120001',9,'Financial support would reduce my family burden and let me focus on study.',8900.00,'under_review','2026-03-07 13:03:00'),(47,'20243120032',9,'I have maintained strong academic results and want to continue my research.',10000.00,'under_review','2026-03-08 09:36:00'),(48,'20233120018',10,'I respectfully apply for this scholarship to support my studies.',16900.00,'under_review','2026-03-02 10:00:00'),(49,'20233120004',10,'Financial support would reduce my family burden and let me focus on study.',16100.00,'under_review','2026-03-03 11:00:00'),(50,'20243120004',10,'Financial support would reduce my family burden and let me focus on study.',16100.00,'under_review','2026-03-04 12:00:00'),(51,'20253120004',10,'Financial support would reduce my family burden and let me focus on study.',16100.00,'under_review','2026-03-05 13:00:00'),(52,'20243120023',11,'Financial support would reduce my family burden and let me focus on study.',17200.00,'submitted','2026-12-20 19:19:56'),(53,'20233120009',11,'I respectfully apply for this scholarship to support my studies.',16500.00,'submitted','2026-12-20 19:19:56');
/*!40000 ALTER TABLE `application` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_application_after_insert` AFTER INSERT ON `application` FOR EACH ROW BEGIN
  INSERT INTO application_status_log
    (application_id, old_status, new_status, changed_by, note)
  VALUES
    (NEW.application_id, NULL, NEW.status, SUBSTRING_INDEX(USER(), '@', 1),
     'Application created');
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_application_after_update` AFTER UPDATE ON `application` FOR EACH ROW BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO application_status_log
      (application_id, old_status, new_status, changed_by, note)
    VALUES
      (NEW.application_id, OLD.status, NEW.status, SUBSTRING_INDEX(USER(), '@', 1),
       'Status changed');
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `application_document`
--

DROP TABLE IF EXISTS `application_document`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `application_document` (
  `doc_id` int NOT NULL AUTO_INCREMENT,
  `application_id` int NOT NULL,
  `doc_type` enum('transcript','income_certificate','recommendation','other') NOT NULL,
  `file_ref` varchar(255) NOT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `verification_status` enum('pending','verified','rejected') NOT NULL DEFAULT 'pending',
  `verified_by` varchar(32) DEFAULT NULL,
  `verified_at` datetime DEFAULT NULL,
  PRIMARY KEY (`doc_id`),
  UNIQUE KEY `uq_app_doc_type` (`application_id`,`doc_type`),
  KEY `idx_document_status_uploaded` (`verification_status`,`uploaded_at`),
  CONSTRAINT `fk_app_doc_application` FOREIGN KEY (`application_id`) REFERENCES `application` (`application_id`) ON DELETE CASCADE,
  CONSTRAINT `chk_app_doc_verified` CHECK ((((`verification_status` = _utf8mb4'pending') and (`verified_by` is null) and (`verified_at` is null)) or ((`verification_status` <> _utf8mb4'pending') and (`verified_by` is not null) and (`verified_at` is not null))))
) ENGINE=InnoDB AUTO_INCREMENT=97 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `application_document`
--

LOCK TABLES `application_document` WRITE;
/*!40000 ALTER TABLE `application_document` DISABLE KEYS */;
INSERT INTO `application_document` VALUES (1,1,'transcript','docs/app-0001/transcript.pdf','2024-09-21 10:07:00','verified','com_wang','2024-09-22 09:07:00'),(2,1,'income_certificate','docs/app-0001/income_certificate.pdf','2024-09-21 10:07:00','verified','com_wang','2024-09-22 09:07:00'),(3,2,'transcript','docs/app-0002/transcript.pdf','2024-09-13 15:41:00','verified','com_wang','2024-09-14 14:41:00'),(4,2,'income_certificate','docs/app-0002/income_certificate.pdf','2024-09-13 15:41:00','verified','com_wang','2024-09-14 14:41:00'),(5,3,'transcript','docs/app-0003/transcript.pdf','2024-09-22 11:03:00','verified','com_wang','2024-09-23 10:03:00'),(6,3,'income_certificate','docs/app-0003/income_certificate.pdf','2024-09-22 11:03:00','verified','com_wang','2024-09-23 10:03:00'),(7,3,'recommendation','docs/app-0003/recommendation.pdf','2024-09-22 11:03:00','verified','com_wang','2024-09-23 10:03:00'),(8,4,'transcript','docs/app-0004/transcript.pdf','2024-09-23 12:03:00','verified','com_wang','2024-09-24 11:03:00'),(9,4,'income_certificate','docs/app-0004/income_certificate.pdf','2024-09-23 12:03:00','verified','com_wang','2024-09-24 11:03:00'),(10,5,'transcript','docs/app-0005/transcript.pdf','2024-09-24 13:03:00','verified','com_wang','2024-09-25 12:03:00'),(11,5,'income_certificate','docs/app-0005/income_certificate.pdf','2024-09-24 13:03:00','verified','com_wang','2024-09-25 12:03:00'),(12,6,'transcript','docs/app-0006/transcript.pdf','2024-09-19 10:44:00','verified','com_wang','2024-09-20 09:44:00'),(13,6,'income_certificate','docs/app-0006/income_certificate.pdf','2024-09-19 10:44:00','verified','com_wang','2024-09-20 09:44:00'),(14,6,'recommendation','docs/app-0006/recommendation.pdf','2024-09-19 10:44:00','verified','com_wang','2024-09-20 09:44:00'),(15,7,'transcript','docs/app-0007/transcript.pdf','2024-09-29 09:06:00','verified','com_wang','2024-09-30 08:06:00'),(16,8,'transcript','docs/app-0008/transcript.pdf','2024-09-13 14:28:00','verified','com_wang','2024-09-14 13:28:00'),(17,9,'transcript','docs/app-0009/transcript.pdf','2024-09-14 15:28:00','verified','com_wang','2024-09-15 14:28:00'),(18,9,'recommendation','docs/app-0009/recommendation.pdf','2024-09-14 15:28:00','verified','com_wang','2024-09-15 14:28:00'),(19,10,'transcript','docs/app-0010/transcript.pdf','2024-09-15 16:28:00','verified','com_wang','2024-09-16 15:28:00'),(20,11,'transcript','docs/app-0011/transcript.pdf','2024-09-27 09:47:00','verified','com_wang','2024-09-28 08:47:00'),(21,12,'transcript','docs/app-0012/transcript.pdf','2025-03-17 14:41:00','verified','com_wang','2025-03-18 13:41:00'),(22,12,'income_certificate','docs/app-0012/income_certificate.pdf','2025-03-17 14:41:00','verified','com_wang','2025-03-18 13:41:00'),(23,12,'recommendation','docs/app-0012/recommendation.pdf','2025-03-17 14:41:00','verified','com_wang','2025-03-18 13:41:00'),(24,13,'transcript','docs/app-0013/transcript.pdf','2025-03-26 10:03:00','verified','com_wang','2025-03-27 09:03:00'),(25,13,'income_certificate','docs/app-0013/income_certificate.pdf','2025-03-26 10:03:00','verified','com_wang','2025-03-27 09:03:00'),(26,14,'transcript','docs/app-0014/transcript.pdf','2025-03-02 11:03:00','verified','com_wang','2025-03-03 10:03:00'),(27,14,'income_certificate','docs/app-0014/income_certificate.pdf','2025-03-02 11:03:00','verified','com_wang','2025-03-03 10:03:00'),(28,15,'transcript','docs/app-0015/transcript.pdf','2025-03-03 12:03:00','verified','com_wang','2025-03-04 11:03:00'),(29,15,'income_certificate','docs/app-0015/income_certificate.pdf','2025-03-03 12:03:00','verified','com_wang','2025-03-04 11:03:00'),(30,15,'recommendation','docs/app-0015/recommendation.pdf','2025-03-03 12:03:00','verified','com_wang','2025-03-04 11:03:00'),(31,16,'transcript','docs/app-0016/transcript.pdf','2025-03-05 14:07:00','verified','com_wang','2025-03-06 13:07:00'),(32,16,'income_certificate','docs/app-0016/income_certificate.pdf','2025-03-05 14:07:00','verified','com_wang','2025-03-06 13:07:00'),(33,17,'transcript','docs/app-0017/transcript.pdf','2025-03-24 10:44:00','verified','com_wang','2025-03-25 09:44:00'),(34,17,'income_certificate','docs/app-0017/income_certificate.pdf','2025-03-24 10:44:00','verified','com_wang','2025-03-25 09:44:00'),(35,18,'transcript','docs/app-0018/transcript.pdf','2025-03-09 09:06:00','verified','com_wang','2025-03-10 08:06:00'),(36,18,'recommendation','docs/app-0018/recommendation.pdf','2025-03-09 09:06:00','verified','com_wang','2025-03-10 08:06:00'),(37,19,'transcript','docs/app-0019/transcript.pdf','2025-03-18 14:28:00','verified','com_wang','2025-03-19 13:28:00'),(38,20,'transcript','docs/app-0020/transcript.pdf','2025-03-19 15:28:00','verified','com_wang','2025-03-20 14:28:00'),(39,21,'transcript','docs/app-0021/transcript.pdf','2025-03-20 16:28:00','verified','com_wang','2025-03-21 15:28:00'),(40,21,'recommendation','docs/app-0021/recommendation.pdf','2025-03-20 16:28:00','verified','com_wang','2025-03-21 15:28:00'),(41,22,'transcript','docs/app-0022/transcript.pdf','2025-03-07 09:47:00','verified','com_wang','2025-03-08 08:47:00'),(42,23,'transcript','docs/app-0023/transcript.pdf','2025-03-18 09:09:00','verified','com_wang','2025-03-19 08:09:00'),(43,24,'transcript','docs/app-0024/transcript.pdf','2025-03-17 10:06:00','verified','com_wang','2025-03-18 09:06:00'),(44,24,'recommendation','docs/app-0024/recommendation.pdf','2025-03-17 10:06:00','verified','com_wang','2025-03-18 09:06:00'),(45,25,'transcript','docs/app-0025/transcript.pdf','2025-03-17 10:02:00','verified','com_wang','2025-03-18 09:02:00'),(46,26,'transcript','docs/app-0026/transcript.pdf','2025-03-04 16:31:00','verified','com_wang','2025-03-05 15:31:00'),(47,27,'transcript','docs/app-0027/transcript.pdf','2025-09-13 10:00:00','verified','com_wang','2025-09-14 09:00:00'),(48,27,'income_certificate','docs/app-0027/income_certificate.pdf','2025-09-13 10:00:00','verified','com_wang','2025-09-14 09:00:00'),(49,27,'recommendation','docs/app-0027/recommendation.pdf','2025-09-13 10:00:00','verified','com_wang','2025-09-14 09:00:00'),(50,28,'transcript','docs/app-0028/transcript.pdf','2025-09-16 11:00:00','verified','com_wang','2025-09-17 10:00:00'),(51,28,'income_certificate','docs/app-0028/income_certificate.pdf','2025-09-16 11:00:00','verified','com_wang','2025-09-17 10:00:00'),(52,29,'transcript','docs/app-0029/transcript.pdf','2025-09-23 12:00:00','verified','com_wang','2025-09-24 11:00:00'),(53,29,'income_certificate','docs/app-0029/income_certificate.pdf','2025-09-23 12:00:00','verified','com_wang','2025-09-24 11:00:00'),(54,30,'transcript','docs/app-0030/transcript.pdf','2025-09-24 13:00:00','verified','com_wang','2025-09-25 12:00:00'),(55,30,'income_certificate','docs/app-0030/income_certificate.pdf','2025-09-24 13:00:00','verified','com_wang','2025-09-25 12:00:00'),(56,30,'recommendation','docs/app-0030/recommendation.pdf','2025-09-24 13:00:00','verified','com_wang','2025-09-25 12:00:00'),(57,31,'transcript','docs/app-0031/transcript.pdf','2025-09-25 14:00:00','verified','com_wang','2025-09-26 13:00:00'),(58,31,'income_certificate','docs/app-0031/income_certificate.pdf','2025-09-25 14:00:00','verified','com_wang','2025-09-26 13:00:00'),(59,32,'transcript','docs/app-0032/transcript.pdf','2025-09-29 15:00:00','verified','com_wang','2025-09-30 14:00:00'),(60,32,'income_certificate','docs/app-0032/income_certificate.pdf','2025-09-29 15:00:00','verified','com_wang','2025-09-30 14:00:00'),(61,33,'transcript','docs/app-0033/transcript.pdf','2025-09-14 09:06:00','verified','com_wang','2025-09-15 08:06:00'),(62,33,'recommendation','docs/app-0033/recommendation.pdf','2025-09-14 09:06:00','verified','com_wang','2025-09-15 08:06:00'),(63,34,'transcript','docs/app-0034/transcript.pdf','2025-09-23 14:28:00','verified','com_wang','2025-09-24 13:28:00'),(64,35,'transcript','docs/app-0035/transcript.pdf','2025-09-24 15:28:00','verified','com_wang','2025-09-25 14:28:00'),(65,36,'transcript','docs/app-0036/transcript.pdf','2025-09-25 16:28:00','verified','com_wang','2025-09-26 15:28:00'),(66,36,'recommendation','docs/app-0036/recommendation.pdf','2025-09-25 16:28:00','verified','com_wang','2025-09-26 15:28:00'),(67,37,'transcript','docs/app-0037/transcript.pdf','2025-09-12 09:47:00','verified','com_wang','2025-09-13 08:47:00'),(68,38,'transcript','docs/app-0038/transcript.pdf','2025-09-23 09:09:00','verified','com_wang','2025-09-24 08:09:00'),(69,39,'transcript','docs/app-0039/transcript.pdf','2025-09-22 10:06:00','verified','com_wang','2025-09-23 09:06:00'),(70,39,'recommendation','docs/app-0039/recommendation.pdf','2025-09-22 10:06:00','verified','com_wang','2025-09-23 09:06:00'),(71,40,'transcript','docs/app-0040/transcript.pdf','2025-09-22 10:02:00','verified','com_wang','2025-09-23 09:02:00'),(72,41,'transcript','docs/app-0041/transcript.pdf','2025-10-04 16:31:00','verified','com_wang','2025-10-05 15:31:00'),(73,42,'transcript','docs/app-0042/transcript.pdf','2026-03-03 10:09:00','verified','com_wang','2026-03-04 09:09:00'),(74,42,'income_certificate','docs/app-0042/income_certificate.pdf','2026-03-03 10:09:00','verified','com_wang','2026-03-04 09:09:00'),(75,42,'recommendation','docs/app-0042/recommendation.pdf','2026-03-03 10:09:00','verified','com_wang','2026-03-04 09:09:00'),(76,43,'transcript','docs/app-0043/transcript.pdf','2026-03-04 11:27:00','verified','com_wang','2026-03-05 10:27:00'),(77,43,'income_certificate','docs/app-0043/income_certificate.pdf','2026-03-04 11:27:00','verified','com_wang','2026-03-05 10:27:00'),(78,44,'transcript','docs/app-0044/transcript.pdf','2026-03-05 12:27:00','verified','com_wang','2026-03-06 11:27:00'),(79,44,'income_certificate','docs/app-0044/income_certificate.pdf','2026-03-05 12:27:00','verified','com_wang','2026-03-06 11:27:00'),(80,45,'transcript','docs/app-0045/transcript.pdf','2026-03-06 13:27:00','verified','com_wang','2026-03-07 12:27:00'),(81,45,'income_certificate','docs/app-0045/income_certificate.pdf','2026-03-06 13:27:00','verified','com_wang','2026-03-07 12:27:00'),(82,45,'recommendation','docs/app-0045/recommendation.pdf','2026-03-06 13:27:00','verified','com_wang','2026-03-07 12:27:00'),(83,46,'transcript','docs/app-0046/transcript.pdf','2026-03-07 14:03:00','verified','com_wang','2026-03-08 13:03:00'),(84,46,'income_certificate','docs/app-0046/income_certificate.pdf','2026-03-07 14:03:00','verified','com_wang','2026-03-08 13:03:00'),(85,47,'transcript','docs/app-0047/transcript.pdf','2026-03-08 10:36:00','verified','com_wang','2026-03-09 09:36:00'),(86,47,'income_certificate','docs/app-0047/income_certificate.pdf','2026-03-08 10:36:00','verified','com_wang','2026-03-09 09:36:00'),(87,48,'transcript','docs/app-0048/transcript.pdf','2026-03-02 11:00:00','verified','com_wang','2026-03-03 10:00:00'),(88,48,'recommendation','docs/app-0048/recommendation.pdf','2026-03-02 11:00:00','verified','com_wang','2026-03-03 10:00:00'),(89,49,'transcript','docs/app-0049/transcript.pdf','2026-03-03 12:00:00','verified','com_wang','2026-03-04 11:00:00'),(90,50,'transcript','docs/app-0050/transcript.pdf','2026-03-04 13:00:00','verified','com_wang','2026-03-05 12:00:00'),(91,51,'transcript','docs/app-0051/transcript.pdf','2026-03-05 14:00:00','pending',NULL,NULL),(92,51,'recommendation','docs/app-0051/recommendation.pdf','2026-03-05 14:00:00','verified','com_wang','2026-03-06 13:00:00'),(93,52,'transcript','docs/app-0052/transcript.pdf','2026-12-20 19:19:56','pending',NULL,NULL),(94,53,'transcript','docs/app-0053/transcript.pdf','2026-12-20 19:19:56','pending',NULL,NULL);
/*!40000 ALTER TABLE `application_document` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `application_status_log`
--

DROP TABLE IF EXISTS `application_status_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `application_status_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT,
  `application_id` int NOT NULL,
  `old_status` varchar(20) DEFAULT NULL,
  `new_status` varchar(20) NOT NULL,
  `changed_by` varchar(64) NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `note` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`log_id`),
  KEY `fk_status_log_application` (`application_id`),
  CONSTRAINT `fk_status_log_application` FOREIGN KEY (`application_id`) REFERENCES `application` (`application_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=158 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `application_status_log`
--

LOCK TABLES `application_status_log` WRITE;
/*!40000 ALTER TABLE `application_status_log` DISABLE KEYS */;
INSERT INTO `application_status_log` VALUES (1,1,NULL,'submitted','s20243120001','2024-09-21 09:07:00','Application submitted'),(2,1,'submitted','under_review','com_wang','2024-09-28 09:07:00','Documents verified, sent for review'),(3,1,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(4,2,NULL,'submitted','s20243120023','2024-09-13 14:41:00','Application submitted'),(5,2,'submitted','under_review','com_wang','2024-09-20 14:41:00','Documents verified, sent for review'),(6,2,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(7,3,NULL,'submitted','s20233120009','2024-09-22 10:03:00','Application submitted'),(8,3,'submitted','under_review','com_wang','2024-09-29 10:03:00','Documents verified, sent for review'),(9,3,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(10,4,NULL,'submitted','s20243120009','2024-09-23 11:03:00','Application submitted'),(11,4,'submitted','under_review','com_wang','2024-09-30 11:03:00','Documents verified, sent for review'),(12,4,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(13,5,NULL,'submitted','s20253120009','2024-09-24 12:03:00','Application submitted'),(14,5,'submitted','under_review','com_wang','2024-10-01 12:03:00','Documents verified, sent for review'),(15,5,'under_review','rejected','com_wang','2024-10-30 10:05:59','Not selected within the quota'),(16,6,NULL,'submitted','s20243120032','2024-09-19 09:44:00','Application submitted'),(17,6,'submitted','under_review','com_wang','2024-09-26 09:44:00','Documents verified, sent for review'),(18,6,'under_review','rejected','com_wang','2024-10-30 10:05:59','Not selected within the quota'),(19,7,NULL,'submitted','s20233120018','2024-09-29 08:06:00','Application submitted'),(20,7,'submitted','under_review','com_wang','2024-10-06 08:06:00','Documents verified, sent for review'),(21,7,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(22,8,NULL,'submitted','s20233120004','2024-09-13 13:28:00','Application submitted'),(23,8,'submitted','under_review','com_wang','2024-09-20 13:28:00','Documents verified, sent for review'),(24,8,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(25,9,NULL,'submitted','s20243120004','2024-09-14 14:28:00','Application submitted'),(26,9,'submitted','under_review','com_wang','2024-09-21 14:28:00','Documents verified, sent for review'),(27,9,'under_review','awarded','com_wang','2024-10-30 10:00:59','Selected after committee ranking'),(28,10,NULL,'submitted','s20253120004','2024-09-15 15:28:00','Application submitted'),(29,10,'submitted','under_review','com_wang','2024-09-22 15:28:00','Documents verified, sent for review'),(30,10,'under_review','rejected','com_wang','2024-10-30 10:05:59','Not selected within the quota'),(31,11,NULL,'submitted','s20243120041','2024-09-27 08:47:00','Application submitted'),(32,11,'submitted','under_review','com_wang','2024-10-04 08:47:00','Documents verified, sent for review'),(33,11,'under_review','rejected','com_wang','2024-10-30 10:05:59','Not selected within the quota'),(34,12,NULL,'submitted','s20243120023','2025-03-17 13:41:00','Application submitted'),(35,12,'submitted','under_review','com_wang','2025-03-24 13:41:00','Documents verified, sent for review'),(36,12,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(37,13,NULL,'submitted','s20233120009','2025-03-26 09:03:00','Application submitted'),(38,13,'submitted','under_review','com_wang','2025-04-02 09:03:00','Documents verified, sent for review'),(39,13,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(40,14,NULL,'submitted','s20243120009','2025-03-02 10:03:00','Application submitted'),(41,14,'submitted','under_review','com_wang','2025-03-09 10:03:00','Documents verified, sent for review'),(42,14,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(43,15,NULL,'submitted','s20253120009','2025-03-03 11:03:00','Application submitted'),(44,15,'submitted','under_review','com_wang','2025-03-10 11:03:00','Documents verified, sent for review'),(45,15,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(46,16,NULL,'submitted','s20243120001','2025-03-05 13:07:00','Application submitted'),(47,16,'submitted','under_review','com_wang','2025-03-12 13:07:00','Documents verified, sent for review'),(48,16,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(49,17,NULL,'submitted','s20243120032','2025-03-24 09:44:00','Application submitted'),(50,17,'submitted','under_review','com_wang','2025-03-31 09:44:00','Documents verified, sent for review'),(51,17,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(52,18,NULL,'submitted','s20233120018','2025-03-09 08:06:00','Application submitted'),(53,18,'submitted','under_review','com_wang','2025-03-16 08:06:00','Documents verified, sent for review'),(54,18,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(55,19,NULL,'submitted','s20233120004','2025-03-18 13:28:00','Application submitted'),(56,19,'submitted','under_review','com_wang','2025-03-25 13:28:00','Documents verified, sent for review'),(57,19,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(58,20,NULL,'submitted','s20243120004','2025-03-19 14:28:00','Application submitted'),(59,20,'submitted','under_review','com_wang','2025-03-26 14:28:00','Documents verified, sent for review'),(60,20,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(61,21,NULL,'submitted','s20253120004','2025-03-20 15:28:00','Application submitted'),(62,21,'submitted','under_review','com_wang','2025-03-27 15:28:00','Documents verified, sent for review'),(63,21,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(64,22,NULL,'submitted','s20243120041','2025-03-07 08:47:00','Application submitted'),(65,22,'submitted','under_review','com_wang','2025-03-14 08:47:00','Documents verified, sent for review'),(66,22,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(67,23,NULL,'submitted','s20243120027','2025-03-18 08:09:00','Application submitted'),(68,23,'submitted','under_review','com_wang','2025-03-25 08:09:00','Documents verified, sent for review'),(69,23,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(70,24,NULL,'submitted','s20243120018','2025-03-17 09:06:00','Application submitted'),(71,24,'submitted','under_review','com_wang','2025-03-24 09:06:00','Documents verified, sent for review'),(72,24,'under_review','awarded','com_wang','2025-04-20 10:00:59','Selected after committee ranking'),(73,25,NULL,'submitted','s20243120026','2025-03-17 09:02:00','Application submitted'),(74,25,'submitted','under_review','com_wang','2025-03-24 09:02:00','Documents verified, sent for review'),(75,25,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(76,26,NULL,'submitted','s20233120013','2025-03-04 15:31:00','Application submitted'),(77,26,'submitted','under_review','com_wang','2025-03-11 15:31:00','Documents verified, sent for review'),(78,26,'under_review','rejected','com_wang','2025-04-20 10:05:59','Not selected within the quota'),(79,27,NULL,'submitted','s20243120001','2025-09-13 09:00:00','Application submitted'),(80,27,'submitted','under_review','com_wang','2025-09-20 09:00:00','Documents verified, sent for review'),(81,27,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(82,28,NULL,'submitted','s20243120023','2025-09-16 10:00:00','Application submitted'),(83,28,'submitted','under_review','com_wang','2025-09-23 10:00:00','Documents verified, sent for review'),(84,28,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(85,29,NULL,'submitted','s20233120009','2025-09-23 11:00:00','Application submitted'),(86,29,'submitted','under_review','com_wang','2025-09-30 11:00:00','Documents verified, sent for review'),(87,29,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(88,30,NULL,'submitted','s20243120009','2025-09-24 12:00:00','Application submitted'),(89,30,'submitted','under_review','com_wang','2025-10-01 12:00:00','Documents verified, sent for review'),(90,30,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(91,31,NULL,'submitted','s20253120009','2025-09-25 13:00:00','Application submitted'),(92,31,'submitted','under_review','com_wang','2025-10-02 13:00:00','Documents verified, sent for review'),(93,31,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(94,32,NULL,'submitted','s20243120032','2025-09-29 14:00:00','Application submitted'),(95,32,'submitted','under_review','com_wang','2025-10-06 14:00:00','Documents verified, sent for review'),(96,32,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(97,33,NULL,'submitted','s20233120018','2025-09-14 08:06:00','Application submitted'),(98,33,'submitted','under_review','com_wang','2025-09-21 08:06:00','Documents verified, sent for review'),(99,33,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(100,34,NULL,'submitted','s20233120004','2025-09-23 13:28:00','Application submitted'),(101,34,'submitted','under_review','com_wang','2025-09-30 13:28:00','Documents verified, sent for review'),(102,34,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(103,35,NULL,'submitted','s20243120004','2025-09-24 14:28:00','Application submitted'),(104,35,'submitted','under_review','com_wang','2025-10-01 14:28:00','Documents verified, sent for review'),(105,35,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(106,36,NULL,'submitted','s20253120004','2025-09-25 15:28:00','Application submitted'),(107,36,'submitted','under_review','com_wang','2025-10-02 15:28:00','Documents verified, sent for review'),(108,36,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(109,37,NULL,'submitted','s20243120041','2025-09-12 08:47:00','Application submitted'),(110,37,'submitted','under_review','com_wang','2025-09-19 08:47:00','Documents verified, sent for review'),(111,37,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(112,38,NULL,'submitted','s20243120027','2025-09-23 08:09:00','Application submitted'),(113,38,'submitted','under_review','com_wang','2025-09-30 08:09:00','Documents verified, sent for review'),(114,38,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(115,39,NULL,'submitted','s20243120018','2025-09-22 09:06:00','Application submitted'),(116,39,'submitted','under_review','com_wang','2025-09-29 09:06:00','Documents verified, sent for review'),(117,39,'under_review','awarded','com_wang','2025-10-30 10:00:59','Selected after committee ranking'),(118,40,NULL,'submitted','s20243120026','2025-09-22 09:02:00','Application submitted'),(119,40,'submitted','under_review','com_wang','2025-09-29 09:02:00','Documents verified, sent for review'),(120,40,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(121,41,NULL,'submitted','s20233120013','2025-10-04 15:31:00','Application submitted'),(122,41,'submitted','under_review','com_wang','2025-10-11 15:31:00','Documents verified, sent for review'),(123,41,'under_review','rejected','com_wang','2025-10-30 10:05:59','Not selected within the quota'),(124,42,NULL,'submitted','s20243120023','2026-03-03 09:09:00','Application submitted'),(125,42,'submitted','under_review','com_wang','2026-03-09 09:09:00','Documents verified, sent for review'),(126,43,NULL,'submitted','s20233120009','2026-03-04 10:27:00','Application submitted'),(127,43,'submitted','under_review','com_wang','2026-03-10 10:27:00','Documents verified, sent for review'),(128,44,NULL,'submitted','s20243120009','2026-03-05 11:27:00','Application submitted'),(129,44,'submitted','under_review','com_wang','2026-03-11 11:27:00','Documents verified, sent for review'),(130,45,NULL,'submitted','s20253120009','2026-03-06 12:27:00','Application submitted'),(131,45,'submitted','under_review','com_wang','2026-03-12 12:27:00','Documents verified, sent for review'),(132,46,NULL,'submitted','s20243120001','2026-03-07 13:03:00','Application submitted'),(133,46,'submitted','under_review','com_wang','2026-03-13 13:03:00','Documents verified, sent for review'),(134,47,NULL,'submitted','s20243120032','2026-03-08 09:36:00','Application submitted'),(135,47,'submitted','under_review','com_wang','2026-03-14 09:36:00','Documents verified, sent for review'),(136,48,NULL,'submitted','s20233120018','2026-03-02 10:00:00','Application submitted'),(137,48,'submitted','under_review','com_wang','2026-03-07 10:00:00','Documents verified, sent for review'),(138,49,NULL,'submitted','s20233120004','2026-03-03 11:00:00','Application submitted'),(139,49,'submitted','under_review','com_wang','2026-03-08 11:00:00','Documents verified, sent for review'),(140,50,NULL,'submitted','s20243120004','2026-03-04 12:00:00','Application submitted'),(141,50,'submitted','under_review','com_wang','2026-03-09 12:00:00','Documents verified, sent for review'),(142,51,NULL,'submitted','s20253120004','2026-03-05 13:00:00','Application submitted'),(143,51,'submitted','under_review','com_wang','2026-03-10 13:00:00','Documents verified, sent for review'),(144,52,NULL,'submitted','s20243120023','2026-12-20 19:19:56','Application submitted'),(145,53,NULL,'submitted','s20233120009','2026-12-20 19:19:56','Application submitted'),(150,42,'under_review','awarded','root','2026-12-22 19:20:28','Status changed'),(151,43,'under_review','awarded','root','2026-12-22 19:20:28','Status changed'),(152,44,'under_review','awarded','root','2026-12-22 19:20:28','Status changed'),(153,42,'awarded','under_review','root','2026-12-22 19:20:28','Status changed'),(154,43,'awarded','under_review','root','2026-12-22 19:20:28','Status changed'),(155,44,'awarded','under_review','root','2026-12-22 19:20:28','Status changed');
/*!40000 ALTER TABLE `application_status_log` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_log`
--

DROP TABLE IF EXISTS `audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT,
  `table_name` varchar(64) NOT NULL,
  `record_pk` varchar(64) NOT NULL,
  `action` enum('INSERT','UPDATE','DELETE') NOT NULL,
  `old_value` json DEFAULT NULL,
  `new_value` json DEFAULT NULL,
  `changed_by` varchar(64) NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`log_id`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_log`
--

LOCK TABLES `audit_log` WRITE;
/*!40000 ALTER TABLE `audit_log` DISABLE KEYS */;
INSERT INTO `audit_log` VALUES (1,'award','21','UPDATE','{\"amount\": 3000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 21, \"cycle_id\": 7, \"approved_by\": \"com_wang\", \"application_id\": 33}','{\"amount\": 3000.00, \"status\": \"disbursed\", \"rank_no\": 1, \"award_id\": 21, \"cycle_id\": 7, \"approved_by\": \"com_wang\", \"application_id\": 33}','root','2026-12-22 19:20:04'),(2,'award','21','UPDATE','{\"amount\": 3000.00, \"status\": \"disbursed\", \"rank_no\": 1, \"award_id\": 21, \"cycle_id\": 7, \"approved_by\": \"com_wang\", \"application_id\": 33}','{\"amount\": 3000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 21, \"cycle_id\": 7, \"approved_by\": \"com_wang\", \"application_id\": 33}','root','2026-12-22 19:20:05'),(3,'award','26','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 26, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 42}','root','2026-12-22 19:20:27'),(4,'award','27','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 2, \"award_id\": 27, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 43}','root','2026-12-22 19:20:27'),(5,'award','28','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 3, \"award_id\": 28, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 44}','root','2026-12-22 19:20:27'),(6,'award','29','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 4, \"award_id\": 29, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 45}','root','2026-12-22 19:20:28'),(7,'award','30','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 5, \"award_id\": 30, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 46}','root','2026-12-22 19:20:28'),(8,'award','31','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 6, \"award_id\": 31, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 47}','root','2026-12-22 19:20:28'),(9,'award','26','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 26, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 42}',NULL,'root','2026-12-22 19:20:28'),(10,'award','27','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 2, \"award_id\": 27, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 43}',NULL,'root','2026-12-22 19:20:28'),(11,'award','28','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 3, \"award_id\": 28, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 44}',NULL,'root','2026-12-22 19:20:28'),(12,'award','29','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 4, \"award_id\": 29, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 45}',NULL,'root','2026-12-22 19:20:28'),(13,'award','30','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 5, \"award_id\": 30, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 46}',NULL,'root','2026-12-22 19:20:28'),(14,'award','31','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 6, \"award_id\": 31, \"cycle_id\": 9, \"approved_by\": \"com_wang\", \"application_id\": 47}',NULL,'root','2026-12-22 19:20:28'),(15,'award','32','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 32, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 42}','root','2026-12-22 19:20:28'),(16,'award','33','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 2, \"award_id\": 33, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 43}','root','2026-12-22 19:20:28'),(17,'award','34','INSERT',NULL,'{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 3, \"award_id\": 34, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 44}','root','2026-12-22 19:20:28'),(18,'award','32','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 1, \"award_id\": 32, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 42}',NULL,'root','2026-12-22 19:20:28'),(19,'award','33','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 2, \"award_id\": 33, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 43}',NULL,'root','2026-12-22 19:20:28'),(20,'award','34','DELETE','{\"amount\": 5000.00, \"status\": \"approved\", \"rank_no\": 3, \"award_id\": 34, \"cycle_id\": 9, \"approved_by\": \"root\", \"application_id\": 44}',NULL,'root','2026-12-22 19:20:28');
/*!40000 ALTER TABLE `audit_log` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `award`
--

DROP TABLE IF EXISTS `award`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `award` (
  `award_id` int NOT NULL AUTO_INCREMENT,
  `application_id` int NOT NULL,
  `cycle_id` int NOT NULL,
  `rank_no` smallint unsigned NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `status` enum('pending','approved','disbursed','cancelled') NOT NULL DEFAULT 'pending',
  `awarded_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `approved_by` varchar(32) DEFAULT NULL,
  PRIMARY KEY (`award_id`),
  UNIQUE KEY `uq_award_application` (`application_id`),
  KEY `fk_award_cycle` (`cycle_id`),
  CONSTRAINT `fk_award_application` FOREIGN KEY (`application_id`) REFERENCES `application` (`application_id`),
  CONSTRAINT `fk_award_cycle` FOREIGN KEY (`cycle_id`) REFERENCES `scholarship_cycle` (`cycle_id`),
  CONSTRAINT `chk_award_amount` CHECK ((`amount` > 0)),
  CONSTRAINT `chk_award_rank` CHECK ((`rank_no` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=35 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `award`
--

LOCK TABLES `award` WRITE;
/*!40000 ALTER TABLE `award` DISABLE KEYS */;
INSERT INTO `award` VALUES (1,1,1,1,5000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(2,2,1,2,5000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(3,3,1,3,5000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(4,4,1,4,5000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(5,7,2,1,3000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(6,8,2,2,3000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(7,9,2,3,3000.00,'disbursed','2024-10-30 10:00:00','com_wang'),(8,12,3,1,5000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(9,13,3,2,5000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(10,14,3,3,5000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(11,15,3,4,5000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(12,18,4,1,3000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(13,19,4,2,3000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(14,20,4,3,3000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(15,23,5,1,4000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(16,24,5,2,4000.00,'disbursed','2025-04-20 10:00:00','com_wang'),(17,27,6,1,5000.00,'disbursed','2025-10-30 10:00:00','com_wang'),(18,28,6,2,5000.00,'disbursed','2025-10-30 10:00:00','com_wang'),(19,29,6,3,5000.00,'disbursed','2025-10-30 10:00:00','com_wang'),(20,30,6,4,5000.00,'disbursed','2025-10-30 10:00:00','com_wang'),(21,33,7,1,3000.00,'approved','2025-10-30 10:00:00','com_wang'),(22,34,7,2,3000.00,'approved','2025-10-30 10:00:00','com_wang'),(23,35,7,3,3000.00,'approved','2025-10-30 10:00:00','com_wang'),(24,38,8,1,2000.00,'pending','2025-10-30 10:00:00',NULL),(25,39,8,2,2000.00,'pending','2025-10-30 10:00:00',NULL);
/*!40000 ALTER TABLE `award` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_award_before_insert` BEFORE INSERT ON `award` FOR EACH ROW BEGIN
  DECLARE v_cycle_amount DECIMAL(10,2);
  DECLARE v_quota        SMALLINT UNSIGNED;
  DECLARE v_app_cycle    INT;
  DECLARE v_active       SMALLINT UNSIGNED;

  SELECT award_amount, quota INTO v_cycle_amount, v_quota
    FROM scholarship_cycle WHERE cycle_id = NEW.cycle_id;

  IF v_cycle_amount IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle not found';
  END IF;

  SELECT cycle_id INTO v_app_cycle
    FROM application WHERE application_id = NEW.application_id;

  IF v_app_cycle IS NULL OR v_app_cycle <> NEW.cycle_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Application does not belong to this cycle';
  END IF;

  IF NEW.amount > v_cycle_amount THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Award amount exceeds the cycle award amount';
  END IF;

  IF NEW.status <> 'cancelled' THEN
    SELECT COUNT(*) INTO v_active
      FROM award
     WHERE cycle_id = NEW.cycle_id AND status <> 'cancelled';
    IF v_active >= v_quota THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quota exceeded for this scholarship cycle';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_award_after_insert` AFTER INSERT ON `award` FOR EACH ROW BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', NEW.award_id, 'INSERT', NULL,
          JSON_OBJECT('award_id', NEW.award_id, 'application_id', NEW.application_id,
                      'cycle_id', NEW.cycle_id, 'rank_no', NEW.rank_no,
                      'amount', NEW.amount, 'status', NEW.status,
                      'approved_by', NEW.approved_by),
          SUBSTRING_INDEX(USER(), '@', 1));
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_award_before_update` BEFORE UPDATE ON `award` FOR EACH ROW BEGIN
  DECLARE v_cycle_amount DECIMAL(10,2);
  DECLARE v_quota        SMALLINT UNSIGNED;
  DECLARE v_active       SMALLINT UNSIGNED;

  SELECT award_amount, quota INTO v_cycle_amount, v_quota
    FROM scholarship_cycle WHERE cycle_id = NEW.cycle_id;

  IF NEW.amount > v_cycle_amount THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Award amount exceeds the cycle award amount';
  END IF;

  
  IF NEW.status <> 'cancelled' AND OLD.status = 'cancelled' THEN
    SELECT COUNT(*) INTO v_active
      FROM award
     WHERE cycle_id = NEW.cycle_id
       AND status <> 'cancelled'
       AND award_id <> NEW.award_id;
    IF v_active >= v_quota THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quota exceeded for this scholarship cycle';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_award_after_update` AFTER UPDATE ON `award` FOR EACH ROW BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', NEW.award_id, 'UPDATE',
          JSON_OBJECT('award_id', OLD.award_id, 'application_id', OLD.application_id,
                      'cycle_id', OLD.cycle_id, 'rank_no', OLD.rank_no,
                      'amount', OLD.amount, 'status', OLD.status,
                      'approved_by', OLD.approved_by),
          JSON_OBJECT('award_id', NEW.award_id, 'application_id', NEW.application_id,
                      'cycle_id', NEW.cycle_id, 'rank_no', NEW.rank_no,
                      'amount', NEW.amount, 'status', NEW.status,
                      'approved_by', NEW.approved_by),
          SUBSTRING_INDEX(USER(), '@', 1));
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_award_after_delete` AFTER DELETE ON `award` FOR EACH ROW BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', OLD.award_id, 'DELETE',
          JSON_OBJECT('award_id', OLD.award_id, 'application_id', OLD.application_id,
                      'cycle_id', OLD.cycle_id, 'rank_no', OLD.rank_no,
                      'amount', OLD.amount, 'status', OLD.status,
                      'approved_by', OLD.approved_by),
          NULL,
          SUBSTRING_INDEX(USER(), '@', 1));
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `cycle_criterion`
--

DROP TABLE IF EXISTS `cycle_criterion`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cycle_criterion` (
  `criterion_id` int NOT NULL AUTO_INCREMENT,
  `cycle_id` int NOT NULL,
  `criterion_name` varchar(60) NOT NULL,
  `weight` tinyint unsigned NOT NULL,
  `max_score` smallint unsigned NOT NULL DEFAULT '100',
  PRIMARY KEY (`criterion_id`),
  UNIQUE KEY `uq_criterion_cycle_name` (`cycle_id`,`criterion_name`),
  CONSTRAINT `fk_criterion_cycle` FOREIGN KEY (`cycle_id`) REFERENCES `scholarship_cycle` (`cycle_id`),
  CONSTRAINT `chk_criterion_max` CHECK ((`max_score` > 0)),
  CONSTRAINT `chk_criterion_weight` CHECK ((`weight` between 1 and 100))
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cycle_criterion`
--

LOCK TABLES `cycle_criterion` WRITE;
/*!40000 ALTER TABLE `cycle_criterion` DISABLE KEYS */;
INSERT INTO `cycle_criterion` VALUES (1,1,'Academic Performance',60,100),(2,1,'Financial Need',40,100),(3,2,'Academic Performance',70,100),(4,2,'Extracurricular',30,100),(5,3,'Academic Performance',60,100),(6,3,'Financial Need',40,100),(7,4,'Academic Performance',70,100),(8,4,'Extracurricular',30,100),(9,5,'Research Potential',60,100),(10,5,'Academic Performance',40,100),(11,6,'Academic Performance',60,100),(12,6,'Financial Need',40,100),(13,7,'Academic Performance',70,100),(14,7,'Extracurricular',30,100),(15,8,'Service Impact',60,100),(16,8,'Academic Performance',40,100),(17,9,'Academic Performance',60,100),(18,9,'Financial Need',40,100),(19,10,'Academic Performance',70,100),(20,10,'Extracurricular',30,100),(21,11,'Research Potential',60,100),(22,11,'Academic Performance',40,100),(23,12,'Service Impact',60,100),(24,12,'Academic Performance',40,100);
/*!40000 ALTER TABLE `cycle_criterion` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `department`
--

DROP TABLE IF EXISTS `department`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `department` (
  `dept_id` int NOT NULL AUTO_INCREMENT,
  `dept_code` varchar(10) NOT NULL,
  `dept_name` varchar(80) NOT NULL,
  `faculty_id` int NOT NULL,
  PRIMARY KEY (`dept_id`),
  UNIQUE KEY `uq_dept_code` (`dept_code`),
  UNIQUE KEY `uq_dept_name` (`dept_name`),
  KEY `fk_dept_faculty` (`faculty_id`),
  CONSTRAINT `fk_dept_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculty` (`faculty_id`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `department`
--

LOCK TABLES `department` WRITE;
/*!40000 ALTER TABLE `department` DISABLE KEYS */;
INSERT INTO `department` VALUES (1,'CS','Computer Science',1),(2,'SE','Software Engineering',1),(3,'DS','Data Science',1),(4,'ACCT','Accounting',2),(5,'FIN','Finance',2),(6,'IB','International Business',2);
/*!40000 ALTER TABLE `department` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `disbursement`
--

DROP TABLE IF EXISTS `disbursement`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `disbursement` (
  `disbursement_id` int NOT NULL AUTO_INCREMENT,
  `award_id` int NOT NULL,
  `installment_no` tinyint unsigned NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `method` enum('bank_transfer','cheque','cash') NOT NULL,
  `reference_no` varchar(40) NOT NULL,
  `scheduled_date` date NOT NULL,
  `paid_date` date DEFAULT NULL,
  `status` enum('scheduled','paid','failed') NOT NULL DEFAULT 'scheduled',
  PRIMARY KEY (`disbursement_id`),
  UNIQUE KEY `uq_disbursement_ref` (`reference_no`),
  UNIQUE KEY `uq_disbursement_installment` (`award_id`,`installment_no`),
  CONSTRAINT `fk_disbursement_award` FOREIGN KEY (`award_id`) REFERENCES `award` (`award_id`),
  CONSTRAINT `chk_disbursement_amount` CHECK ((`amount` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=45 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `disbursement`
--

LOCK TABLES `disbursement` WRITE;
/*!40000 ALTER TABLE `disbursement` DISABLE KEYS */;
INSERT INTO `disbursement` VALUES (1,1,1,2500.00,'bank_transfer','REF-2024-0001','2024-11-09','2024-11-09','paid'),(2,1,2,2500.00,'bank_transfer','REF-2024-0002','2025-03-09','2025-03-09','paid'),(3,2,1,2500.00,'bank_transfer','REF-2024-0003','2024-11-09','2024-11-09','paid'),(4,2,2,2500.00,'bank_transfer','REF-2024-0004','2025-03-09','2025-03-09','paid'),(5,3,1,2500.00,'bank_transfer','REF-2024-0005','2024-11-09','2024-11-09','paid'),(6,3,2,2500.00,'bank_transfer','REF-2024-0006','2025-03-09','2025-03-09','paid'),(7,4,1,2500.00,'bank_transfer','REF-2024-0007','2024-11-09','2024-11-09','paid'),(8,4,2,2500.00,'bank_transfer','REF-2024-0008','2025-03-09','2025-03-09','paid'),(9,5,1,1500.00,'bank_transfer','REF-2024-0009','2024-11-09','2024-11-09','paid'),(10,5,2,1500.00,'bank_transfer','REF-2024-0010','2025-03-09','2025-03-09','paid'),(11,6,1,1500.00,'bank_transfer','REF-2024-0011','2024-11-09','2024-11-09','paid'),(12,6,2,1500.00,'bank_transfer','REF-2024-0012','2025-03-09','2025-03-09','paid'),(13,7,1,1500.00,'bank_transfer','REF-2024-0013','2024-11-09','2024-11-09','paid'),(14,7,2,1500.00,'bank_transfer','REF-2024-0014','2025-03-09','2025-03-09','paid'),(15,8,1,2500.00,'bank_transfer','REF-2025-0015','2025-04-30','2025-04-30','paid'),(16,8,2,2500.00,'bank_transfer','REF-2025-0016','2025-08-28','2025-08-28','paid'),(17,9,1,2500.00,'bank_transfer','REF-2025-0017','2025-04-30','2025-04-30','paid'),(18,9,2,2500.00,'bank_transfer','REF-2025-0018','2025-08-28','2025-08-28','paid'),(19,10,1,2500.00,'bank_transfer','REF-2025-0019','2025-04-30','2025-04-30','paid'),(20,10,2,2500.00,'bank_transfer','REF-2025-0020','2025-08-28','2025-08-28','paid'),(21,11,1,2500.00,'bank_transfer','REF-2025-0021','2025-04-30','2025-04-30','paid'),(22,11,2,2500.00,'bank_transfer','REF-2025-0022','2025-08-28','2025-08-28','paid'),(23,12,1,1500.00,'bank_transfer','REF-2025-0023','2025-04-30','2025-04-30','paid'),(24,12,2,1500.00,'bank_transfer','REF-2025-0024','2025-08-28','2025-08-28','paid'),(25,13,1,1500.00,'bank_transfer','REF-2025-0025','2025-04-30','2025-04-30','paid'),(26,13,2,1500.00,'bank_transfer','REF-2025-0026','2025-08-28','2025-08-28','paid'),(27,14,1,1500.00,'bank_transfer','REF-2025-0027','2025-04-30','2025-04-30','paid'),(28,14,2,1500.00,'bank_transfer','REF-2025-0028','2025-08-28','2025-08-28','paid'),(29,15,1,2000.00,'bank_transfer','REF-2025-0029','2025-04-30','2025-04-30','paid'),(30,15,2,2000.00,'bank_transfer','REF-2025-0030','2025-08-28','2025-08-28','paid'),(31,16,1,2000.00,'bank_transfer','REF-2025-0031','2025-04-30','2025-04-30','paid'),(32,16,2,2000.00,'bank_transfer','REF-2025-0032','2025-08-28','2025-08-28','paid'),(33,17,1,2500.00,'bank_transfer','REF-2025-0033','2025-11-09','2025-11-09','paid'),(34,17,2,2500.00,'bank_transfer','REF-2025-0034','2026-03-09','2026-03-09','paid'),(35,18,1,2500.00,'bank_transfer','REF-2025-0035','2025-11-09','2025-11-09','paid'),(36,18,2,2500.00,'bank_transfer','REF-2025-0036','2026-03-09','2026-03-09','paid'),(37,19,1,2500.00,'bank_transfer','REF-2025-0037','2025-11-09','2025-11-09','paid'),(38,19,2,2500.00,'bank_transfer','REF-2025-0038','2026-03-09','2026-03-09','paid'),(39,20,1,2500.00,'bank_transfer','REF-2025-0039','2025-11-09','2025-11-09','paid'),(40,20,2,2500.00,'bank_transfer','REF-2025-0040','2026-03-09','2026-03-09','paid'),(41,21,1,1500.00,'bank_transfer','REF-2025-0041','2025-11-09','2025-11-09','paid'),(42,22,1,1500.00,'bank_transfer','REF-2025-0042','2025-11-09','2025-11-09','paid'),(43,23,1,1500.00,'bank_transfer','REF-2025-0043','2025-11-09','2025-11-09','paid');
/*!40000 ALTER TABLE `disbursement` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_disbursement_before_insert` BEFORE INSERT ON `disbursement` FOR EACH ROW BEGIN
  DECLARE v_award_amount DECIMAL(10,2);
  DECLARE v_award_status VARCHAR(20);
  DECLARE v_committed    DECIMAL(10,2);

  SELECT amount, status INTO v_award_amount, v_award_status
    FROM award WHERE award_id = NEW.award_id;

  IF v_award_amount IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Award not found';
  END IF;

  IF v_award_status NOT IN ('approved', 'disbursed') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Disbursement requires an approved award';
  END IF;

  IF NEW.status <> 'failed' THEN
    SELECT COALESCE(SUM(amount), 0) INTO v_committed
      FROM disbursement
     WHERE award_id = NEW.award_id
       AND status IN ('paid', 'scheduled');
    IF v_committed + NEW.amount > v_award_amount THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Total disbursements exceed the award amount';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `faculty`
--

DROP TABLE IF EXISTS `faculty`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `faculty` (
  `faculty_id` int NOT NULL AUTO_INCREMENT,
  `faculty_name` varchar(80) NOT NULL,
  PRIMARY KEY (`faculty_id`),
  UNIQUE KEY `uq_faculty_name` (`faculty_name`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `faculty`
--

LOCK TABLES `faculty` WRITE;
/*!40000 ALTER TABLE `faculty` DISABLE KEYS */;
INSERT INTO `faculty` VALUES (2,'Faculty of Business and Economics'),(1,'Faculty of Computing and Information');
/*!40000 ALTER TABLE `faculty` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `review`
--

DROP TABLE IF EXISTS `review`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review` (
  `review_id` int NOT NULL AUTO_INCREMENT,
  `assignment_id` int NOT NULL,
  `recommendation` enum('award','waitlist','reject') NOT NULL,
  `overall_comment` varchar(500) DEFAULT NULL,
  `submitted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`review_id`),
  UNIQUE KEY `uq_review_assignment` (`assignment_id`),
  CONSTRAINT `fk_review_assignment` FOREIGN KEY (`assignment_id`) REFERENCES `review_assignment` (`assignment_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=101 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review`
--

LOCK TABLES `review` WRITE;
/*!40000 ALTER TABLE `review` DISABLE KEYS */;
INSERT INTO `review` VALUES (1,1,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(2,2,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(3,3,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(4,4,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(5,5,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(6,6,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(7,7,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(8,8,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(9,9,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(10,10,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(11,11,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(12,12,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(13,13,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(14,14,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(15,15,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(16,16,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(17,17,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(18,18,'award','Strong application, meets all criteria.','2024-10-22 23:59:59'),(19,19,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(20,20,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(21,21,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(22,22,'reject','Does not rank within the available quota this round.','2024-10-22 23:59:59'),(23,23,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(24,24,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(25,25,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(26,26,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(27,27,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(28,28,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(29,29,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(30,30,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(31,31,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(32,32,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(33,33,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(34,34,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(35,35,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(36,36,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(37,37,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(38,38,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(39,39,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(40,40,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(41,41,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(42,42,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(43,43,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(44,44,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(45,45,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(46,46,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(47,47,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(48,48,'award','Strong application, meets all criteria.','2025-04-12 23:59:59'),(49,49,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(50,50,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(51,51,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(52,52,'reject','Does not rank within the available quota this round.','2025-04-12 23:59:59'),(53,53,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(54,54,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(55,55,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(56,56,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(57,57,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(58,58,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(59,59,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(60,60,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(61,61,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(62,62,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(63,63,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(64,64,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(65,65,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(66,66,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(67,67,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(68,68,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(69,69,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(70,70,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(71,71,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(72,72,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(73,73,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(74,74,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(75,75,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(76,76,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(77,77,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(78,78,'award','Strong application, meets all criteria.','2025-10-22 23:59:59'),(79,79,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(80,80,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(81,81,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(82,82,'reject','Does not rank within the available quota this round.','2025-10-22 23:59:59'),(83,83,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(84,84,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(85,85,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(86,86,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(87,87,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(88,88,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(89,89,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(90,90,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(91,91,'waitlist','Strong application, meets all criteria.','2026-04-12 23:59:59'),(92,92,'waitlist','Strong application, meets all criteria.','2026-04-12 23:59:59'),(93,93,'waitlist','Strong application, meets all criteria.','2026-04-12 23:59:59'),(94,94,'waitlist','Strong application, meets all criteria.','2026-04-12 23:59:59'),(95,95,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(96,96,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(97,97,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(98,98,'award','Strong application, meets all criteria.','2026-04-12 23:59:59'),(99,99,'award','Does not rank within the available quota this round.','2026-04-12 23:59:59');
/*!40000 ALTER TABLE `review` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_review_before_insert` BEFORE INSERT ON `review` FOR EACH ROW BEGIN
  DECLARE v_owner  INT;
  DECLARE v_caller INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  IF v_caller IS NOT NULL THEN
    SELECT reviewer_id INTO v_owner
      FROM review_assignment
     WHERE assignment_id = NEW.assignment_id;

    IF v_owner IS NULL OR v_owner <> v_caller THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reviewers may only review their own assignments';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_review_after_insert` AFTER INSERT ON `review` FOR EACH ROW BEGIN
  UPDATE review_assignment
     SET status = 'completed'
   WHERE assignment_id = NEW.assignment_id;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `review_assignment`
--

DROP TABLE IF EXISTS `review_assignment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review_assignment` (
  `assignment_id` int NOT NULL AUTO_INCREMENT,
  `reviewer_id` int NOT NULL,
  `application_id` int NOT NULL,
  `assigned_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `due_date` date NOT NULL,
  `status` enum('assigned','in_progress','completed','declined') NOT NULL DEFAULT 'assigned',
  `conflict_flag` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`assignment_id`),
  UNIQUE KEY `uq_assignment_reviewer_application` (`reviewer_id`,`application_id`),
  KEY `fk_assignment_application` (`application_id`),
  KEY `idx_assignment_reviewer_status` (`reviewer_id`,`status`),
  CONSTRAINT `fk_assignment_application` FOREIGN KEY (`application_id`) REFERENCES `application` (`application_id`),
  CONSTRAINT `fk_assignment_reviewer` FOREIGN KEY (`reviewer_id`) REFERENCES `reviewer` (`reviewer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=104 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review_assignment`
--

LOCK TABLES `review_assignment` WRITE;
/*!40000 ALTER TABLE `review_assignment` DISABLE KEYS */;
INSERT INTO `review_assignment` VALUES (1,1,1,'2024-10-12 23:59:59','2024-10-24','completed',0),(2,2,1,'2024-10-12 23:59:59','2024-10-24','completed',0),(3,3,2,'2024-10-12 23:59:59','2024-10-24','completed',0),(4,4,2,'2024-10-12 23:59:59','2024-10-24','completed',0),(5,7,3,'2024-10-12 23:59:59','2024-10-24','completed',0),(6,8,3,'2024-10-12 23:59:59','2024-10-24','completed',0),(7,5,4,'2024-10-12 23:59:59','2024-10-24','completed',0),(8,6,4,'2024-10-12 23:59:59','2024-10-24','completed',0),(9,9,5,'2024-10-12 23:59:59','2024-10-24','completed',0),(10,10,5,'2024-10-12 23:59:59','2024-10-24','completed',0),(11,11,6,'2024-10-12 23:59:59','2024-10-24','completed',0),(12,12,6,'2024-10-12 23:59:59','2024-10-24','completed',0),(13,1,7,'2024-10-12 23:59:59','2024-10-24','completed',0),(14,2,7,'2024-10-12 23:59:59','2024-10-24','completed',0),(15,3,8,'2024-10-12 23:59:59','2024-10-24','completed',0),(16,4,8,'2024-10-12 23:59:59','2024-10-24','completed',0),(17,5,9,'2024-10-12 23:59:59','2024-10-24','completed',0),(18,6,9,'2024-10-12 23:59:59','2024-10-24','completed',0),(19,7,10,'2024-10-12 23:59:59','2024-10-24','completed',0),(20,8,10,'2024-10-12 23:59:59','2024-10-24','completed',0),(21,9,11,'2024-10-12 23:59:59','2024-10-24','completed',0),(22,10,11,'2024-10-12 23:59:59','2024-10-24','completed',0),(23,11,12,'2025-04-02 23:59:59','2025-04-14','completed',0),(24,12,12,'2025-04-02 23:59:59','2025-04-14','completed',0),(25,1,13,'2025-04-02 23:59:59','2025-04-14','completed',0),(26,2,13,'2025-04-02 23:59:59','2025-04-14','completed',0),(27,3,14,'2025-04-02 23:59:59','2025-04-14','completed',0),(28,4,14,'2025-04-02 23:59:59','2025-04-14','completed',0),(29,5,15,'2025-04-02 23:59:59','2025-04-14','completed',0),(30,6,15,'2025-04-02 23:59:59','2025-04-14','completed',0),(31,7,16,'2025-04-02 23:59:59','2025-04-14','completed',0),(32,8,16,'2025-04-02 23:59:59','2025-04-14','completed',0),(33,9,17,'2025-04-02 23:59:59','2025-04-14','completed',0),(34,10,17,'2025-04-02 23:59:59','2025-04-14','completed',0),(35,1,18,'2025-04-02 23:59:59','2025-04-14','completed',0),(36,2,18,'2025-04-02 23:59:59','2025-04-14','completed',0),(37,11,19,'2025-04-02 23:59:59','2025-04-14','completed',0),(38,12,19,'2025-04-02 23:59:59','2025-04-14','completed',0),(39,3,20,'2025-04-02 23:59:59','2025-04-14','completed',0),(40,4,20,'2025-04-02 23:59:59','2025-04-14','completed',0),(41,7,21,'2025-04-02 23:59:59','2025-04-14','completed',0),(42,8,21,'2025-04-02 23:59:59','2025-04-14','completed',0),(43,5,22,'2025-04-02 23:59:59','2025-04-14','completed',0),(44,6,22,'2025-04-02 23:59:59','2025-04-14','completed',0),(45,11,23,'2025-04-02 23:59:59','2025-04-14','completed',0),(46,12,23,'2025-04-02 23:59:59','2025-04-14','completed',0),(47,9,24,'2025-04-02 23:59:59','2025-04-14','completed',0),(48,10,24,'2025-04-02 23:59:59','2025-04-14','completed',0),(49,1,25,'2025-04-02 23:59:59','2025-04-14','completed',0),(50,2,25,'2025-04-02 23:59:59','2025-04-14','completed',0),(51,3,26,'2025-04-02 23:59:59','2025-04-14','completed',0),(52,4,26,'2025-04-02 23:59:59','2025-04-14','completed',0),(53,5,27,'2025-10-12 23:59:59','2025-10-24','completed',0),(54,6,27,'2025-10-12 23:59:59','2025-10-24','completed',0),(55,7,28,'2025-10-12 23:59:59','2025-10-24','completed',0),(56,8,28,'2025-10-12 23:59:59','2025-10-24','completed',0),(57,9,29,'2025-10-12 23:59:59','2025-10-24','completed',0),(58,10,29,'2025-10-12 23:59:59','2025-10-24','completed',0),(59,11,30,'2025-10-12 23:59:59','2025-10-24','completed',0),(60,12,30,'2025-10-12 23:59:59','2025-10-24','completed',0),(61,1,31,'2025-10-12 23:59:59','2025-10-24','completed',0),(62,2,31,'2025-10-12 23:59:59','2025-10-24','completed',0),(63,3,32,'2025-10-12 23:59:59','2025-10-24','completed',0),(64,4,32,'2025-10-12 23:59:59','2025-10-24','completed',0),(65,5,33,'2025-10-12 23:59:59','2025-10-24','completed',0),(66,6,33,'2025-10-12 23:59:59','2025-10-24','completed',0),(67,9,34,'2025-10-12 23:59:59','2025-10-24','completed',0),(68,10,34,'2025-10-12 23:59:59','2025-10-24','completed',0),(69,7,35,'2025-10-12 23:59:59','2025-10-24','completed',0),(70,8,35,'2025-10-12 23:59:59','2025-10-24','completed',0),(71,11,36,'2025-10-12 23:59:59','2025-10-24','completed',0),(72,12,36,'2025-10-12 23:59:59','2025-10-24','completed',0),(73,3,37,'2025-10-12 23:59:59','2025-10-24','completed',0),(74,4,37,'2025-10-12 23:59:59','2025-10-24','completed',0),(75,1,38,'2025-10-12 23:59:59','2025-10-24','completed',0),(76,2,38,'2025-10-12 23:59:59','2025-10-24','completed',0),(77,5,39,'2025-10-12 23:59:59','2025-10-24','completed',0),(78,6,39,'2025-10-12 23:59:59','2025-10-24','completed',0),(79,7,40,'2025-10-12 23:59:59','2025-10-24','completed',0),(80,8,40,'2025-10-12 23:59:59','2025-10-24','completed',0),(81,9,41,'2025-10-12 23:59:59','2025-10-24','completed',0),(82,10,41,'2025-10-12 23:59:59','2025-10-24','completed',0),(83,11,42,'2026-04-02 23:59:59','2026-04-14','completed',0),(84,12,42,'2026-04-02 23:59:59','2026-04-14','completed',0),(85,1,43,'2026-04-02 23:59:59','2026-04-14','completed',0),(86,5,43,'2026-04-02 23:59:59','2026-04-14','completed',1),(87,2,44,'2026-04-02 23:59:59','2026-04-14','completed',0),(88,3,44,'2026-04-02 23:59:59','2026-04-14','completed',0),(89,6,45,'2026-04-02 23:59:59','2026-04-14','completed',0),(90,7,45,'2026-04-02 23:59:59','2026-04-14','completed',0),(91,8,46,'2026-04-02 23:59:59','2026-04-14','completed',0),(92,9,46,'2026-04-02 23:59:59','2026-04-14','completed',0),(93,4,47,'2026-04-02 23:59:59','2026-04-14','completed',0),(94,10,47,'2026-04-02 23:59:59','2026-04-14','completed',0),(95,1,48,'2026-04-02 23:59:59','2026-04-14','completed',0),(96,2,48,'2026-04-02 23:59:59','2026-04-14','completed',0),(97,11,49,'2026-04-02 23:59:59','2026-04-14','completed',0),(98,12,49,'2026-04-02 23:59:59','2026-04-14','completed',0),(99,3,50,'2026-04-02 23:59:59','2026-04-14','completed',0),(100,4,50,'2026-04-02 23:59:59','2026-04-14','in_progress',0),(101,7,51,'2026-04-02 23:59:59','2026-04-14','assigned',0),(102,8,51,'2026-04-02 23:59:59','2026-04-14','assigned',0);
/*!40000 ALTER TABLE `review_assignment` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_assignment_before_insert` BEFORE INSERT ON `review_assignment` FOR EACH ROW BEGIN
  DECLARE v_reviewer_dept INT;
  DECLARE v_student_dept  INT;

  SELECT dept_id INTO v_reviewer_dept
    FROM reviewer WHERE reviewer_id = NEW.reviewer_id;

  SELECT s.dept_id INTO v_student_dept
    FROM application a
    JOIN student s ON s.student_id = a.student_id
   WHERE a.application_id = NEW.application_id;

  SET NEW.conflict_flag = (v_reviewer_dept = v_student_dept);
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_assignment_before_update` BEFORE UPDATE ON `review_assignment` FOR EACH ROW BEGIN
  DECLARE v_reviewer_dept INT;
  DECLARE v_student_dept  INT;

  SELECT dept_id INTO v_reviewer_dept
    FROM reviewer WHERE reviewer_id = NEW.reviewer_id;

  SELECT s.dept_id INTO v_student_dept
    FROM application a
    JOIN student s ON s.student_id = a.student_id
   WHERE a.application_id = NEW.application_id;

  SET NEW.conflict_flag = (v_reviewer_dept = v_student_dept);
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `review_score`
--

DROP TABLE IF EXISTS `review_score`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `review_score` (
  `review_id` int NOT NULL,
  `criterion_id` int NOT NULL,
  `score` decimal(5,2) NOT NULL,
  PRIMARY KEY (`review_id`,`criterion_id`),
  KEY `fk_score_criterion` (`criterion_id`),
  CONSTRAINT `fk_score_criterion` FOREIGN KEY (`criterion_id`) REFERENCES `cycle_criterion` (`criterion_id`),
  CONSTRAINT `fk_score_review` FOREIGN KEY (`review_id`) REFERENCES `review` (`review_id`) ON DELETE CASCADE,
  CONSTRAINT `chk_score_nonnegative` CHECK ((`score` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `review_score`
--

LOCK TABLES `review_score` WRITE;
/*!40000 ALTER TABLE `review_score` DISABLE KEYS */;
INSERT INTO `review_score` VALUES (1,1,97.00),(1,2,94.00),(2,1,93.00),(2,2,96.00),(3,1,95.00),(3,2,92.00),(4,1,91.00),(4,2,94.00),(5,1,93.00),(5,2,90.00),(6,1,89.00),(6,2,92.00),(7,1,91.00),(7,2,88.00),(8,1,87.00),(8,2,90.00),(9,1,76.00),(9,2,73.00),(10,1,72.00),(10,2,75.00),(11,1,74.00),(11,2,71.00),(12,1,70.00),(12,2,73.00),(13,3,97.00),(13,4,94.00),(14,3,93.00),(14,4,96.00),(15,3,95.00),(15,4,92.00),(16,3,91.00),(16,4,94.00),(17,3,93.00),(17,4,90.00),(18,3,89.00),(18,4,92.00),(19,3,75.00),(19,4,72.00),(20,3,71.00),(20,4,74.00),(21,3,73.00),(21,4,70.00),(22,3,69.00),(22,4,72.00),(23,5,97.00),(23,6,94.00),(24,5,93.00),(24,6,96.00),(25,5,95.00),(25,6,92.00),(26,5,91.00),(26,6,94.00),(27,5,93.00),(27,6,90.00),(28,5,89.00),(28,6,92.00),(29,5,91.00),(29,6,88.00),(30,5,87.00),(30,6,90.00),(31,5,77.00),(31,6,74.00),(32,5,73.00),(32,6,76.00),(33,5,75.00),(33,6,72.00),(34,5,71.00),(34,6,74.00),(35,7,97.00),(35,8,94.00),(36,7,93.00),(36,8,96.00),(37,7,95.00),(37,8,92.00),(38,7,91.00),(38,8,94.00),(39,7,93.00),(39,8,90.00),(40,7,89.00),(40,8,92.00),(41,7,76.00),(41,8,73.00),(42,7,72.00),(42,8,75.00),(43,7,74.00),(43,8,71.00),(44,7,70.00),(44,8,73.00),(45,9,97.00),(45,10,94.00),(46,9,93.00),(46,10,96.00),(47,9,95.00),(47,10,92.00),(48,9,91.00),(48,10,94.00),(49,9,75.00),(49,10,72.00),(50,9,71.00),(50,10,74.00),(51,9,73.00),(51,10,70.00),(52,9,69.00),(52,10,72.00),(53,11,97.00),(53,12,94.00),(54,11,93.00),(54,12,96.00),(55,11,95.00),(55,12,92.00),(56,11,91.00),(56,12,94.00),(57,11,93.00),(57,12,90.00),(58,11,89.00),(58,12,92.00),(59,11,91.00),(59,12,88.00),(60,11,87.00),(60,12,90.00),(61,11,77.00),(61,12,74.00),(62,11,73.00),(62,12,76.00),(63,11,75.00),(63,12,72.00),(64,11,71.00),(64,12,74.00),(65,13,97.00),(65,14,94.00),(66,13,93.00),(66,14,96.00),(67,13,95.00),(67,14,92.00),(68,13,91.00),(68,14,94.00),(69,13,93.00),(69,14,90.00),(70,13,89.00),(70,14,92.00),(71,13,76.00),(71,14,73.00),(72,13,72.00),(72,14,75.00),(73,13,74.00),(73,14,71.00),(74,13,70.00),(74,14,73.00),(75,15,97.00),(75,16,94.00),(76,15,93.00),(76,16,96.00),(77,15,95.00),(77,16,92.00),(78,15,91.00),(78,16,94.00),(79,15,75.00),(79,16,72.00),(80,15,71.00),(80,16,74.00),(81,15,73.00),(81,16,70.00),(82,15,69.00),(82,16,72.00),(83,17,97.00),(83,18,94.00),(84,17,93.00),(84,18,96.00),(85,17,94.00),(85,18,91.00),(86,17,90.00),(86,18,93.00),(87,17,91.00),(87,18,88.00),(88,17,87.00),(88,18,90.00),(89,17,88.00),(89,18,85.00),(90,17,84.00),(90,18,87.00),(91,17,85.00),(91,18,82.00),(92,17,81.00),(92,18,84.00),(93,17,82.00),(93,18,79.00),(94,17,78.00),(94,18,81.00),(95,19,93.00),(95,20,90.00),(96,19,89.00),(96,20,92.00),(97,19,90.00),(97,20,87.00),(98,19,86.00),(98,20,89.00),(99,19,87.00),(99,20,84.00);
/*!40000 ALTER TABLE `review_score` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_review_score_before_insert` BEFORE INSERT ON `review_score` FOR EACH ROW BEGIN
  DECLARE v_max_score    DECIMAL(5,2);
  DECLARE v_crit_cycle   INT;
  DECLARE v_app_cycle    INT;
  DECLARE v_owner        INT;
  DECLARE v_caller       INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  SELECT cc.max_score, cc.cycle_id INTO v_max_score, v_crit_cycle
    FROM cycle_criterion cc WHERE cc.criterion_id = NEW.criterion_id;

  SELECT ra.reviewer_id, a.cycle_id INTO v_owner, v_app_cycle
    FROM review r
    JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
    JOIN application a ON a.application_id = ra.application_id
   WHERE r.review_id = NEW.review_id;

  IF v_caller IS NOT NULL AND (v_owner IS NULL OR v_owner <> v_caller) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Reviewers may only score their own reviews';
  END IF;

  IF v_crit_cycle IS NULL OR v_app_cycle IS NULL OR v_crit_cycle <> v_app_cycle THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Criterion does not belong to the application cycle';
  END IF;

  IF NEW.score < 0 OR NEW.score > v_max_score THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Score is outside the allowed range for this criterion';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_review_score_before_update` BEFORE UPDATE ON `review_score` FOR EACH ROW BEGIN
  DECLARE v_max_score    DECIMAL(5,2);
  DECLARE v_crit_cycle   INT;
  DECLARE v_app_cycle    INT;
  DECLARE v_owner        INT;
  DECLARE v_caller       INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  SELECT cc.max_score, cc.cycle_id INTO v_max_score, v_crit_cycle
    FROM cycle_criterion cc WHERE cc.criterion_id = NEW.criterion_id;

  SELECT ra.reviewer_id, a.cycle_id INTO v_owner, v_app_cycle
    FROM review r
    JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
    JOIN application a ON a.application_id = ra.application_id
   WHERE r.review_id = NEW.review_id;

  IF v_caller IS NOT NULL AND (v_owner IS NULL OR v_owner <> v_caller) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Reviewers may only score their own reviews';
  END IF;

  IF v_crit_cycle IS NULL OR v_app_cycle IS NULL OR v_crit_cycle <> v_app_cycle THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Criterion does not belong to the application cycle';
  END IF;

  IF NEW.score < 0 OR NEW.score > v_max_score THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Score is outside the allowed range for this criterion';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `reviewer`
--

DROP TABLE IF EXISTS `reviewer`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `reviewer` (
  `reviewer_id` int NOT NULL AUTO_INCREMENT,
  `staff_no` varchar(12) NOT NULL,
  `full_name` varchar(80) NOT NULL,
  `email` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `dept_id` int NOT NULL,
  `title` varchar(40) DEFAULT NULL,
  `max_load` smallint unsigned NOT NULL DEFAULT '10',
  PRIMARY KEY (`reviewer_id`),
  UNIQUE KEY `uq_reviewer_staff` (`staff_no`),
  UNIQUE KEY `uq_reviewer_email` (`email`),
  KEY `fk_reviewer_dept` (`dept_id`),
  CONSTRAINT `fk_reviewer_dept` FOREIGN KEY (`dept_id`) REFERENCES `department` (`dept_id`),
  CONSTRAINT `chk_reviewer_load` CHECK ((`max_load` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reviewer`
--

LOCK TABLES `reviewer` WRITE;
/*!40000 ALTER TABLE `reviewer` DISABLE KEYS */;
INSERT INTO `reviewer` VALUES (1,'R001','Dr. Li Ming','li.ming@ynu.edu.cn','13900010001',1,'Associate Professor',10),(2,'R002','Dr. Wang Hong','wang.hong@ynu.edu.cn','13900010002',1,'Professor',10),(3,'R003','Dr. Chen Hao','chen.hao@ynu.edu.cn','13900010003',2,'Associate Professor',10),(4,'R004','Dr. Zhang Yan','zhang.yan@ynu.edu.cn','13900010004',2,'Professor',10),(5,'R005','Dr. Liu Wei','liu.wei@ynu.edu.cn','13900010005',3,'Associate Professor',10),(6,'R006','Dr. Sun Mei','sun.mei@ynu.edu.cn','13900010006',3,'Lecturer',10),(7,'R007','Dr. Zhao Qiang','zhao.qiang@ynu.edu.cn','13900010007',4,'Professor',10),(8,'R008','Dr. Wu Lina','wu.lina@ynu.edu.cn','13900010008',4,'Associate Professor',10),(9,'R009','Dr. Zhou Jun','zhou.jun@ynu.edu.cn','13900010009',5,'Associate Professor',10),(10,'R010','Dr. Zheng Xue','zheng.xue@ynu.edu.cn','13900010010',5,'Lecturer',10),(11,'R011','Dr. Xu Tao','xu.tao@ynu.edu.cn','13900010011',6,'Associate Professor',10),(12,'R012','Dr. Hu Min','hu.min@ynu.edu.cn','13900010012',6,'Professor',10);
/*!40000 ALTER TABLE `reviewer` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship`
--

DROP TABLE IF EXISTS `scholarship`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship` (
  `scholarship_id` int NOT NULL AUTO_INCREMENT,
  `scholarship_code` varchar(12) NOT NULL,
  `scholarship_name` varchar(100) NOT NULL,
  `category_id` int NOT NULL,
  `sponsor` varchar(80) DEFAULT NULL,
  `description` text,
  PRIMARY KEY (`scholarship_id`),
  UNIQUE KEY `uq_scholarship_code` (`scholarship_code`),
  UNIQUE KEY `uq_scholarship_name` (`scholarship_name`),
  KEY `fk_scholarship_category` (`category_id`),
  CONSTRAINT `fk_scholarship_category` FOREIGN KEY (`category_id`) REFERENCES `scholarship_category` (`category_id`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `scholarship`
--

LOCK TABLES `scholarship` WRITE;
/*!40000 ALTER TABLE `scholarship` DISABLE KEYS */;
INSERT INTO `scholarship` VALUES (1,'NES','National Encouragement Scholarship',2,'Ministry of Education','Awarded to high-achieving students with demonstrated financial need.'),(2,'AES','Academic Excellence Scholarship',1,'Yunnan University','Awarded to students with outstanding academic performance.'),(3,'RIG','Research Innovation Grant',3,'Research Office','Supports undergraduate research projects and innovation work.'),(4,'VSA','Volunteer Service Award',4,'Student Affairs Office','Recognises outstanding community and volunteer service.'),(5,'STA','Special Talent Scholarship',5,'Alumni Association','For students with exceptional talent in arts, sports or innovation.'),(6,'EHG','Emergency Hardship Grant',2,'Student Aid Centre','One-off support for students facing sudden hardship.');
/*!40000 ALTER TABLE `scholarship` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_category`
--

DROP TABLE IF EXISTS `scholarship_category`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_category` (
  `category_id` int NOT NULL AUTO_INCREMENT,
  `category_name` varchar(40) NOT NULL,
  `default_amount` decimal(10,2) NOT NULL,
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `uq_category_name` (`category_name`),
  CONSTRAINT `chk_category_amount` CHECK ((`default_amount` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `scholarship_category`
--

LOCK TABLES `scholarship_category` WRITE;
/*!40000 ALTER TABLE `scholarship_category` DISABLE KEYS */;
INSERT INTO `scholarship_category` VALUES (1,'Merit-based',3000.00),(2,'Need-based',5000.00),(3,'Research',4000.00),(4,'Service',2000.00),(5,'Special Talent',2500.00);
/*!40000 ALTER TABLE `scholarship_category` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_cycle`
--

DROP TABLE IF EXISTS `scholarship_cycle`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_cycle` (
  `cycle_id` int NOT NULL AUTO_INCREMENT,
  `scholarship_id` int NOT NULL,
  `term_id` int NOT NULL,
  `quota` smallint unsigned NOT NULL,
  `award_amount` decimal(10,2) NOT NULL,
  `min_gpa` decimal(3,2) NOT NULL DEFAULT '0.00',
  `min_credits` smallint unsigned NOT NULL DEFAULT '0',
  `max_family_income` decimal(10,2) DEFAULT NULL,
  `open_date` datetime NOT NULL,
  `deadline` datetime NOT NULL,
  `status` enum('draft','open','closed','reviewing','completed','cancelled') NOT NULL DEFAULT 'draft',
  PRIMARY KEY (`cycle_id`),
  UNIQUE KEY `uq_cycle_scholarship_term` (`scholarship_id`,`term_id`),
  KEY `fk_cycle_term` (`term_id`),
  CONSTRAINT `fk_cycle_scholarship` FOREIGN KEY (`scholarship_id`) REFERENCES `scholarship` (`scholarship_id`),
  CONSTRAINT `fk_cycle_term` FOREIGN KEY (`term_id`) REFERENCES `academic_term` (`term_id`),
  CONSTRAINT `chk_cycle_amount` CHECK ((`award_amount` > 0)),
  CONSTRAINT `chk_cycle_dates` CHECK ((`open_date` < `deadline`)),
  CONSTRAINT `chk_cycle_gpa` CHECK ((`min_gpa` between 0.00 and 4.00))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `scholarship_cycle`
--

LOCK TABLES `scholarship_cycle` WRITE;
/*!40000 ALTER TABLE `scholarship_cycle` DISABLE KEYS */;
INSERT INTO `scholarship_cycle` VALUES (1,1,1,4,5000.00,3.00,40,20000.00,'2024-09-10 00:00:00','2024-10-10 23:59:59','completed'),(2,2,1,3,3000.00,3.50,40,NULL,'2024-09-10 00:00:00','2024-10-10 23:59:59','completed'),(3,1,2,4,5000.00,3.00,50,20000.00,'2025-03-01 00:00:00','2025-03-31 23:59:59','completed'),(4,2,2,3,3000.00,3.50,50,NULL,'2025-03-01 00:00:00','2025-03-31 23:59:59','completed'),(5,3,2,2,4000.00,3.20,50,NULL,'2025-03-01 00:00:00','2025-03-31 23:59:59','completed'),(6,1,3,4,5000.00,3.00,60,20000.00,'2025-09-10 00:00:00','2025-10-10 23:59:59','completed'),(7,2,3,3,3000.00,3.50,60,NULL,'2025-09-10 00:00:00','2025-10-10 23:59:59','completed'),(8,4,3,2,2000.00,2.80,60,NULL,'2025-09-10 00:00:00','2025-10-10 23:59:59','completed'),(9,1,4,3,5000.00,3.00,60,25000.00,'2026-03-01 00:00:00','2026-03-31 23:59:59','reviewing'),(10,2,4,2,3000.00,3.40,60,NULL,'2026-03-01 00:00:00','2026-03-31 23:59:59','closed'),(11,3,5,2,4000.00,3.20,60,NULL,'2026-12-12 19:19:56','2027-01-11 19:19:56','open'),(12,4,5,3,2000.00,2.80,60,NULL,'2026-12-27 19:19:56','2027-01-21 19:19:56','draft');
/*!40000 ALTER TABLE `scholarship_cycle` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `student`
--

DROP TABLE IF EXISTS `student`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `student` (
  `student_id` varchar(11) NOT NULL,
  `full_name` varchar(80) NOT NULL,
  `gender` enum('M','F') NOT NULL,
  `dob` date DEFAULT NULL,
  `email` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `dept_id` int NOT NULL,
  `enrollment_year` smallint NOT NULL,
  `status` enum('active','suspended','graduated') NOT NULL DEFAULT 'active',
  PRIMARY KEY (`student_id`),
  UNIQUE KEY `uq_student_email` (`email`),
  KEY `fk_student_dept` (`dept_id`),
  KEY `idx_student_full_name` (`full_name`),
  CONSTRAINT `fk_student_dept` FOREIGN KEY (`dept_id`) REFERENCES `department` (`dept_id`),
  CONSTRAINT `chk_student_year` CHECK ((`enrollment_year` between 2000 and 2035))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `student`
--

LOCK TABLES `student` WRITE;
/*!40000 ALTER TABLE `student` DISABLE KEYS */;
INSERT INTO `student` VALUES ('20233120001','ARJUN SHARMA','M','2004-01-01','20233120001@ynu.edu.cn','13810000017',1,2023,'active'),('20233120002','WANG HAO','F','2004-02-07','20233120002@ynu.edu.cn','13810000171',2,2023,'active'),('20233120003','ZHANG TING','M','2004-03-15','20233120003@ynu.edu.cn','13810000325',3,2023,'active'),('20233120004','LIU FANG','F','2004-04-21','20233120004@ynu.edu.cn','13810000479',4,2023,'active'),('20233120005','CHEN XIN','M','2004-05-28','20233120005@ynu.edu.cn','13810000633',5,2023,'active'),('20233120006','YANG LAN','F','2004-07-04','20233120006@ynu.edu.cn','13810000787',6,2023,'active'),('20233120007','ZHAO MIN','M','2004-08-10','20233120007@ynu.edu.cn','13810000839',1,2023,'active'),('20233120008','SITA GURUNG','F','2004-09-16','20233120008@ynu.edu.cn','13810000993',2,2023,'active'),('20233120009','ZHOU MEI','M','2004-10-23','20233120009@ynu.edu.cn','13810001147',3,2023,'active'),('20233120010','WU JIE','F','2004-11-29','20233120010@ynu.edu.cn','13810001301',4,2023,'active'),('20233120011','XU QIAN','M','2005-01-05','20233120011@ynu.edu.cn','13810001455',5,2023,'active'),('20233120012','SUN JUN','F','2005-02-11','20233120012@ynu.edu.cn','13810001609',6,2023,'active'),('20233120013','MA LEI','M','2005-03-20','20233120013@ynu.edu.cn','13810001661',1,2023,'active'),('20233120014','ZHU TAO','F','2005-04-26','20233120014@ynu.edu.cn','13810001815',2,2023,'active'),('20233120015','PEMBA SHERPA','M','2005-06-02','20233120015@ynu.edu.cn','13810001969',3,2023,'active'),('20233120016','GUO YANG','F','2005-07-09','20233120016@ynu.edu.cn','13810002123',4,2023,'active'),('20233120017','HE PENG','M','2005-08-15','20233120017@ynu.edu.cn','13810002277',5,2023,'active'),('20233120018','GAO YAN','F','2005-09-21','20233120018@ynu.edu.cn','13810002431',6,2023,'active'),('20233120019','LIN YUE','M','2005-10-28','20233120019@ynu.edu.cn','13810002483',1,2023,'active'),('20233120020','LUO FEI','F','2005-12-04','20233120020@ynu.edu.cn','13810002637',2,2023,'active'),('20243120001','MAGAR KRISHNA','M','2006-01-10','20243120001@ynu.edu.cn','13810002774',2,2024,'active'),('20243120002','RAHUL VERMA','F','2006-02-16','20243120002@ynu.edu.cn','13810002945',4,2024,'active'),('20243120003','ZHANG JUN','M','2006-03-25','20243120003@ynu.edu.cn','13810003099',5,2024,'active'),('20243120004','LIU LEI','F','2006-05-01','20243120004@ynu.edu.cn','13810003253',6,2024,'active'),('20243120005','CHEN TAO','M','2006-06-07','20243120005@ynu.edu.cn','13810003305',1,2024,'active'),('20243120006','YANG CHAO','F','2004-01-26','20243120006@ynu.edu.cn','13810003459',2,2024,'active'),('20243120007','ZHAO YANG','M','2004-03-03','20243120007@ynu.edu.cn','13810003613',3,2024,'active'),('20243120008','HUANG PENG','F','2004-04-09','20243120008@ynu.edu.cn','13810003767',4,2024,'active'),('20243120009','ANITA RAI','M','2004-05-16','20243120009@ynu.edu.cn','13810003921',5,2024,'active'),('20243120010','WU YUE','F','2004-06-22','20243120010@ynu.edu.cn','13810004075',6,2024,'active'),('20243120011','XU FEI','M','2004-07-29','20243120011@ynu.edu.cn','13810004127',1,2024,'active'),('20243120012','SUN WEI','F','2004-09-04','20243120012@ynu.edu.cn','13810004281',2,2024,'active'),('20243120013','MA HAO','M','2004-10-11','20243120013@ynu.edu.cn','13810004435',3,2024,'active'),('20243120014','ZHU TING','F','2004-11-17','20243120014@ynu.edu.cn','13810004589',4,2024,'active'),('20243120015','HU FANG','M','2004-12-24','20243120015@ynu.edu.cn','13810004743',5,2024,'active'),('20243120016','BIKASH THAPA','F','2005-01-30','20243120016@ynu.edu.cn','13810004897',6,2024,'active'),('20243120017','HE LAN','M','2005-03-08','20243120017@ynu.edu.cn','13810004949',1,2024,'active'),('20243120018','PAUDEL SANGAM','M','2005-04-14','20243120018@ynu.edu.cn','13810005086',1,2024,'active'),('20243120019','LIN YU','M','2005-05-21','20243120019@ynu.edu.cn','13810005257',3,2024,'active'),('20243120020','LUO MEI','F','2005-06-27','20243120020@ynu.edu.cn','13810005411',4,2024,'active'),('20243120021','LI YUE','M','2005-08-03','20243120021@ynu.edu.cn','13810005565',5,2024,'active'),('20243120022','WANG FEI','F','2005-09-09','20243120022@ynu.edu.cn','13810005719',6,2024,'active'),('20243120023','NISHA KARKI','M','2005-10-16','20243120023@ynu.edu.cn','13810005771',1,2024,'active'),('20243120024','LIU HAO','F','2005-11-22','20243120024@ynu.edu.cn','13810005925',2,2024,'active'),('20243120025','CHEN TING','M','2005-12-29','20243120025@ynu.edu.cn','13810006079',3,2024,'active'),('20243120026','LIZA MST SADIA AFRIN','F','2006-02-04','20243120026@ynu.edu.cn','13810006216',3,2024,'active'),('20243120027','ZHAO XIN','M','2006-03-13','20243120027@ynu.edu.cn','13810006387',5,2024,'active'),('20243120028','HUANG LAN','F','2006-04-19','20243120028@ynu.edu.cn','13810006541',6,2024,'active'),('20243120029','ZHOU MIN','M','2006-05-26','20243120029@ynu.edu.cn','13810006593',1,2024,'active'),('20243120030','DIPESH ADHIKARI','F','2004-01-14','20243120030@ynu.edu.cn','13810006747',2,2024,'active'),('20243120031','XU MEI','M','2004-02-20','20243120031@ynu.edu.cn','13810006901',3,2024,'active'),('20243120032','SUN JIE','F','2004-03-28','20243120032@ynu.edu.cn','13810007055',4,2024,'active'),('20243120033','MA QIAN','M','2004-05-04','20243120033@ynu.edu.cn','13810007209',5,2024,'active'),('20243120034','ZHU JUN','F','2004-06-10','20243120034@ynu.edu.cn','13810007363',6,2024,'active'),('20243120035','HU LEI','M','2004-07-17','20243120035@ynu.edu.cn','13810007415',1,2024,'active'),('20243120036','GUO TAO','F','2004-08-23','20243120036@ynu.edu.cn','13810007569',2,2024,'active'),('20243120037','KABITA SHRESTHA','M','2004-09-29','20243120037@ynu.edu.cn','13810007723',3,2024,'active'),('20243120038','GAO YANG','F','2004-11-05','20243120038@ynu.edu.cn','13810007877',4,2024,'active'),('20243120039','LIN PENG','M','2004-12-12','20243120039@ynu.edu.cn','13810008031',5,2024,'active'),('20243120040','LUO YAN','F','2005-01-18','20243120040@ynu.edu.cn','13810008185',6,2024,'active'),('20243120041','LI YU','M','2005-02-24','20243120041@ynu.edu.cn','13810008237',1,2024,'active'),('20243120042','WANG MEI','F','2005-04-02','20243120042@ynu.edu.cn','13810008391',2,2024,'active'),('20243120043','ZHANG JIE','M','2005-05-09','20243120043@ynu.edu.cn','13810008545',3,2024,'active'),('20243120044','SURAJ POUDEL','F','2005-06-15','20243120044@ynu.edu.cn','13810008699',4,2024,'active'),('20243120045','CHEN JUN','M','2005-07-22','20243120045@ynu.edu.cn','13810008853',5,2024,'active'),('20253120001','YANG LEI','F','2005-08-28','20253120001@ynu.edu.cn','13810009007',6,2025,'active'),('20253120002','ZHAO TAO','M','2005-10-04','20253120002@ynu.edu.cn','13810009059',1,2025,'active'),('20253120003','HUANG CHAO','F','2005-11-10','20253120003@ynu.edu.cn','13810009213',2,2025,'active'),('20253120004','ZHOU YANG','M','2005-12-17','20253120004@ynu.edu.cn','13810009367',3,2025,'active'),('20253120005','WU PENG','F','2006-01-23','20253120005@ynu.edu.cn','13810009521',4,2025,'active'),('20253120006','MIRA TAMANG','M','2006-03-01','20253120006@ynu.edu.cn','13810009675',5,2025,'active'),('20253120007','SUN YUE','F','2006-04-07','20253120007@ynu.edu.cn','13810009829',6,2025,'active'),('20253120008','MA FEI','M','2006-05-14','20253120008@ynu.edu.cn','13810009881',1,2025,'suspended'),('20253120009','ZHU WEI','F','2004-01-02','20253120009@ynu.edu.cn','13810010035',2,2025,'active'),('20253120010','HU HAO','M','2004-02-08','20253120010@ynu.edu.cn','13810010189',3,2025,'active'),('20253120011','GUO TING','F','2004-03-16','20253120011@ynu.edu.cn','13810010343',4,2025,'active'),('20253120012','HE FANG','M','2004-04-22','20253120012@ynu.edu.cn','13810010497',5,2025,'active'),('20253120013','ASHISH YADAV','F','2004-05-29','20253120013@ynu.edu.cn','13810010651',6,2025,'active'),('20253120014','LIN LAN','M','2004-07-05','20253120014@ynu.edu.cn','13810010703',1,2025,'active'),('20253120015','LUO MIN','F','2004-08-11','20253120015@ynu.edu.cn','13810010857',2,2025,'suspended');
/*!40000 ALTER TABLE `student` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `student_term_record`
--

DROP TABLE IF EXISTS `student_term_record`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `student_term_record` (
  `record_id` int NOT NULL AUTO_INCREMENT,
  `student_id` varchar(11) NOT NULL,
  `term_id` int NOT NULL,
  `gpa` decimal(3,2) NOT NULL,
  `credits_attempted` tinyint unsigned NOT NULL,
  `credits_earned` tinyint unsigned NOT NULL,
  PRIMARY KEY (`record_id`),
  UNIQUE KEY `uq_record_student_term` (`student_id`,`term_id`),
  KEY `fk_record_term` (`term_id`),
  CONSTRAINT `fk_record_student` FOREIGN KEY (`student_id`) REFERENCES `student` (`student_id`),
  CONSTRAINT `fk_record_term` FOREIGN KEY (`term_id`) REFERENCES `academic_term` (`term_id`),
  CONSTRAINT `chk_record_credits` CHECK ((`credits_earned` <= `credits_attempted`)),
  CONSTRAINT `chk_record_gpa` CHECK ((`gpa` between 0.00 and 4.00))
) ENGINE=InnoDB AUTO_INCREMENT=321 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `student_term_record`
--

LOCK TABLES `student_term_record` WRITE;
/*!40000 ALTER TABLE `student_term_record` DISABLE KEYS */;
INSERT INTO `student_term_record` VALUES (1,'20233120001',1,2.54,24,24),(2,'20233120001',2,2.50,20,18),(3,'20233120001',3,2.67,22,22),(4,'20233120001',4,2.63,24,24),(5,'20233120002',1,3.02,20,20),(6,'20233120002',2,2.98,22,22),(7,'20233120002',3,2.94,24,24),(8,'20233120002',4,2.90,20,18),(9,'20233120003',1,3.29,22,22),(10,'20233120003',2,3.25,24,24),(11,'20233120003',3,3.21,20,20),(12,'20233120003',4,3.38,22,22),(13,'20233120004',1,3.77,24,22),(14,'20233120004',2,3.73,20,20),(15,'20233120004',3,3.69,22,22),(16,'20233120004',4,3.65,24,24),(17,'20233120005',1,2.33,20,20),(18,'20233120005',2,2.29,22,22),(19,'20233120005',3,2.25,24,22),(20,'20233120005',4,2.42,20,20),(21,'20233120006',1,2.81,22,22),(22,'20233120006',2,2.77,24,24),(23,'20233120006',3,2.73,20,20),(24,'20233120006',4,2.69,22,22),(25,'20233120007',1,3.08,24,24),(26,'20233120007',2,3.04,20,20),(27,'20233120007',3,3.00,22,22),(28,'20233120007',4,3.17,24,24),(29,'20233120008',1,3.35,20,20),(30,'20233120008',2,3.52,22,20),(31,'20233120008',3,3.48,24,24),(32,'20233120008',4,3.44,20,20),(33,'20233120009',1,3.83,22,22),(34,'20233120009',2,3.79,24,24),(35,'20233120009',3,3.75,20,20),(36,'20233120009',4,3.92,22,20),(37,'20233120010',1,2.39,24,24),(38,'20233120010',2,2.56,20,20),(39,'20233120010',3,2.52,22,22),(40,'20233120010',4,2.48,24,24),(41,'20233120011',1,2.87,20,18),(42,'20233120011',2,2.83,22,22),(43,'20233120011',3,2.79,24,24),(44,'20233120011',4,2.75,20,20),(45,'20233120012',1,3.14,22,22),(46,'20233120012',2,3.31,24,24),(47,'20233120012',3,3.27,20,18),(48,'20233120012',4,3.23,22,22),(49,'20233120013',1,3.62,24,24),(50,'20233120013',2,3.58,20,20),(51,'20233120013',3,3.54,22,22),(52,'20233120013',4,3.50,24,24),(53,'20233120014',1,2.18,20,20),(54,'20233120014',2,2.35,22,22),(55,'20233120014',3,2.31,24,24),(56,'20233120014',4,2.27,20,20),(57,'20233120015',1,2.66,22,22),(58,'20233120015',2,2.62,24,22),(59,'20233120015',3,2.58,20,20),(60,'20233120015',4,2.54,22,22),(61,'20233120016',1,2.93,24,24),(62,'20233120016',2,2.89,20,20),(63,'20233120016',3,3.06,22,22),(64,'20233120016',4,3.02,24,22),(65,'20233120017',1,3.41,20,20),(66,'20233120017',2,3.37,22,22),(67,'20233120017',3,3.33,24,24),(68,'20233120017',4,3.29,20,20),(69,'20233120018',1,3.68,22,20),(70,'20233120018',2,3.64,24,24),(71,'20233120018',3,3.81,20,20),(72,'20233120018',4,3.77,22,22),(73,'20233120019',1,2.45,24,24),(74,'20233120019',2,2.41,20,20),(75,'20233120019',3,2.37,22,20),(76,'20233120019',4,2.33,24,24),(77,'20233120020',1,2.72,20,20),(78,'20233120020',2,2.68,22,22),(79,'20233120020',3,2.85,24,24),(80,'20233120020',4,2.81,20,20),(81,'20243120001',1,3.80,24,24),(82,'20243120001',2,3.75,20,18),(83,'20243120001',3,3.85,22,22),(84,'20243120001',4,3.80,24,24),(85,'20243120002',1,3.02,20,20),(86,'20243120002',2,2.98,22,22),(87,'20243120002',3,2.94,24,24),(88,'20243120002',4,2.90,20,18),(89,'20243120003',1,3.29,22,22),(90,'20243120003',2,3.25,24,24),(91,'20243120003',3,3.21,20,20),(92,'20243120003',4,3.38,22,22),(93,'20243120004',1,3.77,24,22),(94,'20243120004',2,3.73,20,20),(95,'20243120004',3,3.69,22,22),(96,'20243120004',4,3.65,24,24),(97,'20243120005',1,2.33,20,20),(98,'20243120005',2,2.29,22,22),(99,'20243120005',3,2.25,24,22),(100,'20243120005',4,2.42,20,20),(101,'20243120006',1,2.81,22,22),(102,'20243120006',2,2.77,24,24),(103,'20243120006',3,2.73,20,20),(104,'20243120006',4,2.69,22,22),(105,'20243120007',1,3.08,24,24),(106,'20243120007',2,3.04,20,20),(107,'20243120007',3,3.00,22,22),(108,'20243120007',4,3.17,24,24),(109,'20243120008',1,3.35,20,20),(110,'20243120008',2,3.52,22,20),(111,'20243120008',3,3.48,24,24),(112,'20243120008',4,3.44,20,20),(113,'20243120009',1,3.83,22,22),(114,'20243120009',2,3.79,24,24),(115,'20243120009',3,3.75,20,20),(116,'20243120009',4,3.92,22,20),(117,'20243120010',1,2.39,24,24),(118,'20243120010',2,2.56,20,20),(119,'20243120010',3,2.52,22,22),(120,'20243120010',4,2.48,24,24),(121,'20243120011',1,2.87,20,18),(122,'20243120011',2,2.83,22,22),(123,'20243120011',3,2.79,24,24),(124,'20243120011',4,2.75,20,20),(125,'20243120012',1,3.14,22,22),(126,'20243120012',2,3.31,24,24),(127,'20243120012',3,3.27,20,18),(128,'20243120012',4,3.23,22,22),(129,'20243120013',1,3.62,24,24),(130,'20243120013',2,3.58,20,20),(131,'20243120013',3,3.54,22,22),(132,'20243120013',4,3.50,24,24),(133,'20243120014',1,2.18,20,20),(134,'20243120014',2,2.35,22,22),(135,'20243120014',3,2.31,24,24),(136,'20243120014',4,2.27,20,20),(137,'20243120015',1,2.66,22,22),(138,'20243120015',2,2.62,24,22),(139,'20243120015',3,2.58,20,20),(140,'20243120015',4,2.54,22,22),(141,'20243120016',1,2.93,24,24),(142,'20243120016',2,2.89,20,20),(143,'20243120016',3,3.06,22,22),(144,'20243120016',4,3.02,24,22),(145,'20243120017',1,3.41,20,20),(146,'20243120017',2,3.37,22,22),(147,'20243120017',3,3.33,24,24),(148,'20243120017',4,3.29,20,20),(149,'20243120018',1,3.60,22,20),(150,'20243120018',2,3.65,24,24),(151,'20243120018',3,3.70,20,20),(152,'20243120018',4,3.55,22,22),(153,'20243120019',1,2.45,24,24),(154,'20243120019',2,2.41,20,20),(155,'20243120019',3,2.37,22,20),(156,'20243120019',4,2.33,24,24),(157,'20243120020',1,2.72,20,20),(158,'20243120020',2,2.68,22,22),(159,'20243120020',3,2.85,24,24),(160,'20243120020',4,2.81,20,20),(161,'20243120021',1,3.20,22,22),(162,'20243120021',2,3.16,24,24),(163,'20243120021',3,3.12,20,20),(164,'20243120021',4,3.08,22,22),(165,'20243120022',1,3.47,24,24),(166,'20243120022',2,3.43,20,18),(167,'20243120022',3,3.60,22,22),(168,'20243120022',4,3.56,24,24),(169,'20243120023',1,3.95,20,20),(170,'20243120023',2,3.91,22,22),(171,'20243120023',3,3.87,24,24),(172,'20243120023',4,3.83,20,18),(173,'20243120024',1,2.51,22,22),(174,'20243120024',2,2.47,24,24),(175,'20243120024',3,2.43,20,20),(176,'20243120024',4,2.60,22,22),(177,'20243120025',1,2.99,24,22),(178,'20243120025',2,2.95,20,20),(179,'20243120025',3,2.91,22,22),(180,'20243120025',4,2.87,24,24),(181,'20243120026',1,3.50,20,20),(182,'20243120026',2,3.55,22,22),(183,'20243120026',3,3.60,24,22),(184,'20243120026',4,3.65,20,20),(185,'20243120027',1,3.74,22,22),(186,'20243120027',2,3.70,24,24),(187,'20243120027',3,3.66,20,20),(188,'20243120027',4,3.62,22,22),(189,'20243120028',1,2.30,24,24),(190,'20243120028',2,2.26,20,20),(191,'20243120028',3,2.22,22,22),(192,'20243120028',4,2.39,24,24),(193,'20243120029',1,2.57,20,20),(194,'20243120029',2,2.74,22,20),(195,'20243120029',3,2.70,24,24),(196,'20243120029',4,2.66,20,20),(197,'20243120030',1,3.05,22,22),(198,'20243120030',2,3.01,24,24),(199,'20243120030',3,2.97,20,20),(200,'20243120030',4,3.14,22,20),(201,'20243120031',1,3.32,24,24),(202,'20243120031',2,3.49,20,20),(203,'20243120031',3,3.45,22,22),(204,'20243120031',4,3.41,24,24),(205,'20243120032',1,3.80,20,18),(206,'20243120032',2,3.76,22,22),(207,'20243120032',3,3.72,24,24),(208,'20243120032',4,3.68,20,20),(209,'20243120033',1,2.36,22,22),(210,'20243120033',2,2.53,24,24),(211,'20243120033',3,2.49,20,18),(212,'20243120033',4,2.45,22,22),(213,'20243120034',1,2.84,24,24),(214,'20243120034',2,2.80,20,20),(215,'20243120034',3,2.76,22,22),(216,'20243120034',4,2.72,24,24),(217,'20243120035',1,3.11,20,20),(218,'20243120035',2,3.28,22,22),(219,'20243120035',3,3.24,24,24),(220,'20243120035',4,3.20,20,20),(221,'20243120036',1,3.59,22,22),(222,'20243120036',2,3.55,24,22),(223,'20243120036',3,3.51,20,20),(224,'20243120036',4,3.47,22,22),(225,'20243120037',1,2.15,24,24),(226,'20243120037',2,2.11,20,20),(227,'20243120037',3,2.28,22,22),(228,'20243120037',4,2.24,24,22),(229,'20243120038',1,2.63,20,20),(230,'20243120038',2,2.59,22,22),(231,'20243120038',3,2.55,24,24),(232,'20243120038',4,2.51,20,20),(233,'20243120039',1,2.90,22,20),(234,'20243120039',2,2.86,24,24),(235,'20243120039',3,3.03,20,20),(236,'20243120039',4,2.99,22,22),(237,'20243120040',1,3.38,24,24),(238,'20243120040',2,3.34,20,20),(239,'20243120040',3,3.30,22,20),(240,'20243120040',4,3.26,24,24),(241,'20243120041',1,3.65,20,20),(242,'20243120041',2,3.61,22,22),(243,'20243120041',3,3.78,24,24),(244,'20243120041',4,3.74,20,20),(245,'20243120042',1,2.42,22,22),(246,'20243120042',2,2.38,24,24),(247,'20243120042',3,2.34,20,20),(248,'20243120042',4,2.30,22,22),(249,'20243120043',1,2.69,24,24),(250,'20243120043',2,2.65,20,18),(251,'20243120043',3,2.82,22,22),(252,'20243120043',4,2.78,24,24),(253,'20243120044',1,3.17,20,20),(254,'20243120044',2,3.13,22,22),(255,'20243120044',3,3.09,24,24),(256,'20243120044',4,3.05,20,18),(257,'20243120045',1,3.44,22,22),(258,'20243120045',2,3.40,24,24),(259,'20243120045',3,3.36,20,20),(260,'20243120045',4,3.53,22,22),(261,'20253120001',1,2.54,24,24),(262,'20253120001',2,2.50,20,18),(263,'20253120001',3,2.67,22,22),(264,'20253120001',4,2.63,24,24),(265,'20253120002',1,3.02,20,20),(266,'20253120002',2,2.98,22,22),(267,'20253120002',3,2.94,24,24),(268,'20253120002',4,2.90,20,18),(269,'20253120003',1,3.29,22,22),(270,'20253120003',2,3.25,24,24),(271,'20253120003',3,3.21,20,20),(272,'20253120003',4,3.38,22,22),(273,'20253120004',1,3.77,24,22),(274,'20253120004',2,3.73,20,20),(275,'20253120004',3,3.69,22,22),(276,'20253120004',4,3.65,24,24),(277,'20253120005',1,2.33,20,20),(278,'20253120005',2,2.29,22,22),(279,'20253120005',3,2.25,24,22),(280,'20253120005',4,2.42,20,20),(281,'20253120006',1,2.81,22,22),(282,'20253120006',2,2.77,24,24),(283,'20253120006',3,2.73,20,20),(284,'20253120006',4,2.69,22,22),(285,'20253120007',1,3.08,24,24),(286,'20253120007',2,3.04,20,20),(287,'20253120007',3,3.00,22,22),(288,'20253120007',4,3.17,24,24),(289,'20253120008',1,3.35,20,20),(290,'20253120008',2,3.52,22,20),(291,'20253120008',3,3.48,24,24),(292,'20253120008',4,3.44,20,20),(293,'20253120009',1,3.83,22,22),(294,'20253120009',2,3.79,24,24),(295,'20253120009',3,3.75,20,20),(296,'20253120009',4,3.92,22,20),(297,'20253120010',1,2.39,24,24),(298,'20253120010',2,2.56,20,20),(299,'20253120010',3,2.52,22,22),(300,'20253120010',4,2.48,24,24),(301,'20253120011',1,2.87,20,18),(302,'20253120011',2,2.83,22,22),(303,'20253120011',3,2.79,24,24),(304,'20253120011',4,2.75,20,20),(305,'20253120012',1,3.14,22,22),(306,'20253120012',2,3.31,24,24),(307,'20253120012',3,3.27,20,18),(308,'20253120012',4,3.23,22,22),(309,'20253120013',1,3.62,24,24),(310,'20253120013',2,3.58,20,20),(311,'20253120013',3,3.54,22,22),(312,'20253120013',4,3.50,24,24),(313,'20253120014',1,2.18,20,20),(314,'20253120014',2,2.35,22,22),(315,'20253120014',3,2.31,24,24),(316,'20253120014',4,2.27,20,20),(317,'20253120015',1,2.66,22,22),(318,'20253120015',2,2.62,24,22),(319,'20253120015',3,2.58,20,20),(320,'20253120015',4,2.54,22,22);
/*!40000 ALTER TABLE `student_term_record` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `v_application_score`
--

DROP TABLE IF EXISTS `v_application_score`;
/*!50001 DROP VIEW IF EXISTS `v_application_score`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_application_score` AS SELECT 
 1 AS `application_id`,
 1 AS `review_count`,
 1 AS `final_score`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_application_summary`
--

DROP TABLE IF EXISTS `v_application_summary`;
/*!50001 DROP VIEW IF EXISTS `v_application_summary`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_application_summary` AS SELECT 
 1 AS `application_id`,
 1 AS `student_id`,
 1 AS `student_name`,
 1 AS `dept_name`,
 1 AS `cycle_id`,
 1 AS `scholarship_name`,
 1 AS `term_name`,
 1 AS `status`,
 1 AS `family_income`,
 1 AS `submitted_at`,
 1 AS `review_count`,
 1 AS `final_score`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_assignment_details`
--

DROP TABLE IF EXISTS `v_assignment_details`;
/*!50001 DROP VIEW IF EXISTS `v_assignment_details`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_assignment_details` AS SELECT 
 1 AS `assignment_id`,
 1 AS `reviewer_id`,
 1 AS `reviewer_name`,
 1 AS `application_id`,
 1 AS `student_id`,
 1 AS `student_name`,
 1 AS `student_dept`,
 1 AS `scholarship_name`,
 1 AS `cycle_id`,
 1 AS `deadline`,
 1 AS `assigned_at`,
 1 AS `due_date`,
 1 AS `assignment_status`,
 1 AS `conflict_flag`,
 1 AS `review_id`,
 1 AS `recommendation`,
 1 AS `review_submitted_at`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_cycle_eligibility`
--

DROP TABLE IF EXISTS `v_cycle_eligibility`;
/*!50001 DROP VIEW IF EXISTS `v_cycle_eligibility`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_cycle_eligibility` AS SELECT 
 1 AS `cycle_id`,
 1 AS `student_id`,
 1 AS `full_name`,
 1 AS `cgpa`,
 1 AS `credits_earned`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_cycle_ranking`
--

DROP TABLE IF EXISTS `v_cycle_ranking`;
/*!50001 DROP VIEW IF EXISTS `v_cycle_ranking`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_cycle_ranking` AS SELECT 
 1 AS `cycle_id`,
 1 AS `application_id`,
 1 AS `student_id`,
 1 AS `student_name`,
 1 AS `review_count`,
 1 AS `final_score`,
 1 AS `rank_no`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_finance_awards`
--

DROP TABLE IF EXISTS `v_finance_awards`;
/*!50001 DROP VIEW IF EXISTS `v_finance_awards`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_finance_awards` AS SELECT 
 1 AS `award_id`,
 1 AS `application_id`,
 1 AS `student_id`,
 1 AS `student_name`,
 1 AS `cycle_id`,
 1 AS `scholarship_name`,
 1 AS `term_name`,
 1 AS `rank_no`,
 1 AS `amount`,
 1 AS `paid_total`,
 1 AS `committed_total`,
 1 AS `remaining_amount`,
 1 AS `status`,
 1 AS `awarded_at`,
 1 AS `approved_by`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_open_cycles`
--

DROP TABLE IF EXISTS `v_open_cycles`;
/*!50001 DROP VIEW IF EXISTS `v_open_cycles`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_open_cycles` AS SELECT 
 1 AS `cycle_id`,
 1 AS `scholarship_code`,
 1 AS `scholarship_name`,
 1 AS `category_name`,
 1 AS `term_name`,
 1 AS `quota`,
 1 AS `award_amount`,
 1 AS `min_gpa`,
 1 AS `min_credits`,
 1 AS `max_family_income`,
 1 AS `open_date`,
 1 AS `deadline`,
 1 AS `status`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_reviewer_assignments`
--

DROP TABLE IF EXISTS `v_reviewer_assignments`;
/*!50001 DROP VIEW IF EXISTS `v_reviewer_assignments`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_reviewer_assignments` AS SELECT 
 1 AS `assignment_id`,
 1 AS `application_id`,
 1 AS `student_name`,
 1 AS `student_dept`,
 1 AS `scholarship_name`,
 1 AS `cycle_id`,
 1 AS `deadline`,
 1 AS `assigned_at`,
 1 AS `due_date`,
 1 AS `assignment_status`,
 1 AS `conflict_flag`,
 1 AS `review_id`,
 1 AS `recommendation`,
 1 AS `review_submitted_at`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_reviewer_scores`
--

DROP TABLE IF EXISTS `v_reviewer_scores`;
/*!50001 DROP VIEW IF EXISTS `v_reviewer_scores`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_reviewer_scores` AS SELECT 
 1 AS `review_id`,
 1 AS `assignment_id`,
 1 AS `application_id`,
 1 AS `criterion_id`,
 1 AS `criterion_name`,
 1 AS `weight`,
 1 AS `max_score`,
 1 AS `score`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_student_gpa`
--

DROP TABLE IF EXISTS `v_student_gpa`;
/*!50001 DROP VIEW IF EXISTS `v_student_gpa`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_student_gpa` AS SELECT 
 1 AS `student_id`,
 1 AS `full_name`,
 1 AS `dept_id`,
 1 AS `status`,
 1 AS `cgpa`,
 1 AS `credits_earned`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_student_own_applications`
--

DROP TABLE IF EXISTS `v_student_own_applications`;
/*!50001 DROP VIEW IF EXISTS `v_student_own_applications`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_student_own_applications` AS SELECT 
 1 AS `application_id`,
 1 AS `student_id`,
 1 AS `cycle_id`,
 1 AS `scholarship_name`,
 1 AS `term_name`,
 1 AS `statement`,
 1 AS `family_income`,
 1 AS `status`,
 1 AS `submitted_at`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_student_own_documents`
--

DROP TABLE IF EXISTS `v_student_own_documents`;
/*!50001 DROP VIEW IF EXISTS `v_student_own_documents`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_student_own_documents` AS SELECT 
 1 AS `doc_id`,
 1 AS `application_id`,
 1 AS `doc_type`,
 1 AS `file_ref`,
 1 AS `uploaded_at`,
 1 AS `verification_status`,
 1 AS `verified_at`*/;
SET character_set_client = @saved_cs_client;

--
-- Dumping events for database 'scholarship_db'
--

--
-- Dumping routines for database 'scholarship_db'
--
/*!50003 DROP FUNCTION IF EXISTS `fn_application_score` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_application_score`(p_application_id INT) RETURNS decimal(5,2)
    READS SQL DATA
BEGIN
  DECLARE v_score DECIMAL(5,2);
  SELECT final_score INTO v_score
    FROM v_application_score
   WHERE application_id = p_application_id;
  RETURN COALESCE(v_score, 0.00);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_cumulative_gpa` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_cumulative_gpa`(p_student_id VARCHAR(11)) RETURNS decimal(4,2)
    READS SQL DATA
BEGIN
  DECLARE v_gpa DECIMAL(4,2);
  SELECT COALESCE(SUM(gpa * credits_attempted) / NULLIF(SUM(credits_attempted), 0), 0.00)
    INTO v_gpa
    FROM student_term_record
   WHERE student_id = p_student_id;
  RETURN v_gpa;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_earned_credits` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_earned_credits`(p_student_id VARCHAR(11)) RETURNS int
    READS SQL DATA
BEGIN
  DECLARE v_credits INT;
  SELECT COALESCE(SUM(credits_earned), 0) INTO v_credits
    FROM student_term_record
   WHERE student_id = p_student_id;
  RETURN v_credits;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_allocate_scholarships` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_allocate_scholarships`(
  IN  p_cycle_id      INT,
  OUT p_awarded_count INT
)
BEGIN
  DECLARE v_status    VARCHAR(20);
  DECLARE v_quota     SMALLINT UNSIGNED;
  DECLARE v_amount    DECIMAL(10,2);
  DECLARE v_already   SMALLINT UNSIGNED;
  DECLARE v_remaining SMALLINT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT status, quota, award_amount
    INTO v_status, v_quota, v_amount
    FROM scholarship_cycle
   WHERE cycle_id = p_cycle_id
     FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle not found';
  END IF;

  IF v_status NOT IN ('reviewing', 'closed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cycle is not ready for award allocation';
  END IF;

  SELECT COUNT(*) INTO v_already
    FROM award
   WHERE cycle_id = p_cycle_id AND status <> 'cancelled';

  SET v_remaining = v_quota - v_already;
  SET p_awarded_count = 0;

  IF v_remaining > 0 THEN
    INSERT INTO award (application_id, cycle_id, rank_no, amount, status, approved_by)
    SELECT t.application_id,
           p_cycle_id,
           v_already + t.rn,
           v_amount,
           'approved',
           SUBSTRING_INDEX(USER(), '@', 1)
      FROM (
            SELECT r.application_id,
                   ROW_NUMBER() OVER (ORDER BY r.final_score DESC, r.application_id) AS rn
              FROM v_cycle_ranking r
             WHERE r.cycle_id = p_cycle_id
               AND NOT EXISTS (SELECT 1 FROM award aw
                                WHERE aw.application_id = r.application_id)
           ) t
     WHERE t.rn <= v_remaining;

    SET p_awarded_count = ROW_COUNT();

    UPDATE application a
      JOIN award aw ON aw.application_id = a.application_id
       SET a.status = 'awarded'
     WHERE aw.cycle_id = p_cycle_id
       AND a.status <> 'awarded';
  END IF;

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_disburse_award` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_disburse_award`(
  IN  p_award_id        INT,
  IN  p_amount          DECIMAL(10,2),
  IN  p_method          VARCHAR(20),
  IN  p_reference_no    VARCHAR(40),
  OUT p_disbursement_id INT
)
BEGIN
  DECLARE v_award_amount DECIMAL(10,2);
  DECLARE v_award_status VARCHAR(20);
  DECLARE v_committed    DECIMAL(10,2) DEFAULT 0.00;
  DECLARE v_next_inst    TINYINT UNSIGNED;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT amount, status
    INTO v_award_amount, v_award_status
    FROM award
   WHERE award_id = p_award_id
     FOR UPDATE;

  IF v_award_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Award not found';
  END IF;

  IF v_award_status <> 'approved' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved award can be disbursed';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disbursement amount must be positive';
  END IF;

  SELECT COALESCE(SUM(amount), 0)
    INTO v_committed
    FROM disbursement
   WHERE award_id = p_award_id
     AND status IN ('paid', 'scheduled');

  IF v_committed + p_amount > v_award_amount THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disbursement exceeds the remaining award balance';
  END IF;

  SELECT COALESCE(MAX(installment_no), 0) + 1
    INTO v_next_inst
    FROM disbursement
   WHERE award_id = p_award_id;

  INSERT INTO disbursement
    (award_id, installment_no, amount, method, reference_no, scheduled_date, paid_date, status)
  VALUES
    (p_award_id, v_next_inst, p_amount, p_method, p_reference_no, CURDATE(), CURDATE(), 'paid');

  SET p_disbursement_id = LAST_INSERT_ID();

  IF v_committed + p_amount = v_award_amount THEN
    UPDATE award SET status = 'disbursed' WHERE award_id = p_award_id;
  END IF;

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_find_student_safe` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_find_student_safe`(IN p_name VARCHAR(80))
BEGIN
  SET @pattern = IF(p_name IS NULL OR CHAR_LENGTH(TRIM(p_name)) < 3,
                    NULL,
                    CONCAT(TRIM(p_name), '%'));
  PREPARE stmt FROM
    'SELECT student_id, full_name, dept_id FROM student WHERE full_name LIKE ? ORDER BY student_id';
  EXECUTE stmt USING @pattern;
  DEALLOCATE PREPARE stmt;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_find_student_unsafe` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_find_student_unsafe`(IN p_name VARCHAR(80))
    SQL SECURITY INVOKER
BEGIN
  SET @sql = CONCAT(
    'SELECT student_id, full_name, email, phone FROM student ',
    'WHERE full_name LIKE ''', p_name, '%''');
  PREPARE stmt FROM @sql;
  EXECUTE stmt;
  DEALLOCATE PREPARE stmt;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_submit_application` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_submit_application`(
  IN  p_student_id     VARCHAR(11),
  IN  p_cycle_id       INT,
  IN  p_statement      TEXT,
  IN  p_family_income  DECIMAL(10,2),
  IN  p_transcript_ref VARCHAR(255),
  IN  p_income_ref     VARCHAR(255),
  OUT p_application_id INT
)
BEGIN
  DECLARE v_open         DATETIME;
  DECLARE v_deadline     DATETIME;
  DECLARE v_min_gpa      DECIMAL(3,2);
  DECLARE v_min_credits  SMALLINT UNSIGNED;
  DECLARE v_max_income   DECIMAL(10,2);
  DECLARE v_gpa          DECIMAL(4,2);
  DECLARE v_credits      INT;
  DECLARE v_caller_student VARCHAR(11);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  
  
  SELECT acc.student_id INTO v_caller_student
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'student'
     AND acc.is_active = TRUE;

  IF v_caller_student IS NOT NULL AND v_caller_student <> p_student_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Students may only submit their own application';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM student
                  WHERE student_id = p_student_id AND status = 'active') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student not found or not active';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM scholarship_cycle
                  WHERE cycle_id = p_cycle_id AND status = 'open') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle is not open for applications';
  END IF;

  SELECT open_date, deadline, min_gpa, min_credits, max_family_income
    INTO v_open, v_deadline, v_min_gpa, v_min_credits, v_max_income
    FROM scholarship_cycle
   WHERE cycle_id = p_cycle_id;

  IF NOW() < v_open OR NOW() > v_deadline THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application window is closed';
  END IF;

  IF p_family_income IS NULL OR p_family_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Family income must be a non-negative number';
  END IF;

  SET v_gpa = fn_cumulative_gpa(p_student_id);
  SET v_credits = fn_earned_credits(p_student_id);

  IF v_gpa < v_min_gpa THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cumulative GPA is below the cycle requirement';
  END IF;

  IF v_credits < v_min_credits THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Earned credits are below the cycle requirement';
  END IF;

  IF v_max_income IS NOT NULL AND p_family_income > v_max_income THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Family income exceeds the cycle limit';
  END IF;

  IF EXISTS (SELECT 1 FROM application
              WHERE student_id = p_student_id AND cycle_id = p_cycle_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duplicate application for this cycle';
  END IF;

  INSERT INTO application (student_id, cycle_id, statement, family_income, status, submitted_at)
  VALUES (p_student_id, p_cycle_id, p_statement, p_family_income, 'submitted', NOW());

  SET p_application_id = LAST_INSERT_ID();

  INSERT INTO application_document (application_id, doc_type, file_ref, uploaded_at)
  VALUES (p_application_id, 'transcript', p_transcript_ref, NOW());

  IF p_income_ref IS NOT NULL THEN
    INSERT INTO application_document (application_id, doc_type, file_ref, uploaded_at)
    VALUES (p_application_id, 'income_certificate', p_income_ref, NOW());
  END IF;

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Current Database: `scholarship_db`
--

USE `scholarship_db`;

--
-- Final view structure for view `v_application_score`
--

/*!50001 DROP VIEW IF EXISTS `v_application_score`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_application_score` AS select `ra`.`application_id` AS `application_id`,count(distinct `r`.`review_id`) AS `review_count`,round(avg(`rt`.`review_total`),2) AS `final_score` from ((`review_assignment` `ra` join `review` `r` on((`r`.`assignment_id` = `ra`.`assignment_id`))) join (select `rs`.`review_id` AS `review_id`,((sum(((`rs`.`score` / `cc`.`max_score`) * `cc`.`weight`)) * 100) / sum(`cc`.`weight`)) AS `review_total` from (`review_score` `rs` join `cycle_criterion` `cc` on((`cc`.`criterion_id` = `rs`.`criterion_id`))) group by `rs`.`review_id`) `rt` on((`rt`.`review_id` = `r`.`review_id`))) where (`ra`.`conflict_flag` = false) group by `ra`.`application_id` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_application_summary`
--

/*!50001 DROP VIEW IF EXISTS `v_application_summary`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_application_summary` AS select `a`.`application_id` AS `application_id`,`a`.`student_id` AS `student_id`,`s`.`full_name` AS `student_name`,`d`.`dept_name` AS `dept_name`,`c`.`cycle_id` AS `cycle_id`,`sc`.`scholarship_name` AS `scholarship_name`,`t`.`term_name` AS `term_name`,`a`.`status` AS `status`,`a`.`family_income` AS `family_income`,`a`.`submitted_at` AS `submitted_at`,coalesce(`sc_res`.`review_count`,0) AS `review_count`,`sc_res`.`final_score` AS `final_score` from ((((((`application` `a` join `student` `s` on((`s`.`student_id` = `a`.`student_id`))) join `department` `d` on((`d`.`dept_id` = `s`.`dept_id`))) join `scholarship_cycle` `c` on((`c`.`cycle_id` = `a`.`cycle_id`))) join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) join `academic_term` `t` on((`t`.`term_id` = `c`.`term_id`))) left join `v_application_score` `sc_res` on((`sc_res`.`application_id` = `a`.`application_id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_assignment_details`
--

/*!50001 DROP VIEW IF EXISTS `v_assignment_details`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_assignment_details` AS select `ra`.`assignment_id` AS `assignment_id`,`ra`.`reviewer_id` AS `reviewer_id`,`rv`.`full_name` AS `reviewer_name`,`ra`.`application_id` AS `application_id`,`a`.`student_id` AS `student_id`,`s`.`full_name` AS `student_name`,`d`.`dept_name` AS `student_dept`,`sc`.`scholarship_name` AS `scholarship_name`,`a`.`cycle_id` AS `cycle_id`,`c`.`deadline` AS `deadline`,`ra`.`assigned_at` AS `assigned_at`,`ra`.`due_date` AS `due_date`,`ra`.`status` AS `assignment_status`,`ra`.`conflict_flag` AS `conflict_flag`,`r`.`review_id` AS `review_id`,`r`.`recommendation` AS `recommendation`,`r`.`submitted_at` AS `review_submitted_at` from (((((((`review_assignment` `ra` join `reviewer` `rv` on((`rv`.`reviewer_id` = `ra`.`reviewer_id`))) join `application` `a` on((`a`.`application_id` = `ra`.`application_id`))) join `student` `s` on((`s`.`student_id` = `a`.`student_id`))) join `department` `d` on((`d`.`dept_id` = `s`.`dept_id`))) join `scholarship_cycle` `c` on((`c`.`cycle_id` = `a`.`cycle_id`))) join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) left join `review` `r` on((`r`.`assignment_id` = `ra`.`assignment_id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_cycle_eligibility`
--

/*!50001 DROP VIEW IF EXISTS `v_cycle_eligibility`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_cycle_eligibility` AS select `c`.`cycle_id` AS `cycle_id`,`g`.`student_id` AS `student_id`,`g`.`full_name` AS `full_name`,`g`.`cgpa` AS `cgpa`,`g`.`credits_earned` AS `credits_earned` from (`scholarship_cycle` `c` join `v_student_gpa` `g` on((`g`.`status` = 'active'))) where ((`g`.`cgpa` >= `c`.`min_gpa`) and (`g`.`credits_earned` >= `c`.`min_credits`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_cycle_ranking`
--

/*!50001 DROP VIEW IF EXISTS `v_cycle_ranking`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_cycle_ranking` AS select `a`.`cycle_id` AS `cycle_id`,`s`.`application_id` AS `application_id`,`a`.`student_id` AS `student_id`,`st`.`full_name` AS `student_name`,`s`.`review_count` AS `review_count`,`s`.`final_score` AS `final_score`,dense_rank() OVER (PARTITION BY `a`.`cycle_id` ORDER BY `s`.`final_score` desc )  AS `rank_no` from ((`v_application_score` `s` join `application` `a` on((`a`.`application_id` = `s`.`application_id`))) join `student` `st` on((`st`.`student_id` = `a`.`student_id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_finance_awards`
--

/*!50001 DROP VIEW IF EXISTS `v_finance_awards`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_finance_awards` AS select `aw`.`award_id` AS `award_id`,`aw`.`application_id` AS `application_id`,`a`.`student_id` AS `student_id`,`s`.`full_name` AS `student_name`,`aw`.`cycle_id` AS `cycle_id`,`sc`.`scholarship_name` AS `scholarship_name`,`t`.`term_name` AS `term_name`,`aw`.`rank_no` AS `rank_no`,`aw`.`amount` AS `amount`,coalesce(sum((case when (`d`.`status` = 'paid') then `d`.`amount` else 0 end)),0) AS `paid_total`,coalesce(sum((case when (`d`.`status` in ('paid','scheduled')) then `d`.`amount` else 0 end)),0) AS `committed_total`,(`aw`.`amount` - coalesce(sum((case when (`d`.`status` in ('paid','scheduled')) then `d`.`amount` else 0 end)),0)) AS `remaining_amount`,`aw`.`status` AS `status`,`aw`.`awarded_at` AS `awarded_at`,`aw`.`approved_by` AS `approved_by` from ((((((`award` `aw` join `application` `a` on((`a`.`application_id` = `aw`.`application_id`))) join `student` `s` on((`s`.`student_id` = `a`.`student_id`))) join `scholarship_cycle` `c` on((`c`.`cycle_id` = `aw`.`cycle_id`))) join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) join `academic_term` `t` on((`t`.`term_id` = `c`.`term_id`))) left join `disbursement` `d` on((`d`.`award_id` = `aw`.`award_id`))) group by `aw`.`award_id`,`aw`.`application_id`,`a`.`student_id`,`s`.`full_name`,`aw`.`cycle_id`,`sc`.`scholarship_name`,`t`.`term_name`,`aw`.`rank_no`,`aw`.`amount`,`aw`.`status`,`aw`.`awarded_at`,`aw`.`approved_by` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_open_cycles`
--

/*!50001 DROP VIEW IF EXISTS `v_open_cycles`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_open_cycles` AS select `c`.`cycle_id` AS `cycle_id`,`sc`.`scholarship_code` AS `scholarship_code`,`sc`.`scholarship_name` AS `scholarship_name`,`cat`.`category_name` AS `category_name`,`t`.`term_name` AS `term_name`,`c`.`quota` AS `quota`,`c`.`award_amount` AS `award_amount`,`c`.`min_gpa` AS `min_gpa`,`c`.`min_credits` AS `min_credits`,`c`.`max_family_income` AS `max_family_income`,`c`.`open_date` AS `open_date`,`c`.`deadline` AS `deadline`,`c`.`status` AS `status` from (((`scholarship_cycle` `c` join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) join `scholarship_category` `cat` on((`cat`.`category_id` = `sc`.`category_id`))) join `academic_term` `t` on((`t`.`term_id` = `c`.`term_id`))) where (`c`.`status` = 'open') */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_reviewer_assignments`
--

/*!50001 DROP VIEW IF EXISTS `v_reviewer_assignments`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_reviewer_assignments` AS select `ra`.`assignment_id` AS `assignment_id`,`ra`.`application_id` AS `application_id`,`s`.`full_name` AS `student_name`,`d`.`dept_name` AS `student_dept`,`sc`.`scholarship_name` AS `scholarship_name`,`a`.`cycle_id` AS `cycle_id`,`c`.`deadline` AS `deadline`,`ra`.`assigned_at` AS `assigned_at`,`ra`.`due_date` AS `due_date`,`ra`.`status` AS `assignment_status`,`ra`.`conflict_flag` AS `conflict_flag`,`r`.`review_id` AS `review_id`,`r`.`recommendation` AS `recommendation`,`r`.`submitted_at` AS `review_submitted_at` from ((((((`review_assignment` `ra` join `application` `a` on((`a`.`application_id` = `ra`.`application_id`))) join `student` `s` on((`s`.`student_id` = `a`.`student_id`))) join `department` `d` on((`d`.`dept_id` = `s`.`dept_id`))) join `scholarship_cycle` `c` on((`c`.`cycle_id` = `a`.`cycle_id`))) join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) left join `review` `r` on((`r`.`assignment_id` = `ra`.`assignment_id`))) where (`ra`.`reviewer_id` = (select `acc`.`reviewer_id` from `app_account` `acc` where ((`acc`.`db_username` = substring_index(user(),'@',1)) and (`acc`.`role_name` = 'reviewer') and (`acc`.`is_active` = true)))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_reviewer_scores`
--

/*!50001 DROP VIEW IF EXISTS `v_reviewer_scores`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_reviewer_scores` AS select `rs`.`review_id` AS `review_id`,`ra`.`assignment_id` AS `assignment_id`,`ra`.`application_id` AS `application_id`,`rs`.`criterion_id` AS `criterion_id`,`cc`.`criterion_name` AS `criterion_name`,`cc`.`weight` AS `weight`,`cc`.`max_score` AS `max_score`,`rs`.`score` AS `score` from (((`review_score` `rs` join `review` `r` on((`r`.`review_id` = `rs`.`review_id`))) join `review_assignment` `ra` on((`ra`.`assignment_id` = `r`.`assignment_id`))) join `cycle_criterion` `cc` on((`cc`.`criterion_id` = `rs`.`criterion_id`))) where (`ra`.`reviewer_id` = (select `acc`.`reviewer_id` from `app_account` `acc` where ((`acc`.`db_username` = substring_index(user(),'@',1)) and (`acc`.`role_name` = 'reviewer') and (`acc`.`is_active` = true)))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_student_gpa`
--

/*!50001 DROP VIEW IF EXISTS `v_student_gpa`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_student_gpa` AS select `s`.`student_id` AS `student_id`,`s`.`full_name` AS `full_name`,`s`.`dept_id` AS `dept_id`,`s`.`status` AS `status`,`fn_cumulative_gpa`(`s`.`student_id`) AS `cgpa`,`fn_earned_credits`(`s`.`student_id`) AS `credits_earned` from `student` `s` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_student_own_applications`
--

/*!50001 DROP VIEW IF EXISTS `v_student_own_applications`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_student_own_applications` AS select `a`.`application_id` AS `application_id`,`a`.`student_id` AS `student_id`,`a`.`cycle_id` AS `cycle_id`,`sc`.`scholarship_name` AS `scholarship_name`,`t`.`term_name` AS `term_name`,`a`.`statement` AS `statement`,`a`.`family_income` AS `family_income`,`a`.`status` AS `status`,`a`.`submitted_at` AS `submitted_at` from (((`application` `a` join `scholarship_cycle` `c` on((`c`.`cycle_id` = `a`.`cycle_id`))) join `scholarship` `sc` on((`sc`.`scholarship_id` = `c`.`scholarship_id`))) join `academic_term` `t` on((`t`.`term_id` = `c`.`term_id`))) where (`a`.`student_id` = (select `acc`.`student_id` from `app_account` `acc` where ((`acc`.`db_username` = substring_index(user(),'@',1)) and (`acc`.`role_name` = 'student') and (`acc`.`is_active` = true)))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_student_own_documents`
--

/*!50001 DROP VIEW IF EXISTS `v_student_own_documents`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_student_own_documents` AS select `ad`.`doc_id` AS `doc_id`,`ad`.`application_id` AS `application_id`,`ad`.`doc_type` AS `doc_type`,`ad`.`file_ref` AS `file_ref`,`ad`.`uploaded_at` AS `uploaded_at`,`ad`.`verification_status` AS `verification_status`,`ad`.`verified_at` AS `verified_at` from (`application_document` `ad` join `application` `a` on((`a`.`application_id` = `ad`.`application_id`))) where (`a`.`student_id` = (select `acc`.`student_id` from `app_account` `acc` where ((`acc`.`db_username` = substring_index(user(),'@',1)) and (`acc`.`role_name` = 'student') and (`acc`.`is_active` = true)))) */;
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

-- Dump completed on 2026-12-22 19:21:27

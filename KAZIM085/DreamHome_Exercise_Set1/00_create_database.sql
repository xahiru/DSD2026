-- =====================================================================
-- DreamHome - Exercise Set 1 (Basic INSERT Operations)
-- Student : HONARJO Mohammad Kazim   ID: 20243120085   Folder: KAZIM085
-- File 00 : Create the DreamHome database
-- =====================================================================

-- Start clean so the script can be run again at any time
DROP DATABASE IF EXISTS DreamHome;

CREATE DATABASE DreamHome
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

-- Every following file works inside this database
USE DreamHome;

SHOW DATABASES;

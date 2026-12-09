-- 1. Create the Database
CREATE DATABASE IF NOT EXISTS hospital_db;
USE hospital_db;

-- 2. Create the Patient Table
CREATE TABLE Patient (
    PatientID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    DateOfBirth DATE,
    Gender VARCHAR(10),
    Phone VARCHAR(15)
);

-- 3. Create the Doctor Table
CREATE TABLE Doctor (
    DoctorID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Specialty VARCHAR(100),
    Phone VARCHAR(15)
);

-- 4. Create the Test_Examination Table (The Log)
-- This table links Patients and Doctors to specific tests.
CREATE TABLE Test_Examination (
    TestID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL,
    DoctorID INT NOT NULL,
    TestName VARCHAR(100) NOT NULL,
    TestDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    Result TEXT,
    
    -- Establishing the Foreign Key Relationships
    CONSTRAINT fk_patient_test FOREIGN KEY (PatientID) 
        REFERENCES Patient(PatientID) ON DELETE CASCADE,
    CONSTRAINT fk_doctor_test FOREIGN KEY (DoctorID) 
        REFERENCES Doctor(DoctorID) ON DELETE CASCADE
);
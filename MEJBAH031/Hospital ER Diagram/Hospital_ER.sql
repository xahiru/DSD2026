-- Hospital database : patients, doctors and the log of tests / examinations
-- MySQL 8.0

CREATE DATABASE IF NOT EXISTS HospitalDB;
USE HospitalDB;

CREATE TABLE Department (
    DeptID   VARCHAR(10)  NOT NULL,
    DeptName VARCHAR(50)  NOT NULL,
    Location VARCHAR(60),
    Phone    VARCHAR(20),
    PRIMARY KEY (DeptID),
    UNIQUE KEY uq_dept_name (DeptName)
) ENGINE=InnoDB;

CREATE TABLE Doctor (
    DoctorID       VARCHAR(10) NOT NULL,
    FirstName      VARCHAR(50) NOT NULL,
    LastName       VARCHAR(50) NOT NULL,
    Specialization VARCHAR(60),
    Phone          VARCHAR(20),
    Email          VARCHAR(80),
    HireDate       DATE,
    DeptID         VARCHAR(10),
    PRIMARY KEY (DoctorID),
    CONSTRAINT fk_doctor_dept FOREIGN KEY (DeptID)
        REFERENCES Department (DeptID)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE Patient (
    PatientID  VARCHAR(10)  NOT NULL,
    FirstName  VARCHAR(50)  NOT NULL,
    LastName   VARCHAR(50)  NOT NULL,
    Gender     CHAR(1),
    DOB        DATE,
    Phone      VARCHAR(20),
    Address    VARCHAR(120),
    BloodGroup VARCHAR(5),
    PRIMARY KEY (PatientID)
) ENGINE=InnoDB;

CREATE TABLE Examination (
    ExamID    INT NOT NULL AUTO_INCREMENT,
    PatientID VARCHAR(10) NOT NULL,
    DoctorID  VARCHAR(10) NOT NULL,
    ExamDate  DATETIME NOT NULL,
    Diagnosis VARCHAR(150),
    Notes     VARCHAR(200),
    PRIMARY KEY (ExamID),
    CONSTRAINT fk_exam_patient FOREIGN KEY (PatientID)
        REFERENCES Patient (PatientID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_exam_doctor FOREIGN KEY (DoctorID)
        REFERENCES Doctor (DoctorID)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Test (
    TestID      VARCHAR(10) NOT NULL,
    TestName    VARCHAR(60) NOT NULL,
    Category    VARCHAR(40),
    Cost        DECIMAL(8,2) DEFAULT 0.00,
    NormalRange VARCHAR(50),
    PRIMARY KEY (TestID)
) ENGINE=InnoDB;

-- one row = one test/examination performed for one examination of one patient
CREATE TABLE TestLog (
    LogID    INT NOT NULL AUTO_INCREMENT,
    ExamID   INT NOT NULL,
    TestID   VARCHAR(10) NOT NULL,
    TestDate DATETIME NOT NULL,
    Result   VARCHAR(150),
    Status   VARCHAR(20) DEFAULT 'Pending',
    PRIMARY KEY (LogID),
    CONSTRAINT fk_log_exam FOREIGN KEY (ExamID)
        REFERENCES Examination (ExamID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_log_test FOREIGN KEY (TestID)
        REFERENCES Test (TestID)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- quick sample data so the diagram can be tested
INSERT INTO Department VALUES
 ('D01', 'Cardiology', 'Block A', '0888-1001'),
 ('D02', 'Radiology',  'Block B', '0888-1002');

INSERT INTO Doctor (DoctorID, FirstName, LastName, Specialization, Phone, Email, HireDate, DeptID)
VALUES ('DR01', 'Alan', 'Reed', 'Cardiologist', '0771-2001', 'a.reed@hospital.com', '2015-03-01', 'D01');

INSERT INTO Patient VALUES
 ('P001', 'Mia', 'Chen', 'F', '1992-07-14', '0772-3001', 'Kunming', 'A+');

INSERT INTO Test VALUES
 ('T01', 'Blood Test', 'Laboratory', 25.00, '4.0-10.0 x10^9/L'),
 ('T02', 'X-Ray', 'Imaging', 60.00, 'Chest clear');

INSERT INTO Examination (PatientID, DoctorID, ExamDate, Diagnosis, Notes)
VALUES ('P001', 'DR01', '2026-11-20 09:30:00', 'Chest pain', 'Fasting before blood test');

INSERT INTO TestLog (ExamID, TestID, TestDate, Result, Status)
VALUES (1, 'T01', '2026-11-20 09:45:00', '7.2', 'Completed'),
       (1, 'T02', '2026-11-20 10:10:00', NULL, 'Pending');
-- Hospital database
-- Run once in a new database.
CREATE DATABASE hospital_exercise;
USE hospital_exercise;

CREATE TABLE Patient (
    PatientID INT PRIMARY KEY,
    PatientName VARCHAR(80) NOT NULL,
    DateOfBirth DATE
);

CREATE TABLE Doctor (
    DoctorID INT PRIMARY KEY,
    DoctorName VARCHAR(80) NOT NULL,
    Specialty VARCHAR(60)
);

-- A patient can have many doctors.
-- A doctor can have many patients.
CREATE TABLE PatientDoctor (
    PatientID INT,
    DoctorID INT,
    PRIMARY KEY (PatientID, DoctorID),
    FOREIGN KEY (PatientID) REFERENCES Patient(PatientID),
    FOREIGN KEY (DoctorID) REFERENCES Doctor(DoctorID)
);

-- Type can be Test or Examination.
CREATE TABLE MedicalCheck (
    CheckID INT PRIMARY KEY,
    CheckName VARCHAR(80) NOT NULL,
    CheckType VARCHAR(15) NOT NULL,
    CHECK (CheckType IN ('Test', 'Examination'))
);

-- Each row is one completed check.
-- Assumption: one doctor records each check for their patient.
CREATE TABLE CheckLog (
    LogID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL,
    DoctorID INT NOT NULL,
    CheckID INT NOT NULL,
    CheckDate DATETIME NOT NULL,
    Result TEXT,
    FOREIGN KEY (PatientID, DoctorID)
        REFERENCES PatientDoctor(PatientID, DoctorID),
    FOREIGN KEY (CheckID) REFERENCES MedicalCheck(CheckID)
);

INSERT INTO Patient VALUES
    (1, 'Ali', '2000-05-10'),
    (2, 'Sara', '1998-08-20');

INSERT INTO Doctor VALUES
    (1, 'Dr. Lee', 'General Medicine'),
    (2, 'Dr. Khan', 'Cardiology');

INSERT INTO PatientDoctor VALUES (1, 1), (1, 2), (2, 1);

INSERT INTO MedicalCheck VALUES
    (1, 'Blood Test', 'Test'),
    (2, 'Physical Exam', 'Examination');

INSERT INTO CheckLog
    (PatientID, DoctorID, CheckID, CheckDate, Result)
VALUES
    (1, 1, 1, '2026-12-01 09:00:00', 'Normal'),
    (1, 1, 1, '2026-12-03 09:00:00', 'Normal'),
    (1, 2, 2, '2026-12-03 10:00:00', 'Good'),
    (2, 1, 2, '2026-12-03 11:00:00', 'Good');

-- Show each patient's test and exam log.
SELECT p.PatientName, d.DoctorName, c.CheckName,
       c.CheckType, l.CheckDate, l.Result
FROM CheckLog AS l
JOIN Patient AS p ON p.PatientID = l.PatientID
JOIN Doctor AS d ON d.DoctorID = l.DoctorID
JOIN MedicalCheck AS c ON c.CheckID = l.CheckID
ORDER BY p.PatientID, l.CheckDate, l.LogID;

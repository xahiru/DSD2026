


CREATE DATABASE HospitalDB;

USE HospitalDB;


CREATE TABLE Doctor (
    DoctorID INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    Specialization VARCHAR(100) NOT NULL
);


CREATE TABLE Patient (
    PatientID INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    DateOfBirth DATE NOT NULL,
    Phone VARCHAR(20),

    DoctorID INT NOT NULL,

    CONSTRAINT fk_patient_doctor
        FOREIGN KEY (DoctorID)
        REFERENCES Doctor(DoctorID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);


CREATE TABLE Test_Log (
    TestID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL,
    TestType VARCHAR(100) NOT NULL,
    TestDate DATE NOT NULL,
    Result TEXT,

    CONSTRAINT fk_test_patient
        FOREIGN KEY (PatientID)
        REFERENCES Patient(PatientID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);


INSERT INTO Doctor (Name, Specialization)
VALUES
('John Smith', 'Cardiology'),
('Sarah Johnson', 'Neurology'),
('David Brown', 'Pediatrics');

INSERT INTO Patient (Name, DateOfBirth, Phone, DoctorID)
VALUES
('Ahmed Ali', '2000-05-15', '0612345678', 1),
('Mohamed Karim', '1998-10-20', '0623456789', 1),
('Youssef Omar', '2002-03-12', '0634567890', 2);

INSERT INTO Test_Log (PatientID, TestType, TestDate, Result)
VALUES
(1, 'Blood Test', '2026-12-01', 'Normal'),
(1, 'ECG', '2026-12-02', 'Regular heartbeat'),
(2, 'Blood Test', '2026-12-03', 'Low iron'),
(3, 'MRI', '2026-12-04', 'No abnormalities');



SELECT * FROM Doctor;
SELECT * FROM Patient;
SELECT * FROM Test_Log;

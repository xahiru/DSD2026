-- Hospital E-R design
-- Entities: Patient, Doctor
-- Relationship: Attends (M:N) - a patient can be attended by many doctors,
--               a doctor attends many patients
-- Weak entity: TestLog - the log of tests and examinations of each patient
--              (identified by patient + log number), each entry performed/ordered by a doctor

DROP DATABASE IF EXISTS Hospital;
CREATE DATABASE Hospital;
USE Hospital;

CREATE TABLE Doctor (
    doctor_id       VARCHAR(6)   PRIMARY KEY,
    first_name      VARCHAR(30)  NOT NULL,
    last_name       VARCHAR(30)  NOT NULL,
    specialization  VARCHAR(40),
    phone           VARCHAR(20)
);

CREATE TABLE Patient (
    patient_id      VARCHAR(6)   PRIMARY KEY,
    first_name      VARCHAR(30)  NOT NULL,
    last_name       VARCHAR(30)  NOT NULL,
    date_of_birth   DATE,
    gender          ENUM('M','F','Other'),
    address         VARCHAR(100),
    phone           VARCHAR(20)
);

-- Relationship set: Attends (many-to-many between Patient and Doctor)
CREATE TABLE Attends (
    patient_id      VARCHAR(6)   NOT NULL,
    doctor_id       VARCHAR(6)   NOT NULL,
    start_date      DATE,
    PRIMARY KEY (patient_id, doctor_id),
    FOREIGN KEY (patient_id) REFERENCES Patient(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id)  REFERENCES Doctor(doctor_id)   ON DELETE CASCADE
);

-- Weak entity set: TestLog (log of tests and examinations for each patient)
CREATE TABLE TestLog (
    patient_id      VARCHAR(6)   NOT NULL,
    log_no          INT          NOT NULL,          -- partial key
    test_name       VARCHAR(50)  NOT NULL,
    test_type       ENUM('Test','Examination') NOT NULL,
    test_date       DATE         NOT NULL,
    test_time       TIME,
    result          VARCHAR(200),
    doctor_id       VARCHAR(6),                     -- doctor who conducted it
    PRIMARY KEY (patient_id, log_no),
    FOREIGN KEY (patient_id) REFERENCES Patient(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id)  REFERENCES Doctor(doctor_id)   ON DELETE SET NULL
);

-- Sample data
INSERT INTO Doctor VALUES
    ('D001', 'Alice', 'Wong',   'Cardiology',  '555-0101'),
    ('D002', 'Brian', 'Kumar',  'Radiology',   '555-0102'),
    ('D003', 'Chen',  'Li',     'General',     '555-0103');

INSERT INTO Patient VALUES
    ('P001', 'Rahim',  'Ahmed', '1990-04-12', 'M', 'Dhaka',   '555-1001'),
    ('P002', 'Maria',  'Lopez', '1985-09-30', 'F', 'Kunming', '555-1002');

INSERT INTO Attends VALUES
    ('P001', 'D001', '2026-11-01'),
    ('P001', 'D003', '2026-11-03'),
    ('P002', 'D002', '2026-11-10');

INSERT INTO TestLog VALUES
    ('P001', 1, 'ECG',            'Test',        '2026-11-01', '09:30', 'Normal sinus rhythm', 'D001'),
    ('P001', 2, 'Physical exam',  'Examination', '2026-11-03', '11:00', 'BP slightly high',    'D003'),
    ('P002', 1, 'Chest X-ray',    'Test',        '2026-11-10', '14:15', 'Clear',               'D002');

SELECT * FROM TestLog;

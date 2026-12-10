-- Hospital E-R model  |  Student: NEHAL_20243120040
-- Patients, medical doctors, and a log of tests/examinations per patient.

CREATE SCHEMA IF NOT EXISTS Hospital;
USE Hospital;

CREATE TABLE Doctor (
  doctorID        VARCHAR(10)  NOT NULL,
  fName           VARCHAR(30)  NOT NULL,
  lName           VARCHAR(30)  NOT NULL,
  specialization  VARCHAR(50)  NOT NULL,
  phone           VARCHAR(20)  NULL,
  PRIMARY KEY (doctorID)
);

CREATE TABLE Patient (
  patientID   VARCHAR(10)  NOT NULL,
  fName       VARCHAR(30)  NOT NULL,
  lName       VARCHAR(30)  NOT NULL,
  DOB         DATE         NOT NULL,
  gender      CHAR(1)      NULL,
  address     VARCHAR(100) NULL,
  phone       VARCHAR(20)  NULL,
  PRIMARY KEY (patientID)
);

CREATE TABLE Treats (
  doctorID      VARCHAR(10)  NOT NULL,
  patientID     VARCHAR(10)  NOT NULL,
  assignedDate  DATE         NOT NULL,
  PRIMARY KEY (doctorID, patientID),
  CONSTRAINT fk_treats_doctor  FOREIGN KEY (doctorID)  REFERENCES Doctor (doctorID),
  CONSTRAINT fk_treats_patient FOREIGN KEY (patientID) REFERENCES Patient (patientID)
);

CREATE TABLE TestLog (
  patientID   VARCHAR(10)  NOT NULL,
  testNo      INT          NOT NULL,
  testName    VARCHAR(60)  NOT NULL,
  testType    ENUM('Test','Examination') NOT NULL,
  testDate    DATE         NOT NULL,
  testTime    TIME         NULL,
  result      VARCHAR(255) NULL,
  doctorID    VARCHAR(10)  NOT NULL,
  PRIMARY KEY (patientID, testNo),
  CONSTRAINT fk_log_patient FOREIGN KEY (patientID) REFERENCES Patient (patientID) ON DELETE CASCADE,
  CONSTRAINT fk_log_doctor  FOREIGN KEY (doctorID)  REFERENCES Doctor (doctorID)
);

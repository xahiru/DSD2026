-- Hospital database schema (MySQL 8.0)
-- ANSARI MOHAMMAD ESA | 20243120082
-- Re-runnable: it drops and recreates hospital_db only.

DROP DATABASE IF EXISTS hospital_db;
CREATE DATABASE hospital_db CHARACTER SET utf8mb4;
USE hospital_db;

CREATE TABLE patient (
    patient_id    INT NOT NULL AUTO_INCREMENT,
    first_name    VARCHAR(50) NOT NULL,
    last_name     VARCHAR(50) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender        ENUM('Female','Male','Other') NOT NULL,
    phone         VARCHAR(20),
    address       VARCHAR(200),
    PRIMARY KEY (patient_id)
) ENGINE=InnoDB;

CREATE TABLE doctor (
    doctor_id      INT NOT NULL AUTO_INCREMENT,
    license_no     VARCHAR(30) NOT NULL,
    first_name     VARCHAR(50) NOT NULL,
    last_name      VARCHAR(50) NOT NULL,
    specialization VARCHAR(80) NOT NULL,
    phone          VARCHAR(20),
    email          VARCHAR(100),
    PRIMARY KEY (doctor_id),
    CONSTRAINT uq_doctor_license UNIQUE (license_no),
    CONSTRAINT uq_doctor_email UNIQUE (email)
) ENGINE=InnoDB;

CREATE TABLE test_type (
    test_type_id INT NOT NULL AUTO_INCREMENT,
    type_name    VARCHAR(80) NOT NULL,
    category     ENUM('Test','Examination') NOT NULL,
    description  VARCHAR(255),
    PRIMARY KEY (test_type_id),
    CONSTRAINT uq_test_type_name UNIQUE (type_name)
) ENGINE=InnoDB;

-- Weak entity: log_no is unique only within one patient.
CREATE TABLE patient_test_log (
    patient_id   INT NOT NULL,
    log_no       INT NOT NULL,
    test_type_id INT NOT NULL,
    doctor_id    INT NOT NULL,
    performed_at DATETIME NOT NULL,
    result       VARCHAR(255),
    notes        TEXT,
    PRIMARY KEY (patient_id, log_no),
    CONSTRAINT chk_log_no CHECK (log_no > 0),
    CONSTRAINT fk_log_patient FOREIGN KEY (patient_id)
        REFERENCES patient (patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_log_test_type FOREIGN KEY (test_type_id)
        REFERENCES test_type (test_type_id) ON DELETE RESTRICT,
    CONSTRAINT fk_log_doctor FOREIGN KEY (doctor_id)
        REFERENCES doctor (doctor_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Resolves the many-to-many "doctor treats patient".
CREATE TABLE patient_doctor (
    patient_id INT NOT NULL,
    doctor_id  INT NOT NULL,
    start_date DATE NOT NULL,
    end_date   DATE,
    PRIMARY KEY (patient_id, doctor_id, start_date),
    CONSTRAINT chk_care_dates CHECK (end_date IS NULL OR end_date >= start_date),
    CONSTRAINT fk_care_patient FOREIGN KEY (patient_id)
        REFERENCES patient (patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_care_doctor FOREIGN KEY (doctor_id)
        REFERENCES doctor (doctor_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

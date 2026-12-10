DROP DATABASE IF EXISTS hospital;
CREATE DATABASE hospital;
USE hospital;

CREATE TABLE patient (
    patient_id   INT AUTO_INCREMENT PRIMARY KEY,
    name         VARCHAR(100) NOT NULL,
    gender       ENUM('M','F') NOT NULL,
    birth_date   DATE,
    phone        VARCHAR(20),
    address      VARCHAR(200)
);

CREATE TABLE doctor (
    doctor_id      INT AUTO_INCREMENT PRIMARY KEY,
    name           VARCHAR(100) NOT NULL,
    specialization VARCHAR(100),
    phone          VARCHAR(20)
);

CREATE TABLE test (
    test_id     INT AUTO_INCREMENT PRIMARY KEY,
    test_name   VARCHAR(100) NOT NULL,
    description VARCHAR(255)
);

CREATE TABLE treats (
    doctor_id  INT NOT NULL,
    patient_id INT NOT NULL,
    start_date DATE,
    PRIMARY KEY (doctor_id, patient_id),
    FOREIGN KEY (doctor_id)  REFERENCES doctor(doctor_id),
    FOREIGN KEY (patient_id) REFERENCES patient(patient_id)
);

CREATE TABLE test_log (
    patient_id INT NOT NULL,
    log_no     INT NOT NULL,
    test_id    INT NOT NULL,
    doctor_id  INT,
    test_date  DATETIME NOT NULL,
    result     VARCHAR(255),
    notes      VARCHAR(255),
    PRIMARY KEY (patient_id, log_no),
    FOREIGN KEY (patient_id) REFERENCES patient(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (test_id)    REFERENCES test(test_id),
    FOREIGN KEY (doctor_id)  REFERENCES doctor(doctor_id)
);

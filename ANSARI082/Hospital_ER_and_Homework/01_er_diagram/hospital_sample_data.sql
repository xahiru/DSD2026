-- Sample data (all invented) and a patient-log query. Run after hospital_schema.sql.
-- ANSARI MOHAMMAD ESA | 20243120082
USE hospital_db;

INSERT INTO patient (patient_id, first_name, last_name, date_of_birth, gender, phone, address) VALUES
 (1,'Li','Wei','1995-04-12','Male','000-0001','Sample Road 1'),
 (2,'Amina','Karim','2001-09-30','Female','000-0002','Sample Road 2'),
 (3,'Chen','Yu','1978-01-05','Female',NULL,NULL);

INSERT INTO doctor (doctor_id, license_no, first_name, last_name, specialization, phone, email) VALUES
 (1,'DEMO-D001','Wang','Fang','General Medicine','000-1001','wang.fang@example.com'),
 (2,'DEMO-D002','Omar','Said','Cardiology','000-1002','omar.said@example.com');

INSERT INTO test_type (test_type_id, type_name, category, description) VALUES
 (1,'Complete blood count','Test','Blood sample analysis'),
 (2,'Electrocardiogram','Test','Heart electrical activity'),
 (3,'Physical examination','Examination','General check by a doctor');

INSERT INTO patient_doctor (patient_id, doctor_id, start_date, end_date) VALUES
 (1,1,'2026-10-01',NULL),
 (1,2,'2026-11-03',NULL),
 (2,1,'2026-09-15','2026-10-15');

INSERT INTO patient_test_log (patient_id, log_no, test_type_id, doctor_id, performed_at, result, notes) VALUES
 (1,1,3,1,'2026-10-01 09:00:00','Normal',NULL),
 (1,2,1,1,'2026-10-01 10:30:00','Within normal range',NULL),
 (1,3,2,2,'2026-11-03 14:00:00',NULL,'Result pending'),
 (2,1,3,1,'2026-09-15 11:00:00','Mild fever','Review in one week');

-- Full log of patient 1, oldest first
SELECT l.log_no, l.performed_at, t.category, t.type_name,
       CONCAT(d.first_name,' ',d.last_name) AS doctor, l.result, l.notes
FROM patient_test_log AS l
JOIN test_type AS t ON t.test_type_id = l.test_type_id
JOIN doctor    AS d ON d.doctor_id    = l.doctor_id
WHERE l.patient_id = 1
ORDER BY l.performed_at;

INSERT INTO public.patient (patient_id, name, gender, date_of_birth, adress) VALUES
(1, 'Alice Martin', 'Female', '1990-05-14', '12 Main Street'),
(2, 'John Kabongo', 'Male',   '1985-11-02', '45 River Road'),
(3, 'Mary Chen',     'Female', '2001-03-27', '8 Lake Avenue');

INSERT INTO public.doctor (doctor_id, name, specialization, phone) VALUES
(1, 'Dr. Smith',  'Cardiology', '+1-555-0101'),
(2, 'Dr. Mbuyi',  'Neurology',  '+1-555-0102'),
(3, 'Dr. Wang',   'General',    '+1-555-0103');

INSERT INTO public.logs (log_id, test_name, test_date, examination, result, patient_id, doctor_id) VALUES
(1, 'Blood test',  '2026-11-01', 'Routine checkup',   'Normal',          1, 3),
(2, 'ECG',         '2026-11-03', 'Heart examination', 'Slight arrhythmia', 2, 1),
(3, 'MRI',         '2026-11-10', 'Head scan',         'No abnormality',  3, 2),
(4, 'X-ray',       '2026-11-12', 'Chest examination', 'Clear',           1, 3);
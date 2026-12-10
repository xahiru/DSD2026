SELECT l.log_id, p.name AS patient, d.name AS doctor,
       l.test_name, l.test_date, l.result
FROM public.logs l
JOIN public.patient p ON p.patient_id = l.patient_id
JOIN public.doctor  d ON d.doctor_id  = l.doctor_id
ORDER BY l.log_id;
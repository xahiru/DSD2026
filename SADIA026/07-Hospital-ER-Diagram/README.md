# Hospital E-R Diagram (MySQL Workbench)

Exercise: construct an E-R diagram for a hospital with a set of patients and a set of medical doctors, and associate with each patient a log of the tests and examinations conducted.

- `hospital_er.mwb` – MySQL Workbench model with the EER diagram
- `hospital_er.png` – diagram exported from Workbench
- `hospital_er.sql` – script that creates the `Hospital` database

![Hospital E-R diagram](hospital_er.png)

## Design
- **Patient** and **Doctor** – entity sets
- **Attends** – many-to-many relationship between patients and doctors
- **TestLog** – weak entity owned by Patient (key: patient_id + log_no) recording each test/examination: name, type, date, time, result, and the doctor who conducted it

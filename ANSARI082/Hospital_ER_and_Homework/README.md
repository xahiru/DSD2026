# Hospital E-R Diagram

**Student:** ANSARI MOHAMMAD ESA | **ID:** 20243120082 | **Course:** Database | **University:** YNU
**DBMS:** MySQL 8.0 (MySQL Workbench 8.0 CE)

## Task
Construct an E-R diagram for a hospital with a set of patients and a set of medical doctors. Associate with each patient a log of the various tests and examinations conducted.

## Diagram
![Hospital E-R diagram](01_er_diagram/exports/hospital_er.png)

Notation: crow's foot. Solid line = identifying relationship, dashed line = non-identifying. Every parent side is mandatory (exactly one); every child side is zero or many.

## Files
| File | Purpose |
|---|---|
| `01_er_diagram/hospital_er.mwb` | MySQL Workbench model (editable) |
| `01_er_diagram/exports/hospital_er.png`, `.pdf` | Exported diagram |
| `01_er_diagram/assumptions.md` | Entities, keys, cardinalities, assumptions |
| `01_er_diagram/hospital_schema.sql` | Creates `hospital_db` (5 tables) |
| `01_er_diagram/hospital_sample_data.sql` | Invented sample data and a patient-log query |

## How to run
In MySQL Workbench: open `hospital_schema.sql`, run it (Ctrl+Shift+Enter), then open and run `hospital_sample_data.sql`. The final query lists the full test and examination log of patient 1 (3 rows).

## Design in one line
`patient` and `doctor` are linked many-to-many through `patient_doctor`; each patient has a log, `patient_test_log` (weak entity, key `patient_id` + `log_no`), whose entries refer to one doctor and one `test_type`.

# Hospital E-R: assumptions and design notes

**Student:** ANSARI MOHAMMAD ESA | **ID:** 20243120082 | **Course:** Database | **University:** YNU

## Requirement
Construct an E-R diagram for a hospital with a set of patients and a set of medical doctors. Associate with each patient a log of the various tests and examinations conducted.

## Entities, keys and attributes
PK = primary key, FK = foreign key, UQ = unique.

| Entity | Attributes |
|---|---|
| patient | **patient_id** (PK), first_name, last_name, date_of_birth, gender, phone, address |
| doctor | **doctor_id** (PK), license_no (UQ), first_name, last_name, specialization, phone, email (UQ) |
| test_type | **test_type_id** (PK), type_name (UQ), category (Test or Examination), description |
| patient_test_log (weak entity) | **patient_id** (PK, FK), **log_no** (PK), test_type_id (FK), doctor_id (FK), performed_at, result, notes |
| patient_doctor (resolves many-to-many) | **patient_id** (PK, FK), **doctor_id** (PK, FK), **start_date** (PK), end_date |

## Relationships and cardinalities

| Relationship | Cardinality | Meaning |
|---|---|---|
| patient has log entries | 1 to 0..N, identifying | An entry belongs to exactly one patient |
| doctor conducts log entries | 1 to 0..N | Each entry has one responsible doctor |
| test_type classifies log entries | 1 to 0..N | Each entry is one kind of test or examination |
| doctor treats patient | M to N | Stored in patient_doctor with its dates |

## Assumptions
1. A patient may be registered before any doctor is assigned or any test is done.
2. A patient can be treated by several doctors, and a doctor treats many patients.
3. The same doctor can be assigned to a patient again later, so start_date is part of the key. An empty end_date means the care is ongoing.
4. log_no numbers the entries of one patient (1, 2, 3, ...). It identifies an entry only together with patient_id.
5. The same test can be repeated for a patient; each time is a new log entry.
6. Each log entry has one responsible doctor, who need not be one of the patient's assigned doctors.
7. result may be empty until it is available.
8. Medical history is kept: a patient, doctor or test type that is referenced cannot be deleted.

## Design notes
- Test details are stored once in test_type, so names and categories are not repeated in every log entry.
- Age is not stored because it can be calculated from date_of_birth.

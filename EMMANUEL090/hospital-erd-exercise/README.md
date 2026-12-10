# Hospital ERD Exercise

This exercise designs a small hospital database for:

- patients
- doctors
- tests and examinations recorded in a log

A patient can have many log entries, and a doctor can be associated with many log entries. The `logs` table connects each test to one patient and one doctor.

## Folder files

| File | Purpose |
|---|---|
| `01_erd-model.png` | Final hospital ERD displayed in pgAdmin |
| `02_hospital_tables_from_erd.sql` | SQL generated from the ERD tool |
| `03_sample_data.sql` | Inserts sample patients, doctors, and log entries |
| `04_querry.sql` | Joins the three tables and displays the records |
| `assets/asset1.png` | pgAdmin table diagram |
| `assets/asset2.png` | Running the generated table script |
| `assets/asset3.png` | Running the sample data script |
| `assets/asset4.png` | Query result showing patients and doctors |

## Requirements

- PostgreSQL
- pgAdmin or the `psql` command-line tool

## 1. Create or open a database

In pgAdmin, connect to the PostgreSQL server and create a database for the exercise. Then right-click the database and select **Query Tool**.

Make sure the Query Tool tab is connected to the database you want to use.

## 2. Create the ERD

Open the **ERD Tool** from pgAdmin. Add three tables:

- `patient`
- `doctor`
- `logs`

The structure in this exercise is:

### Patient

| Column | Type | Constraint |
|---|---|---|
| `patient_id` | `bigint` | Primary key |
| `name` | `text` | Not null |
| `gender` | `text` | Not null |
| `date_of_birth` | `date` | Not null |
| `adress` | `text` | Not null |

### Doctor

| Column | Type | Constraint |
|---|---|---|
| `doctor_id` | `bigint` | Primary key |
| `name` | `text` | Not null |
| `specialization` | `text` | Optional |
| `phone` | `text` | Optional |

### Logs

| Column | Type | Constraint |
|---|---|---|
| `log_id` | `bigint` | Primary key |
| `test_name` | `text` | Not null |
| `test_date` | `date` | Not null |
| `examination` | `text` | Not null |
| `result` | `text` | Not null |
| `patient_id` | `bigint` | Foreign key to `patient.patient_id` |
| `doctor_id` | `bigint` | Foreign key to `doctor.doctor_id` |

The ERD should show `patient.patient_id` and `doctor.doctor_id` connected to `logs.patient_id` and `logs.doctor_id`.

![Hospital ERD](01_erd-model.png)

The diagram shows one patient on the left and one doctor on the right, with many `logs` records in the center.

## 3. Create the tables from the ERD

Open `02_hospital_tables_from_erd.sql` in the Query Tool or copy its contents into the editor.

The script creates the tables, primary keys, and foreign keys:

```sql
ALTER TABLE public.logs
    ADD CONSTRAINT patient_id FOREIGN KEY (patient_id)
    REFERENCES public.patient (patient_id);

ALTER TABLE public.logs
    ADD CONSTRAINT doctor_id FOREIGN KEY (doctor_id)
    REFERENCES public.doctor (doctor_id);
```

These foreign keys prevent a log record from referring to a patient or doctor that does not exist.

![Generated SQL in pgAdmin](assets/asset2.png)

Click **Execute** or press **F5**. The script creates:

- `public.patient`
- `public.doctor`
- `public.logs`

You can verify them in the pgAdmin browser under:

`Database -> Schemas -> public -> Tables`

![Tables in the pgAdmin diagram](assets/asset1.png)

## 4. Insert sample data

Open `03_sample_data.sql` and run it.

Insert patients first:

```sql
INSERT INTO public.patient
    (patient_id, name, gender, date_of_birth, adress)
VALUES
    (1, 'Alice Martin', 'Female', '1990-05-14', '12 Main Street'),
    (2, 'John Kabongo', 'Male', '1985-11-02', '45 River Road'),
    (3, 'Mary Chen', 'Female', '2001-03-27', '8 Lake Avenue');
```

Insert doctors next:

```sql
INSERT INTO public.doctor
    (doctor_id, name, specialization, phone)
VALUES
    (1, 'Dr. Smith', 'Cardiology', '+1-555-0101'),
    (2, 'Dr. Mbuyi', 'Neurology', '+1-555-0102'),
    (3, 'Dr. Wang', 'General', '+1-555-0103');
```

Insert the test logs last because the foreign keys refer to the patients and doctors already added:

```sql
INSERT INTO public.logs
    (log_id, test_name, test_date, examination, result, patient_id, doctor_id)
VALUES
    (1, 'Blood test', '2026-11-01', 'Routine checkup', 'Normal', 1, 3),
    (2, 'ECG', '2026-11-03', 'Heart examination', 'Slight arrhythmia', 2, 1),
    (3, 'MRI', '2026-11-10', 'Head scan', 'No abnormality', 3, 2),
    (4, 'X-ray', '2026-11-12', 'Chest examination', 'Clear', 1, 3);
```

![Sample INSERT statements](assets/asset3.png)

Click **Execute**. A success message such as `INSERT 0 4` confirms that the log rows were added.

## 5. View the log records

Open `04_querry.sql` and run it:

```sql
SELECT l.log_id,
       p.name AS patient,
       d.name AS doctor,
       l.test_name,
       l.test_date,
       l.result
FROM public.logs l
JOIN public.patient p ON p.patient_id = l.patient_id
JOIN public.doctor d ON d.doctor_id = l.doctor_id
ORDER BY l.log_id;
```

The query uses two `JOIN` operations:

- `logs.patient_id` joins `patient.patient_id`
- `logs.doctor_id` joins `doctor.doctor_id`

The result combines the log ID, patient name, doctor name, test name, date, and result in one table.

![Joined query result](assets/asset4.png)

## Run with psql

After creating and connecting to a PostgreSQL database, run:

```powershell
psql -U postgres -d hospital -f 02_hospital_tables_from_erd.sql
psql -U postgres -d hospital -f 03_sample_data.sql
psql -U postgres -d hospital -f 04_querry.sql
```

## Quick verification

Run each count check:

```sql
SELECT COUNT(*) AS patient_count FROM public.patient;
SELECT COUNT(*) AS doctor_count FROM public.doctor;
SELECT COUNT(*) AS log_count FROM public.logs;
```

The completed exercise should contain:

- 3 patients
- 3 doctors
- 4 log entries
# DreamHome – Exercise Set 1: 

**Student:** HONARJO Mohammad Kazim  **ID:** 20243120085  **Folder:** KAZIM085
**Course:** Database System Design (DSD2026)  **DBMS:** MySQL 8 + MySQL Workbench
**Database:** `DreamHome`

## Files

| File | Exercise | What it does |
|---|---|---|
| `00_create_database.sql` | Setup | Creates the `DreamHome` database |
| `01_ex1_1_insert_single_record.sql` | 1.1 | Creates `Staff`, inserts John Smith (S001) |
| `02_ex1_2_insert_multiple_records.sql` | 1.2 | Inserts 5 staff in one statement |
| `03_ex1_3_insert_with_null.sql` | 1.3 | Inserts staff with a NULL salary |
| `04_ex1_4_different_column_order.sql` | 1.4 | Inserts Jessica Thompson (S008) with columns in a different order |
| `05_ex1_5_insert_select_high_earners.sql` | 1.5 | Creates `HighEarners`, copies staff earning ≥ 35000 with INSERT … SELECT |
| `06_ex1_6_default_values.sql` | 1.6 | Creates `Product` with DEFAULT values, inserts with and without optional columns |
| `07_ex1_7_duplicate_key_prevention.sql` | 1.7 | INSERT IGNORE, INSERT … WHERE NOT EXISTS, ON DUPLICATE KEY UPDATE |
| `08_ex1_8_multi_table_insert.sql` | 1.8 | Creates `Department`, adds a foreign key to `Staff`, inserts related rows |
| `09_ex1_9_conditional_insert.sql` | 1.9 | Inserts only when business rules pass (salary range, department exists, etc.) |
| `10_ex1_10_performance_single_vs_bulk.sql` | 1.10 | Times 2000 single inserts vs one bulk insert |
| `ALL_IN_ONE_DreamHome_Set1.sql` | All | Files 00 → 10 joined into one script |
| `expected_output.txt` | – | Output of a full test run |

## How to run

Open `ALL_IN_ONE_DreamHome_Set1.sql` in MySQL Workbench and click the lightning ⚡ button (Execute all).
Or run the files one by one in number order (00, 01, 02 … 10). Each file depends on the ones before it.
The script starts with `DROP DATABASE IF EXISTS DreamHome`, so it can be run again at any time.

## Tables created

`Staff`, `HighEarners`, `Product`, `Department`, `Applicant`, `PerfTest`, `PerfResult`

## Result of exercise 1.10 (test run)

| Method | Rows | Time |
|---|---|---|
| A) 2000 single INSERTs, each auto-committed | 2000 | ≈ 1640 ms |
| B) 2000 single INSERTs in one transaction | 2000 | ≈ 34 ms |
| C) 1 bulk INSERT … SELECT | 2000 | ≈ 12 ms |

The bulk insert was more than 100 times faster than single inserts, because the statement
is parsed, sent and written to disk once instead of 2000 times.

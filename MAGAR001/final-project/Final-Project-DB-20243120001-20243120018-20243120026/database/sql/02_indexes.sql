-- =====================================================================
-- File    : 02_indexes.sql
-- Purpose : Secondary indexes chosen after the benchmark in
--           experiments/index_bench/run_index_bench.py
--           (before/after numbers: evidence/index_bench_results.md).
--           Only indexes that measurably helped (or cover a hot query)
--           are created; primary keys, unique constraints and the
--           indexes InnoDB creates for foreign keys already exist in
--           01_schema.sql and are NOT repeated here.
-- =====================================================================

USE scholarship_db;

-- Q-type "my applications in a cycle, newest first" and allocation feeds:
-- equality on (cycle_id, status) + range/sort on submitted_at.
CREATE INDEX idx_application_cycle_status_submitted
  ON application (cycle_id, status, submitted_at);

-- Student directory search by name prefix (Q3 / admin lookup):
-- LIKE 'ZHANG%' can use the B-tree range and avoids a filesort.
CREATE INDEX idx_student_full_name
  ON student (full_name);

-- Reviewer workload report (Q5) and "my assignments" access path:
-- covering index for GROUP BY reviewer_id, status.
CREATE INDEX idx_assignment_reviewer_status
  ON review_assignment (reviewer_id, status);

-- NOTE: a covering index on review_score(criterion_id, review_id) was
-- benchmarked too (BQ3) but gave no measurable gain, so it is NOT created.

-- Pending-document report (Q7): filter on status, sort by upload time.
CREATE INDEX idx_document_status_uploaded
  ON application_document (verification_status, uploaded_at);

-- =====================================================================
-- File    : 11_recovery_demo.sql
-- Purpose : Reference runbook for the recovery mechanisms.
--           The automated, executed version is
--           experiments/recovery/run_recovery.py (log: evidence/recovery_demo.log).
--           Run this file for a read-only inspection of the server
--           recovery-related settings.
-- =====================================================================

USE scholarship_db;

-- 1. Server settings related to durability and binary logging ------------
SHOW VARIABLES WHERE Variable_name IN (
  'log_bin', 'binlog_format', 'innodb_flush_log_at_trx_commit',
  'innodb_undo_tablespaces', 'log_bin_trust_function_creators', 'datadir'
);

-- Current binary log file and position (needed for point-in-time recovery)
SHOW MASTER STATUS;

-- 2. What the full backup command looks like (run from the shell) --------
--    mysqldump -u root -p --single-transaction --routines --triggers --events ^
--        --databases scholarship_db > evidence/backup_full.sql

-- 3. What the restore + point-in-time recovery commands look like --------
--    (a) restore the backup
--        mysql -u root -p < evidence/backup_full.sql
--    (b) replay the binary log between the backup position (P0) and the
--        position just before the failure (P1)
--        mysqlbinlog --read-from-remote-server --host=127.0.0.1 --user=root ^
--            --start-position=<P0> --stop-position=<P1> ^
--            --database=scholarship_db <binlog-file> | mysql -u root -p
--
--    Positions P0 / P1 are taken from SHOW MASTER STATUS before the backup
--    and right before the disaster. Uncommitted transactions are never in
--    the binary log; InnoDB rolls them back using the undo log when the
--    client disconnects (experiment R1).

-- 4. Recovery objects already present in the schema ----------------------
SELECT table_name, engine, table_rows
  FROM information_schema.tables
 WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
 ORDER BY table_name;

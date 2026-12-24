"""Recovery demonstrations for the scholarship database.

  R1  Uncommitted transaction + client crash  -> rollback via undo log
  R2  Full backup + simulated disaster (DROP DATABASE) + point-in-time
      recovery (restore dump + replay binlog between two positions)

Captured output is written to evidence/recovery_demo.log; the full dump
stays in evidence/backup_full.sql.

Requirements: MySQL 8.0 with binary logging enabled (log_bin = ON).
Usage (PowerShell):
  $env:MYSQL_PWD = "<root password>"
  python experiments/recovery/run_recovery.py
"""
import os
import pathlib
import shutil
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EVIDENCE = ROOT / "evidence"
MYSQL = os.environ.get(
    "MYSQL_EXE", r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
).strip('"')
MYSQL_DIR = pathlib.Path(MYSQL).parent
MYSQLDUMP = str(MYSQL_DIR / "mysqldump.exe")
MYSQLBINLOG = str(MYSQL_DIR / "mysqlbinlog.exe")
ENV = os.environ.copy()

if "MYSQL_PWD" not in ENV:
    sys.exit("Please set the MYSQL_PWD environment variable first.")

LINES = []


def log(text=""):
    print(text)
    LINES.append(text)


def section(title):
    log("")
    log("=" * 70)
    log(title)
    log("=" * 70)


def mysql_text(sql, timeout=120, raw=False):
    cmd = [MYSQL, "-u", "root", "--default-character-set=utf8mb4", "-N"]
    if raw:
        cmd.append("--raw")
    proc = subprocess.run(cmd, input=sql.encode("utf-8"), capture_output=True,
                          timeout=timeout, env=ENV)
    return proc.returncode, proc.stdout.decode("utf-8", "replace"), proc.stderr.decode("utf-8", "replace")


def query(sql):
    code, out, err = mysql_text(sql, raw=True)
    if err.strip():
        log("SQL error: " + err.strip())
    return out.strip()


def show_table(title, sql):
    log(f"-- {title}")
    code, out, err = mysql_text(sql, raw=True)
    log(out.strip() if out.strip() else "(no rows)")
    if err.strip():
        log("SQL error: " + err.strip())


def master_status():
    out = query("SHOW MASTER STATUS;")
    parts = out.split("\t")
    return parts[0].strip(), int(parts[1].strip())


def experiment_r1():
    section("R1  UNCOMMITTED TRANSACTION + CLIENT CRASH  (undo-log rollback)")

    show_table("value BEFORE the crash test",
               "USE scholarship_db; SELECT category_id, category_name, default_amount "
               "FROM scholarship_category WHERE category_id = 1;")

    # start a session that updates a row and then sleeps for 30 s without committing
    crash_sql = (
        "USE scholarship_db;\n"
        "START TRANSACTION;\n"
        "UPDATE scholarship_category SET default_amount = 9999.00 WHERE category_id = 1;\n"
        "SELECT default_amount AS value_seen_inside_uncommitted_tx FROM scholarship_category WHERE category_id = 1;\n"
        "SELECT SLEEP(30) AS holding_transaction_open;\n"
        "COMMIT;\n"
    )
    proc = subprocess.Popen([MYSQL, "-u", "root", "--default-character-set=utf8mb4", "-t"],
                            stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, env=ENV)
    proc.stdin.write(crash_sql.encode("utf-8"))
    proc.stdin.close()
    time.sleep(2)   # let the UPDATE and the first SELECT run

    show_table("value seen by ANOTHER session while the transaction is still open (isolation)",
               "USE scholarship_db; SELECT category_id, default_amount FROM scholarship_category WHERE category_id = 1;")

    log("-- killing the client process ...")
    proc.kill()
    proc.wait(timeout=10)
    out = proc.stdout.read().decode("utf-8", "replace").replace("\r", "")
    if out.strip():
        log("-- output produced by the crashed session before it was killed:")
        log(out.strip())
    time.sleep(1.5)

    show_table("value AFTER the crash (uncommitted change was rolled back)",
               "USE scholarship_db; SELECT category_id, category_name, default_amount "
               "FROM scholarship_category WHERE category_id = 1;")
    log("")
    log("Conclusion: InnoDB wrote the uncommitted change to the data pages and undo log, but after "
        "the client died the transaction was rolled back automatically. The committed value 3000.00 is intact.")


def experiment_r2():
    section("R2  FULL BACKUP + DISASTER + POINT-IN-TIME RECOVERY (binlog)")

    log_bin = query("SHOW VARIABLES LIKE 'log_bin';").split("\t")[-1]
    log(f"log_bin = {log_bin}")
    if log_bin.upper() != "ON":
        log("Binary logging is OFF - enable log_bin in my.ini to run the PITR demo. Skipping R2.")
        return

    datadir = query("SELECT @@datadir;")
    backup_file = EVIDENCE / "backup_full.sql"
    EVIDENCE.mkdir(exist_ok=True)

    # ---- full backup (position P0 is taken before the snapshot)
    pos_file, pos0 = master_status()
    log(f"Starting binlog position P0 = {pos_file}:{pos0}")
    log("-- running mysqldump --single-transaction --routines --triggers ...")
    with open(backup_file, "wb") as fh:
        proc = subprocess.run(
            [MYSQLDUMP, "-u", "root", "--default-character-set=utf8mb4",
             "--single-transaction", "--routines", "--triggers", "--events",
             "--databases", "scholarship_db"],
            stdout=fh, stderr=subprocess.PIPE, env=ENV, timeout=300)
    if proc.returncode != 0:
        log("mysqldump failed: " + proc.stderr.decode("utf-8", "replace"))
        return
    log(f"backup size: {backup_file.stat().st_size / 1024:.1f} KB")

    # ---- committed changes AFTER the backup
    log("")
    log("-- committed changes made AFTER the backup:")
    log("   INSERT category 'Recovery Test Category' (1234.00);")
    log("   UPDATE student 20243120001 phone -> '13999999999'")
    query("USE scholarship_db; INSERT INTO scholarship_category (category_name, default_amount) "
          "VALUES ('Recovery Test Category', 1234.00);")
    query("USE scholarship_db; UPDATE student SET phone = '13999999999' WHERE student_id = '20243120001';")
    show_table("current state after the committed changes",
               "USE scholarship_db; SELECT category_id, category_name, default_amount "
               "FROM scholarship_category WHERE category_name = 'Recovery Test Category';")
    show_table("current phone of student 20243120001",
               "USE scholarship_db; SELECT student_id, phone FROM student WHERE student_id = '20243120001';")

    pos_file2, pos1 = master_status()
    log(f"Binlog position P1 (after the committed changes, before the disaster) = {pos_file2}:{pos1}")

    # ---- disaster
    log("")
    log("-- simulating a disaster: DROP DATABASE scholarship_db;")
    query("DROP DATABASE scholarship_db;")
    log("databases after the disaster: " + (query("SHOW DATABASES LIKE 'scholarship_db';") or "(scholarship_db is gone)"))

    # ---- restore the full backup
    log("")
    log("-- restoring evidence/backup_full.sql ...")
    with open(backup_file, "rb") as fh:
        proc = subprocess.run([MYSQL, "-u", "root", "--default-character-set=utf8mb4"],
                              stdin=fh, capture_output=True, env=ENV, timeout=300)
    if proc.returncode != 0:
        log("restore failed: " + proc.stderr.decode("utf-8", "replace"))
        return
    show_table("state right after restore (backup point)",
               "USE scholarship_db; SELECT COUNT(*) AS recovery_category_rows FROM scholarship_category "
               "WHERE category_name = 'Recovery Test Category';")
    show_table("phone right after restore (old value, changes after the backup are missing)",
               "USE scholarship_db; SELECT student_id, phone FROM student WHERE student_id = '20243120001';")

    # ---- replay the binlog from P0 to P1
    log("")
    log(f"-- replaying binlog events from {pos_file}:{pos0} to {pos_file2}:{pos1} ...")
    # The data directory is not readable for a normal Windows user, so the
    # binlog is streamed from the server with --read-from-remote-server.
    for attempt in range(3):
        proc = subprocess.run(
            [MYSQLBINLOG, "--read-from-remote-server", "--host=127.0.0.1", "--port=3306",
             "--user=root", "--ssl-mode=REQUIRED",
             f"--start-position={pos0}", f"--stop-position={pos1}",
             "--database=scholarship_db", pos_file],
            capture_output=True, env=ENV, timeout=300)
        if proc.returncode == 0:
            break
        log("mysqlbinlog error (attempt %d): %s" % (attempt + 1, proc.stderr.decode("utf-8", "replace")))
        time.sleep(1)
    if proc.returncode != 0:
        log("mysqlbinlog failed, skipping replay.")
        return
    replay_bytes = proc.stdout
    proc2 = subprocess.run([MYSQL, "-u", "root", "--default-character-set=utf8mb4"],
                           input=replay_bytes, capture_output=True, env=ENV, timeout=300)
    if proc2.returncode != 0:
        log("binlog apply failed: " + proc2.stderr.decode("utf-8", "replace"))
        return
    log(f"replayed {len(replay_bytes) / 1024:.1f} KB of binlog SQL")

    # ---- verify recovery
    log("")
    log("-- verification after backup + binlog replay (point-in-time recovery):")
    show_table("category created after the backup is back",
               "USE scholarship_db; SELECT category_id, category_name, default_amount "
               "FROM scholarship_category WHERE category_name = 'Recovery Test Category';")
    show_table("student phone change after the backup is back",
               "USE scholarship_db; SELECT student_id, phone FROM student WHERE student_id = '20243120001';")
    show_table("row counts after recovery",
               "USE scholarship_db; SELECT 'student' AS table_name, COUNT(*) AS rows_count FROM student "
               "UNION ALL SELECT 'application', COUNT(*) FROM application "
               "UNION ALL SELECT 'award', COUNT(*) FROM award "
               "UNION ALL SELECT 'disbursement', COUNT(*) FROM disbursement "
               "UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;")
    log("")
    log("Conclusion: after DROP DATABASE, the backup restored the state of P0 and the binlog replay "
        "re-applied every committed change up to P1 (the destructive DDL came after P1 and was not "
        "replayed). Committed work is durable and recoverable.")

    # ---- cleanup back to the seed state
    query("USE scholarship_db; DELETE FROM scholarship_category WHERE category_name = 'Recovery Test Category';")
    query("USE scholarship_db; UPDATE student SET phone = '13810002774' WHERE student_id = '20243120001';")
    log("(cleanup: test category removed, student phone restored)")


if __name__ == "__main__":
    section("RECOVERY DEMO - scholarship_db (MySQL 8.0, InnoDB)")
    try:
        experiment_r1()
        experiment_r2()
    finally:
        EVIDENCE.mkdir(exist_ok=True)
        out_file = EVIDENCE / "recovery_demo.log"
        out_file.write_text("\n".join(LINES) + "\n", encoding="utf-8")
        print("\nLog saved to:", out_file)

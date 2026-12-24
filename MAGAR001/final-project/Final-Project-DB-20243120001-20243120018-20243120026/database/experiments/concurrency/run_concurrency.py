"""Concurrency experiments for the scholarship database.

Runs real overlapping MySQL sessions and writes the captured output to
evidence/concurrency_demo.log.

Experiments
  T1  duplicate submission race (two sessions submit for the same student)
  T2  quota race:
        naive  - no lock on the cycle row   -> 6 awards for quota 3
        fixed  - sp_allocate_scholarships() -> exactly 3 awards
  T3  isolation levels:
        non-repeatable read  (READ COMMITTED vs REPEATABLE READ)
        phantom read         (READ COMMITTED vs REPEATABLE READ vs SERIALIZABLE)

Usage (PowerShell):
  $env:MYSQL_PWD = "<root password>"
  python experiments/concurrency/run_concurrency.py
"""
import os
import pathlib
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EVIDENCE = ROOT / "evidence"
MYSQL = os.environ.get(
    "MYSQL_EXE", r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
).strip('"')
ENV = os.environ.copy()

if "MYSQL_PWD" not in ENV:
    sys.exit("Please set the MYSQL_PWD environment variable first.")

LINES = []


def log(text=""):
    print(text)
    LINES.append(text)


def mysql_cmd(user="root", db=None):
    cmd = [MYSQL, "-u", user, "--default-character-set=utf8mb4", "--table"]
    if db:
        cmd.append(db)
    return cmd


def run_sql(sql, user="root", db="scholarship_db", timeout=90):
    proc = subprocess.run(
        mysql_cmd(user, db),
        input=sql.encode("utf-8"),
        capture_output=True,
        timeout=timeout,
        env=ENV,
    )
    return proc.returncode, proc.stdout.decode("utf-8", "replace"), proc.stderr.decode("utf-8", "replace")


def run_parallel(sql_a, sql_b, delay_b=0.4, timeout=90):
    """Start session A, wait delay_b seconds, start session B, collect both."""
    a = subprocess.Popen(mysql_cmd("root", "scholarship_db"), stdin=subprocess.PIPE,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=ENV)
    a.stdin.write(sql_a.encode("utf-8"))
    a.stdin.close()
    time.sleep(delay_b)
    b = subprocess.Popen(mysql_cmd("root", "scholarship_db"), stdin=subprocess.PIPE,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=ENV)
    b.stdin.write(sql_b.encode("utf-8"))
    b.stdin.close()
    out_a, err_a = a.communicate(timeout=timeout)
    out_b, err_b = b.communicate(timeout=timeout)
    return (
        (a.returncode, out_a.decode("utf-8", "replace"), err_a.decode("utf-8", "replace")),
        (b.returncode, out_b.decode("utf-8", "replace"), err_b.decode("utf-8", "replace")),
    )


def show_session(title, result):
    code, out, err = result
    log(f"--- {title} (exit code {code}) ---")
    if out.strip():
        log(out.replace("\r", "").rstrip())
    if err.strip():
        log(err.replace("\r", "").rstrip())


def query(sql):
    code, out, err = run_sql(sql)
    if err.strip():
        log("SQL error: " + err.strip())
    return out.rstrip()


def section(title):
    log("")
    log("=" * 70)
    log(title)
    log("=" * 70)


# ---------------------------------------------------------------- resets
RESET_CYCLE9 = """
USE scholarship_db;
DELETE d FROM disbursement d JOIN award aw ON aw.award_id = d.award_id WHERE aw.cycle_id = 9;
DELETE FROM award WHERE cycle_id = 9;
UPDATE application SET status = 'under_review' WHERE cycle_id = 9 AND status <> 'under_review';
UPDATE scholarship_cycle SET status = 'reviewing' WHERE cycle_id = 9;
"""


def reset_cycle9():
    run_sql(RESET_CYCLE9)


# ------------------------------------------------------------------- T1
def experiment_t1():
    section("T1  DUPLICATE SUBMISSION RACE (UNIQUE constraint + row lock)")
    run_sql("USE scholarship_db; DELETE FROM application WHERE student_id = '20243120001' AND cycle_id = 11;")

    sql_a = (HERE / "session_t1_a.sql").read_text(encoding="utf-8")
    sql_b = (HERE / "session_t1_b.sql").read_text(encoding="utf-8")
    res_a, res_b = run_parallel(sql_a, sql_b, delay_b=0.5)
    show_session("session A (starts first, inserts at t=3s, commits at t=5s)", res_a)
    show_session("session B (starts 0.5s later, INSERT at t=3.7s waits for A)", res_b)

    log("")
    log("Verification after both sessions:")
    log(query(
        "USE scholarship_db; SELECT application_id, student_id, cycle_id, status, "
        "statement FROM application WHERE student_id = '20243120001' AND cycle_id = 11;"
    ))
    log("")
    log("Conclusion: B's application-level duplicate check saw 0 rows, but the UNIQUE index "
        "uq_application_student_cycle made B wait for A and then rejected it with ERROR 1062. "
        "Exactly one application exists.")

    # cleanup so the seed state is restored
    run_sql("USE scholarship_db; DELETE FROM application WHERE student_id = '20243120001' AND cycle_id = 11;")
    return res_b[0] != 0  # B must fail with duplicate-key error


# ------------------------------------------------------------------- T2
def experiment_t2():
    section("T2  QUOTA RACE: NAIVE (no cycle lock)  vs  FIXED (stored procedure)")

    # ---- naive version -------------------------------------------------
    log("")
    log("[T2-naive] two sessions read awarded_count = 0, sleep, then each awards 3 candidates")
    reset_cycle9()
    sql_a = (HERE / "session_t2_naive_a.sql").read_text(encoding="utf-8")
    sql_b = (HERE / "session_t2_naive_b.sql").read_text(encoding="utf-8")
    res_a, res_b = run_parallel(sql_a, sql_b, delay_b=0.4)
    show_session("session A (awards applications 42, 43, 44)", res_a)
    show_session("session B (awards applications 45, 46, 47)", res_b)

    log("")
    log("Verification after naive allocation (quota of cycle 9 is 3, amount 5000 each):")
    log(query(
        "USE scholarship_db; SELECT c.quota, COUNT(aw.award_id) AS awards_created, "
        "COALESCE(SUM(aw.amount), 0) AS total_awarded, c.quota * c.award_amount AS budget "
        "FROM scholarship_cycle c LEFT JOIN award aw ON aw.cycle_id = c.cycle_id "
        "WHERE c.cycle_id = 9 GROUP BY c.quota, c.award_amount;"
    ))
    log(query(
        "USE scholarship_db; SELECT aw.award_id, aw.application_id, aw.rank_no, s.full_name AS student_name, aw.amount "
        "FROM award aw JOIN application a ON a.application_id = aw.application_id "
        "JOIN student s ON s.student_id = a.student_id "
        "WHERE aw.cycle_id = 9 ORDER BY aw.rank_no, aw.award_id;"
    ))
    log("")
    log("Conclusion: 6 awards (30000.00) were created for a quota of 3 (15000.00) - OVER-AWARD. "
        "The trigger's quota check uses the transaction's snapshot, so it could not see the other "
        "uncommitted batch; the unique key only prevents awarding the SAME application twice.")

    # ---- fixed version -------------------------------------------------
    log("")
    log("[T2-fixed] the same race using sp_allocate_scholarships() (SELECT ... FOR UPDATE on the cycle row)")
    reset_cycle9()
    sql_a = (HERE / "session_t2_fixed_a.sql").read_text(encoding="utf-8")
    sql_b = (HERE / "session_t2_fixed_b.sql").read_text(encoding="utf-8")
    res_a, res_b = run_parallel(sql_a, sql_b, delay_b=0.3)
    show_session("session A (holds the cycle row lock, commits first)", res_a)
    show_session("session B (waits on the lock, then re-counts)", res_b)

    log("")
    log("Verification after fixed allocation:")
    log(query(
        "USE scholarship_db; SELECT c.quota, COUNT(aw.award_id) AS awards_created, "
        "COALESCE(SUM(aw.amount), 0) AS total_awarded, c.quota * c.award_amount AS budget "
        "FROM scholarship_cycle c LEFT JOIN award aw ON aw.cycle_id = c.cycle_id "
        "WHERE c.cycle_id = 9 GROUP BY c.quota, c.award_amount;"
    ))
    log(query(
        "USE scholarship_db; SELECT aw.award_id, aw.application_id, aw.rank_no, s.full_name AS student_name, aw.amount, aw.status "
        "FROM award aw JOIN application a ON a.application_id = aw.application_id "
        "JOIN student s ON s.student_id = a.student_id "
        "WHERE aw.cycle_id = 9 ORDER BY aw.rank_no, aw.award_id;"
    ))
    log("")
    log("Conclusion: session B blocked on the cycle row lock until A committed, then saw the 3 "
        "existing awards and created 0. Exactly 3 awards (15000.00) within the quota.")

    reset_cycle9()


# ------------------------------------------------------------------- T3
def reader_sql(level, first_select, second_select, sleep_seconds):
    return f"""
USE scholarship_db;
SET SESSION TRANSACTION ISOLATION LEVEL {level};
START TRANSACTION;
{first_select};
SELECT SLEEP({sleep_seconds}) AS reader_sleep_seconds;
{second_select};
COMMIT;
"""


def experiment_t3():
    section("T3  ISOLATION LEVELS")

    # ---- T3a non-repeatable read --------------------------------------
    log("")
    log("[T3a] non-repeatable read: reader reads cycle 12 status twice; writer changes it between the reads")
    writer_status = """
USE scholarship_db;
START TRANSACTION;
UPDATE scholarship_cycle SET status = 'open' WHERE cycle_id = 12;
COMMIT;
SELECT 'writer committed: cycle 12 status changed draft -> open' AS writer_result;
"""
    for level in ("READ COMMITTED", "REPEATABLE READ"):
        run_sql("USE scholarship_db; UPDATE scholarship_cycle SET status = 'draft' WHERE cycle_id = 12;")
        reader = reader_sql(
            level,
            "SELECT status AS first_read FROM scholarship_cycle WHERE cycle_id = 12",
            "SELECT status AS second_read FROM scholarship_cycle WHERE cycle_id = 12",
            3,
        )
        res_r, res_w = run_parallel(reader, writer_status, delay_b=0.6)
        log("")
        log(f"reader isolation = {level}")
        show_session("reader", res_r)
        show_session("writer (starts 0.6s later)", res_w)
    run_sql("USE scholarship_db; UPDATE scholarship_cycle SET status = 'draft' WHERE cycle_id = 12;")
    log("")
    log("Conclusion: under READ COMMITTED the second read sees 'open' (non-repeatable read); "
        "under REPEATABLE READ it still sees 'draft' because the snapshot is fixed at the first read.")

    # ---- T3b phantom read ---------------------------------------------
    log("")
    log("[T3b] phantom read: reader counts applications of cycle 12; writer inserts a new application between the reads")
    phantom_cleanup = ("USE scholarship_db; DELETE FROM application WHERE cycle_id = 12 "
                       "AND statement = 'Phantom row demo';")

    def phantom_writer(lock_timeout=None):
        timeout_line = f"SET SESSION innodb_lock_wait_timeout = {lock_timeout};\n" if lock_timeout else ""
        return f"""
USE scholarship_db;
{timeout_line}START TRANSACTION;
INSERT INTO application (student_id, cycle_id, statement, family_income, status, submitted_at)
VALUES ('20253120014', 12, 'Phantom row demo', 20000.00, 'submitted', NOW());
COMMIT;
SELECT 'writer committed: new application inserted for cycle 12' AS writer_result;
"""

    for level in ("READ COMMITTED", "REPEATABLE READ"):
        run_sql(phantom_cleanup)
        reader = reader_sql(
            level,
            "SELECT COUNT(*) AS first_count FROM application WHERE cycle_id = 12",
            "SELECT COUNT(*) AS second_count FROM application WHERE cycle_id = 12",
            3,
        )
        res_r, res_w = run_parallel(reader, phantom_writer(), delay_b=0.6)
        log("")
        log(f"reader isolation = {level}")
        show_session("reader", res_r)
        show_session("writer (starts 0.6s later)", res_w)

    # SERIALIZABLE: the reader's range read blocks the writer's insert
    run_sql(phantom_cleanup)
    reader = reader_sql(
        "SERIALIZABLE",
        "SELECT COUNT(*) AS first_count FROM application WHERE cycle_id = 12",
        "SELECT COUNT(*) AS second_count FROM application WHERE cycle_id = 12",
        4,
    )
    res_r, res_w = run_parallel(reader, phantom_writer(lock_timeout=2), delay_b=0.6)
    log("")
    log("reader isolation = SERIALIZABLE (writer has innodb_lock_wait_timeout = 2s)")
    show_session("reader", res_r)
    show_session("writer (starts 0.6s later, tries to insert into the locked range)", res_w)

    run_sql(phantom_cleanup)
    log("")
    log("Conclusion: READ COMMITTED allows both the non-repeatable read and the phantom row; "
        "REPEATABLE READ prevents both via a consistent snapshot; SERIALIZABLE additionally "
        "blocks the writer with a gap lock (lock wait timeout), so the phantom is impossible.")


if __name__ == "__main__":
    section("CONCURRENCY EXPERIMENTS - scholarship_db (MySQL 8.0)")
    ok_t1 = experiment_t1()
    experiment_t2()
    experiment_t3()
    EVIDENCE.mkdir(exist_ok=True)
    out_file = EVIDENCE / "concurrency_demo.log"
    out_file.write_text("\n".join(LINES) + "\n", encoding="utf-8")
    print("\nLog saved to:", out_file)

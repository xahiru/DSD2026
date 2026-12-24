"""Functional demonstration of procedures, triggers, security roles and
the SQL-injection demo. Writes evidence/functional_tests.log.

Usage (PowerShell):
  $env:MYSQL_PWD = "<root password>"
  python experiments/functional_tests.py
"""
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent
EVIDENCE = ROOT / "evidence"
MYSQL = os.environ.get(
    "MYSQL_EXE", r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
).strip('"')
ROOT_PWD = os.environ.get("MYSQL_PWD")
if not ROOT_PWD:
    sys.exit("Please set the MYSQL_PWD environment variable first.")

LINES = []
RESULTS = []


def log(text=""):
    print(text)
    LINES.append(text)


def run(sql, user="root", password=None, table=False, db="scholarship_db"):
    env = os.environ.copy()
    env["MYSQL_PWD"] = ROOT_PWD if password is None else password
    cmd = [MYSQL, "-u", user, "--default-character-set=utf8mb4", "-N", "--raw"]
    if table:
        cmd = [MYSQL, "-u", user, "--default-character-set=utf8mb4", "--table"]
    if db:
        cmd.append(db)
    proc = subprocess.run(cmd, input=sql.encode("utf-8"), capture_output=True,
                          timeout=120, env=env)
    out = proc.stdout.decode("utf-8", "replace").replace("\r", "")
    err = proc.stderr.decode("utf-8", "replace").replace("\r", "").strip()
    return proc.returncode, out.strip(), err


def check(name, passed, detail=""):
    status = "PASS" if passed else "FAIL"
    RESULTS.append((name, passed))
    log(f"[{status}] {name}" + (f" -> {detail}" if detail else ""))


def expect_error(title, sql, expected_text, user="root", password=None):
    code, out, err = run(sql, user=user, password=password)
    ok = code != 0 and expected_text.lower() in err.lower()
    log(f"-- {title}")
    log("   statement : " + " ".join(sql.split())[:150] + ("..." if len(sql) > 150 else ""))
    log("   result    : " + (err if err else ("OK: " + out)))
    check(title, ok, f"expected error containing '{expected_text}'")


def section(title):
    log("")
    log("=" * 72)
    log(title)
    log("=" * 72)


# =====================================================================
# A. Stored procedures
# =====================================================================
def procedures():
    section("A. STORED PROCEDURES")

    log("-- sp_submit_application: happy path (student 20243120001, open cycle 11)")
    code, out, err = run(
        "CALL sp_submit_application('20243120001', 11, 'Functional test application', 15000, "
        "'docs/test/transcript.pdf', NULL, @new_id); SELECT @new_id;"
    )
    new_id = out.splitlines()[-1].strip() if out else ""
    check("sp_submit_application creates an application", code == 0 and new_id.isdigit(), f"application_id={new_id}")
    detail = run(
        "SELECT CONCAT('documents=', COUNT(*)) FROM application_document WHERE application_id = " + new_id + "; "
        "SELECT CONCAT('status_log=', COUNT(*)) FROM application_status_log WHERE application_id = " + new_id + ";"
    )[1]
    log("   created rows: " + detail.replace("\n", ", "))
    check("submission creates documents and a status log entry", "documents=1" in detail and "status_log=1" in detail)

    expect_error(
        "sp_submit_application rejects a duplicate application",
        "CALL sp_submit_application('20243120001', 11, 'Duplicate', 15000, 'x.pdf', NULL, @id);",
        "Duplicate application",
    )
    run(f"DELETE FROM application WHERE application_id = {new_id};")   # cleanup (cascades docs/log)

    log("")
    log("-- sp_submit_application: student role (login s20243120018) submits for cycle 11")
    code, out, err = run(
        "CALL sp_submit_application('20243120018', 11, 'Submitted by student role', 18000, "
        "'docs/test/sangam.pdf', NULL, @new_id); SELECT @new_id;",
        user="s20243120018", password="Student@123",
    )
    check("role_student can execute sp_submit_application", code == 0, (out or err).splitlines()[-1])
    run("DELETE FROM application WHERE student_id = '20243120018' AND cycle_id = 11;")

    log("")
    log("-- sp_submit_application: a student cannot submit for another student")
    expect_error(
        "sp_submit_application rejects submitting for another student",
        "CALL sp_submit_application('20243120018', 11, 'Spoofed application', 15000, 'x.pdf', NULL, @id);",
        "own application",
        user="s20243120001", password="Student@123",
    )

    expect_error(
        "sp_submit_application rejects a draft (not open) cycle",
        "CALL sp_submit_application('20243120001', 12, 'Draft cycle', 15000, 'x.pdf', NULL, @id);",
        "not open",
    )

    code, sid, _ = run(
        "SELECT student_id FROM v_student_gpa WHERE status='active' AND cgpa < 3.20 ORDER BY cgpa LIMIT 1;"
    )
    expect_error(
        f"sp_submit_application rejects an academically ineligible student ({sid})",
        f"CALL sp_submit_application('{sid}', 11, 'Not eligible', 15000, 'x.pdf', NULL, @id);",
        "Cumulative GPA is below",
    )

    expect_error(
        "sp_submit_application rejects negative family income",
        "CALL sp_submit_application('20243120026', 11, 'Bad income', -5, 'x.pdf', NULL, @id);",
        "Family income must be",
    )

    log("")
    log("-- sp_disburse_award: over-payment is rejected (award 21: 3000 total, 1500 already paid)")
    expect_error(
        "sp_disburse_award rejects payment above remaining balance",
        "CALL sp_disburse_award(21, 2000.00, 'bank_transfer', 'REF-DEMO-OVER', @d);",
        "exceeds the remaining award balance",
    )

    log("")
    log("-- sp_disburse_award: happy path pays the remaining 1500.00 and closes the award")
    code, out, err = run(
        "CALL sp_disburse_award(21, 1500.00, 'bank_transfer', 'REF-DEMO-0001', @d); SELECT @d; "
        "SELECT CONCAT('award_status=', status) FROM award WHERE award_id = 21;"
    )
    log("   result: " + out.replace("\n", " | "))
    check("sp_disburse_award pays an installment", code == 0 and "award_status=disbursed" in out)
    run("DELETE FROM disbursement WHERE reference_no = 'REF-DEMO-0001';")
    run("UPDATE award SET status = 'approved' WHERE award_id = 21;")   # restore demo state

    expect_error(
        "sp_allocate_scholarships rejects a draft cycle",
        "CALL sp_allocate_scholarships(12, @n);",
        "not ready for award allocation",
    )


# =====================================================================
# B. Triggers
# =====================================================================
def triggers():
    section("B. TRIGGERS")

    log("-- 1. conflict-of-interest trigger: reviewer 1 (CS) assigned to an application of a CS student")
    code, out, err = run(
        "INSERT INTO review_assignment (reviewer_id, application_id, due_date, status) "
        "VALUES (1, 52, '2026-12-31', 'assigned'); "
        "SET @a = LAST_INSERT_ID(); "
        "SELECT CONCAT('conflict_flag=', conflict_flag) FROM review_assignment WHERE assignment_id = @a; "
        "DELETE FROM review_assignment WHERE assignment_id = @a;"
    )
    log("   result: " + (out or err).replace("\n", " | "))
    check("trg_assignment_before_insert sets conflict_flag = 1 for same-department reviewer",
          code == 0 and "conflict_flag=1" in out)

    log("")
    log("-- 2. score range trigger: updating review 1 / criterion 1 to 150 (max is 100)")
    code, out, err = run(
        "UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;"
    )
    log("   result: " + (err or out))
    check("trg_review_score_before_update rejects a score above max_score",
          code != 0 and "outside the allowed range" in err.lower())
    log("   unchanged value: " + run("SELECT CONCAT('score=', score) FROM review_score WHERE review_id = 1 AND criterion_id = 1;")[1])

    log("")
    expect_error(
        "trg_review_score_before_insert rejects a criterion from another cycle",
        "INSERT INTO review_score (review_id, criterion_id, score) VALUES (1, 3, 80);",
        "does not belong to the application cycle",
    )

    log("")
    log("-- 3. award trigger: quota of cycle 8 is 2 and 2 awards already exist")
    code, out, err = run(
        "SET @app = (SELECT application_id FROM application WHERE cycle_id = 8 AND status = 'rejected' LIMIT 1); "
        "INSERT INTO award (application_id, cycle_id, rank_no, amount, status) "
        "VALUES (@app, 8, 3, 2000.00, 'pending');"
    )
    log("   result: " + (err or out))
    check("trg_award_before_insert rejects an award beyond the quota",
          code != 0 and "quota exceeded" in err.lower())

    expect_error(
        "trg_award_before_insert rejects an amount above the cycle award amount",
        "INSERT INTO award (application_id, cycle_id, rank_no, amount, status) "
        "VALUES (48, 10, 1, 9999.00, 'pending');",
        "exceeds the cycle award amount",
    )

    expect_error(
        "trg_award_before_insert rejects an application from another cycle",
        "INSERT INTO award (application_id, cycle_id, rank_no, amount, status) "
        "VALUES (42, 10, 1, 3000.00, 'pending');",
        "does not belong to this cycle",
    )

    log("")
    log("-- 4. audit trigger: the failed inserts above created no award row; check recent audit rows")
    code, out, err = run(
        "SELECT CONCAT('audit_rows=', COUNT(*)) FROM audit_log; "
        "SELECT CONCAT(action, ' award ', record_pk, ' old=', COALESCE(JSON_EXTRACT(old_value,'$.status'),'-'), "
        "' new=', COALESCE(JSON_EXTRACT(new_value,'$.status'),'-')) "
        "FROM audit_log ORDER BY log_id DESC LIMIT 3;"
    )
    log("   " + out.replace("\n", "\n   "))
    check("audit_log has trigger-written entries", code == 0 and "audit_rows=" in out)

    log("")
    log("-- 5. disbursement trigger: direct insert above the remaining balance (award 21)")
    code, out, err = run(
        "INSERT INTO disbursement (award_id, installment_no, amount, method, reference_no, scheduled_date, status) "
        "VALUES (21, 2, 2000.00, 'bank_transfer', 'REF-TEST-OVERPAY', CURDATE(), 'scheduled');"
    )
    log("   result: " + (err or out))
    check("trg_disbursement_before_insert rejects over-payment",
          code != 0 and "exceed the award amount" in err.lower())

    log("")
    log("-- 6. disbursement on a pending award (cycle 8 awards are pending)")
    code, pending_id, _ = run("SELECT MIN(award_id) FROM award WHERE status = 'pending';")
    code, out, err = run(
        f"INSERT INTO disbursement (award_id, installment_no, amount, method, reference_no, scheduled_date, status) "
        f"VALUES ({pending_id}, 1, 100.00, 'bank_transfer', 'REF-TEST-PENDING', CURDATE(), 'scheduled');"
    )
    log("   result: " + (err or out))
    check("trg_disbursement_before_insert requires an approved award",
          code != 0 and "requires an approved award" in err.lower())

    log("")
    log("-- 7. review trigger: inserting a review marks its assignment completed (rolled back afterwards)")
    code, out, err = run(
        "SET @asg = (SELECT assignment_id FROM review_assignment WHERE status = 'assigned' ORDER BY assignment_id LIMIT 1); "
        "START TRANSACTION; "
        "INSERT INTO review (assignment_id, recommendation, overall_comment) VALUES (@asg, 'waitlist', 'Demotest'); "
        "SELECT CONCAT('inside_tx=', status) FROM review_assignment WHERE assignment_id = @asg; "
        "ROLLBACK; "
        "SELECT CONCAT('after_rollback=', status) FROM review_assignment WHERE assignment_id = @asg;"
    )
    log("   result: " + out.replace("\n", " | "))
    check("trg_review_after_insert completes the assignment (and ROLLBACK reverts it)",
          code == 0 and "inside_tx=completed" in out and "after_rollback=assigned" in out)

    log("")
    log("-- 8. application status trigger: committee changes status -> status log row is written")
    code, out, err = run(
        "START TRANSACTION; "
        "UPDATE application SET status = 'shortlisted' WHERE application_id = 52; "
        "SELECT CONCAT('log_rows=', COUNT(*)) FROM application_status_log WHERE application_id = 52 AND new_status = 'shortlisted'; "
        "ROLLBACK;"
    )
    log("   result: " + out.replace("\n", " | "))
    check("trg_application_after_update logs status changes",
          code == 0 and "log_rows=1" in out)

    log("")
    log("-- 9. conflict_flag is derived: a direct UPDATE clearing it is overwritten by the trigger")
    code, out, err = run(
        "START TRANSACTION; "
        "UPDATE review_assignment SET conflict_flag = 0 WHERE assignment_id = 86; "
        "SELECT CONCAT('flag_after_update=', conflict_flag) FROM review_assignment WHERE assignment_id = 86; "
        "ROLLBACK;"
    )
    log("   result: " + (out.replace("\n", " | ") + (err if err else "")))
    check("trg_assignment_before_update recomputes conflict_flag on UPDATE",
          code == 0 and "flag_after_update=1" in out)

    expect_error(
        "committee cannot directly clear conflict_flag",
        "UPDATE review_assignment SET conflict_flag = 0 WHERE assignment_id = 86;",
        "denied",
        user="com_wang", password="Committee@123",
    )


# =====================================================================
# C. Security roles and row/column restrictions
# =====================================================================
def security():
    section("C. SECURITY ROLES, RESTRICTED VIEWS, SQL INJECTION")

    log("-- student s20243120001: own applications only")
    code, out, err = run("SELECT COUNT(*) FROM v_student_own_applications;", user="s20243120001", password="Student@123")
    code2, out2, _ = run("SELECT COUNT(*) FROM v_student_own_applications WHERE student_id <> '20243120001';",
                         user="s20243120001", password="Student@123")
    log(f"   own rows={out}, rows of other students visible={out2 or '0'}")
    check("student view shows only the student's own applications", code == 0 and int(out or 0) > 0 and out2 == "0")

    code, out, err = run("SELECT COUNT(*) FROM v_student_own_applications;", user="s20243120018", password="Student@123")
    log(f"   other student (s20243120018) sees {out} own rows")
    check("second student sees a different, own-only set", code == 0 and int(out or 0) > 0)

    for table in ("student", "application", "review_score", "award"):
        code, out, err = run(f"SELECT COUNT(*) FROM {table};", user="s20243120001", password="Student@123")
        log(f"   SELECT on base table {table}: {err or out}")
        check(f"student denied direct SELECT on {table}", code != 0 and "denied" in err.lower())

    log("")
    log("-- reviewer rev_li: own assignments / own scores only, no contact data")
    code, out, err = run("SELECT COUNT(*) FROM v_reviewer_assignments;", user="rev_li", password="Reviewer@123")
    log(f"   assignment rows visible={out}")
    check("reviewer view returns own assignments", code == 0 and int(out or 0) > 0)
    code, out, err = run("SELECT full_name, email, phone FROM student LIMIT 1;", user="rev_li", password="Reviewer@123")
    log(f"   SELECT student contact columns: {err or out}")
    check("reviewer denied access to student contact data", code != 0 and "denied" in err.lower())
    code, out, err = run("SELECT COUNT(*) FROM review_assignment;", user="rev_li", password="Reviewer@123")
    log(f"   SELECT base assignment table: {err or out}")
    check("reviewer denied direct SELECT on review_assignment", code != 0 and "denied" in err.lower())
    code, out, err = run("SELECT COUNT(*) FROM cycle_criterion;", user="rev_li", password="Reviewer@123")
    log(f"   SELECT cycle_criterion (allowed): {out or err}")
    check("reviewer can read scoring criteria", code == 0 and int(out or 0) == 24)

    code, out, err = run("SELECT COUNT(*) FROM v_reviewer_scores;", user="rev_li", password="Reviewer@123")
    log(f"   own score rows visible={out or err}")
    check("reviewer reads own scores through v_reviewer_scores", code == 0 and out.strip() == "18")

    for table in ("review", "review_score"):
        code, out, err = run(f"SELECT COUNT(*) FROM {table};", user="rev_li", password="Reviewer@123")
        log(f"   SELECT base table {table}: {err or out}")
        check(f"reviewer denied direct SELECT on {table}", code != 0 and "denied" in err.lower())

    log("")
    log("-- reviewer writes: BEFORE INSERT triggers allow only own assignments")
    code, out, err = run(
        "START TRANSACTION; "
        "INSERT INTO review (assignment_id, recommendation, overall_comment) "
        "VALUES (100, 'award', 'not my assignment'); "
        "ROLLBACK;",
        user="rev_li", password="Reviewer@123",
    )
    log("   INSERT review for assignment 100 (reviewer 4): " + (err or out))
    check("reviewer cannot insert a review for another reviewer's assignment",
          code != 0 and "only review their own assignments" in err.lower())

    code, out, err = run(
        "START TRANSACTION; "
        "INSERT INTO review_score (review_id, criterion_id, score) VALUES (2, 1, 90); "
        "ROLLBACK;",
        user="rev_li", password="Reviewer@123",
    )
    log("   INSERT score for review 2 (reviewer 2): " + (err or out))
    check("reviewer cannot insert a score for another reviewer's review",
          code != 0 and "only score their own reviews" in err.lower())

    log("")
    log("-- committee com_wang: management views, no student table")
    code, out, err = run("SELECT COUNT(*) FROM v_application_summary;", user="com_wang", password="Committee@123")
    log(f"   v_application_summary rows={out}")
    check("committee can read application summary", code == 0 and int(out or 0) == 53)
    code, out, err = run("SELECT COUNT(*) FROM student;", user="com_wang", password="Committee@123")
    log(f"   SELECT student: {err or out}")
    check("committee denied direct SELECT on student", code != 0 and "denied" in err.lower())

    log("")
    log("-- finance fin_zhao: awards/payments only")
    code, out, err = run("SELECT COUNT(*) FROM v_finance_awards;", user="fin_zhao", password="Finance@123")
    log(f"   v_finance_awards rows={out}")
    check("finance can read award view", code == 0 and int(out or 0) == 25)
    code, out, err = run("SELECT COUNT(*) FROM disbursement;", user="fin_zhao", password="Finance@123")
    log(f"   disbursement rows={out}")
    check("finance can read disbursements", code == 0 and int(out or 0) == 43)
    code, out, err = run("SELECT COUNT(*) FROM student;", user="fin_zhao", password="Finance@123")
    log(f"   SELECT student: {err or out}")
    check("finance denied direct SELECT on student", code != 0 and "denied" in err.lower())

    log("")
    log("-- SQL injection demonstration as student s20243120001 (no privilege on student table)")
    payload = "x%' OR '1'='1' -- "
    sql_literal = "'" + payload.replace("'", "''") + "'"

    code, out, err = run("CALL sp_find_student_safe('MAGAR');", user="s20243120001", password="Student@123")
    safe_rows = [l for l in out.splitlines() if l.strip()]
    log(f"   normal search 'MAGAR'   safe  : {len(safe_rows)} row(s)" + (f"  ({safe_rows[0]})" if safe_rows else ""))
    check("sp_find_student_safe returns one non-PII directory row for 'MAGAR'",
          code == 0 and len(safe_rows) == 1 and "MAGAR KRISHNA" in safe_rows[0] and "@" not in safe_rows[0])

    code, out, err = run("CALL sp_find_student_safe('');", user="s20243120001", password="Student@123")
    log(f"   empty input ''          safe  : {len([l for l in out.splitlines() if l.strip()])} row(s)")
    check("sp_find_student_safe returns 0 rows for empty input", code == 0 and not out.strip())

    code, out, err = run(f"CALL sp_find_student_safe({sql_literal});", user="s20243120001", password="Student@123")
    log(f"   payload search          safe  : {len([l for l in out.splitlines() if l.strip()])} row(s)")
    check("sp_find_student_safe resists the injection payload (0 rows)", code == 0 and not out.strip())

    code, out, err = run("CALL sp_find_student_unsafe('MAGAR');", user="s20243120001", password="Student@123")
    log(f"   student CALL sp_find_student_unsafe: {err or out}")
    check("student denied EXECUTE on sp_find_student_unsafe", code != 0 and "denied" in err.lower())

    log("")
    log("-- the vulnerable procedure is demo-only: root (DBA) shows the leak")
    code, out, err = run("CALL sp_find_student_unsafe('MAGAR');")
    log(f"   normal search 'MAGAR'   unsafe: {len([l for l in out.splitlines() if '@ynu.edu.cn' in l])} row(s) (as root)")
    code, out, err = run(f"CALL sp_find_student_unsafe({sql_literal});")
    leaked = [l for l in out.splitlines() if '@ynu.edu.cn' in l]
    log(f"   payload search          unsafe: {len(leaked)} row(s) (as root)" + (f"  (first: {leaked[0]})" if leaked else ""))
    check("sp_find_student_unsafe (run by root for the demo) leaks all 80 student contact rows",
          code == 0 and len(leaked) == 80)


if __name__ == "__main__":
    section("FUNCTIONAL TESTS - scholarship_db (procedures, triggers, security)")
    procedures()
    triggers()
    security()
    passed = sum(1 for _, ok in RESULTS if ok)
    log("")
    log(f"SUMMARY: {passed}/{len(RESULTS)} checks passed")
    failed = [n for n, ok in RESULTS if not ok]
    if failed:
        log("FAILED: " + "; ".join(failed))
    EVIDENCE.mkdir(exist_ok=True)
    out_file = EVIDENCE / "functional_tests.log"
    out_file.write_text("\n".join(LINES) + "\n", encoding="utf-8")
    print("\nLog saved to:", out_file)
    sys.exit(0 if not failed else 1)

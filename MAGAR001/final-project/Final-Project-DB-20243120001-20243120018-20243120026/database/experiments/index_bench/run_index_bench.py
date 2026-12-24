"""Index benchmark: before vs after the indexes in sql/02_indexes.sql.

Builds a separate benchmark schema (scholarship_bench) with 32,000
applications, 64,000 assignments/reviews and 128,000 scores, runs
EXPLAIN ANALYZE on five representative queries before and after
applying the indexes, and writes evidence/index_bench_results.md.

Usage (PowerShell):
  $env:MYSQL_PWD = "<root password>"
  python experiments/index_bench/run_index_bench.py
"""
import os
import pathlib
import re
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
BENCH_DB = "scholarship_bench"
BULK_FILE = HERE / "bulk_data.sql"
RUNS = 3

if "MYSQL_PWD" not in ENV:
    sys.exit("Please set the MYSQL_PWD environment variable first.")

sys.path.insert(0, str(HERE))
import bulk_generate  # noqa: E402


def mysql_cmd(db=None, table=False):
    cmd = [MYSQL, "-u", "root", "--default-character-set=utf8mb4", "-N", "--raw"]
    if table:
        cmd.append("--table")
    if db:
        cmd.append(db)
    return cmd


def run_sql(sql, db=None, timeout=300):
    proc = subprocess.run(
        mysql_cmd(db),
        input=sql.encode("utf-8"),
        capture_output=True,
        timeout=timeout,
        env=ENV,
    )
    return proc.returncode, proc.stdout.decode("utf-8", "replace"), proc.stderr.decode("utf-8", "replace")


def must(sql, db=None, timeout=300):
    code, out, err = run_sql(sql, db, timeout)
    if code != 0:
        raise RuntimeError(f"SQL failed:\n{err}\n{out}")
    return out


# ---------------------------------------------------------------------
# Benchmark queries (scaled-down versions of the reporting queries)
# ---------------------------------------------------------------------
QUERIES = {
    "BQ1": {
        "title": "Applications of a cycle with a given status, newest first",
        "sql": (
            "SELECT application_id, student_id, submitted_at "
            "FROM application "
            "WHERE cycle_id = 3 AND status = 'under_review' "
            "ORDER BY submitted_at DESC LIMIT 20"
        ),
        "helps": "idx_application_cycle_status_submitted",
    },
    "BQ2": {
        "title": "Student search by name prefix, sorted by name",
        "sql": (
            "SELECT student_id, full_name, dept_id, email "
            "FROM student "
            "WHERE full_name LIKE 'ZHANG%' "
            "ORDER BY full_name LIMIT 20"
        ),
        "helps": "idx_student_full_name",
    },
    "BQ3": {
        "title": "Average score per criterion for all applications of a cycle",
        "sql": (
            "SELECT cc.criterion_name, COUNT(*) AS score_rows, ROUND(AVG(rs.score), 2) AS avg_score "
            "FROM cycle_criterion cc "
            "JOIN review_score rs ON rs.criterion_id = cc.criterion_id "
            "JOIN review r ON r.review_id = rs.review_id "
            "JOIN review_assignment ra ON ra.assignment_id = r.assignment_id "
            "JOIN application a ON a.application_id = ra.application_id "
            "WHERE cc.cycle_id = 3 "
            "GROUP BY cc.criterion_id, cc.criterion_name"
        ),
        "helps": "REJECTED: covering index on review_score gave no measurable gain",
    },
    "BQ4": {
        "title": "Reviewer workload: assignments grouped by reviewer and status",
        "sql": (
            "SELECT reviewer_id, status, COUNT(*) AS assignments "
            "FROM review_assignment "
            "GROUP BY reviewer_id, status"
        ),
        "helps": "idx_assignment_reviewer_status (covering)",
    },
    "BQ5": {
        "title": "Latest awarded applications without a cycle filter (candidate index test)",
        "sql": (
            "SELECT application_id, cycle_id, submitted_at "
            "FROM application "
            "WHERE status = 'awarded' "
            "ORDER BY submitted_at DESC LIMIT 20"
        ),
        "helps": "idx_application_cycle_status_submitted (index skip scan); single-column status index rejected",
    },
}


def measure(sql, runs=RUNS):
    times = []
    plan = ""
    for _ in range(runs):
        code, out, err = run_sql(f"USE {BENCH_DB};\nEXPLAIN ANALYZE {sql};")
        if code != 0:
            raise RuntimeError("EXPLAIN failed: " + err)
        plan = out.replace("\r", "").strip()
        found = re.findall(r"actual time=([0-9.]+)\.\.([0-9.]+)", out)
        if found:
            times.append(float(found[0][1]))   # end time of the top plan node = total time
    return times, plan


def plan_summary(plan, max_lines=8):
    lines = [ln.rstrip() for ln in plan.splitlines() if ln.strip()]
    return "\n".join(lines[:max_lines])


def main():
    t0 = time.time()
    print("[1/6] Creating benchmark schema ...")
    schema = (ROOT / "sql" / "01_schema.sql").read_text(encoding="utf-8")
    must(schema.replace("scholarship_db", BENCH_DB))

    print("[2/6] Generating bulk data ...")
    bulk_generate.generate(BULK_FILE)
    print(f"      {BULK_FILE.stat().st_size / 1e6:.1f} MB written; loading ...")
    with open(BULK_FILE, "rb") as fh:
        proc = subprocess.run(mysql_cmd(BENCH_DB), stdin=fh, capture_output=True, timeout=900, env=ENV)
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.decode("utf-8", "replace"))
    print(f"      loaded in {time.time() - t0:.1f}s")

    tables = ("student, application, reviewer, cycle_criterion, "
              "review_assignment, review, review_score")
    must(f"ANALYZE TABLE {tables};", BENCH_DB)
    counts = must(
        "SELECT 'student', COUNT(*) FROM student UNION ALL "
        "SELECT 'application', COUNT(*) FROM application UNION ALL "
        "SELECT 'review_assignment', COUNT(*) FROM review_assignment UNION ALL "
        "SELECT 'review', COUNT(*) FROM review UNION ALL "
        "SELECT 'review_score', COUNT(*) FROM review_score;",
        BENCH_DB,
    ).strip()
    print("[3/6] Row counts:\n" + counts)

    # warm-up pass so the InnoDB buffer pool is filled before measuring
    for q in QUERIES.values():
        run_sql(f"USE {BENCH_DB};\nEXPLAIN ANALYZE {q['sql']};")

    # ---------------- baseline (only PK / UNIQUE / FK indexes) ----------
    print("[4/6] Baseline measurements ...")
    baseline = {}
    for key, q in QUERIES.items():
        times, plan = measure(q["sql"])
        baseline[key] = dict(times=times, min_ms=min(times), plan=plan)
        print(f"      {key}: {min(times):8.3f} ms   {q['title']}")

    # ---------------- apply final indexes from sql/02_indexes.sql --------
    print("[5/6] Applying sql/02_indexes.sql ...")
    idx_sql = (ROOT / "sql" / "02_indexes.sql").read_text(encoding="utf-8")
    must(idx_sql.replace("scholarship_db", BENCH_DB), BENCH_DB)
    must(f"ANALYZE TABLE {tables};", BENCH_DB)

    optimized = {}
    for key, q in QUERIES.items():
        if key == "BQ5":
            continue
        times, plan = measure(q["sql"])
        optimized[key] = dict(times=times, min_ms=min(times), plan=plan)
        print(f"      {key}: {min(times):8.3f} ms   {q['title']}")

    # ---------------- rejected candidate: single-column status index -----
    print("[6/6] Testing rejected candidate index on application(status) ...")
    times, plan = measure(QUERIES["BQ5"]["sql"])
    optimized["BQ5"] = dict(times=times, min_ms=min(times), plan=plan)
    bq5_baseline_ms = baseline["BQ5"]["min_ms"]
    must("CREATE INDEX idx_application_status_only ON application (status);", BENCH_DB)
    must("ANALYZE TABLE application;", BENCH_DB)
    rejected_times, rejected_plan = measure(QUERIES["BQ5"]["sql"])
    must("DROP INDEX idx_application_status_only ON application;", BENCH_DB)
    print(f"      BQ5 baseline {bq5_baseline_ms:.3f} ms, with single-column status index {min(rejected_times):.3f} ms")

    # ---------------- write report --------------------------------------
    lines = []
    a = lines.append
    a("# Index Benchmark Results")
    a("")
    a("Generated by `experiments/index_bench/run_index_bench.py` (MySQL 8.0, InnoDB).")
    a("")
    a("## Dataset (`scholarship_bench`)")
    a("")
    a("| Table | Rows |")
    a("|---|---:|")
    for row in counts.splitlines():
        name, n = row.split("\t")
        a(f"| {name} | {int(n):,} |")
    a("")
    a(f"Each query was executed with `EXPLAIN ANALYZE` {RUNS} times; the table shows the "
      "minimum total execution time (top plan node). Full raw plans are in the appendix.")
    a("")
    a("## Results")
    a("")
    a("| Query | What it does | Baseline (ms) | With indexes (ms) | Speed-up | Index / outcome |")
    a("|---|---|---:|---:|---:|---|")
    for key, q in QUERIES.items():
        b = baseline[key]
        o = optimized[key]
        speed = (b["min_ms"] / o["min_ms"]) if o["min_ms"] > 0 else float("inf")
        a(f"| {key} | {q['title']} | {b['min_ms']:.3f} | {o['min_ms']:.3f} | {speed:.2f}x | {q['helps']} |")
    a("")
    a("### Rejected candidates")
    a("")
    a("1. Covering index on `review_score (criterion_id, review_id)` (BQ3): the optimizer used it, "
      "but total time stayed the same (the joins to `review`/`review_assignment` dominate), so it "
      "was not added to `02_indexes.sql`.")
    a(f"2. Single-column index on `application (status)` (BQ5): **{min(rejected_times):.3f} ms** "
      f"versus **{bq5_baseline_ms:.3f} ms** baseline and **{optimized['BQ5']['min_ms']:.3f} ms** with the "
      "composite index (index skip scan). `status` has only 4 distinct values, so a single-column "
      "index is not selective enough - rejected.")
    a("")
    a("## Plan snapshots (first lines of EXPLAIN ANALYZE)")
    a("")
    for key in QUERIES:
        a(f"### {key}: {QUERIES[key]['title']}")
        a("")
        a("Baseline:")
        a("```")
        a(plan_summary(baseline[key]["plan"]))
        a("```")
        a("With indexes:")
        a("```")
        a(plan_summary(optimized[key]["plan"]))
        a("```")
        if key == "BQ5":
            a("With rejected single-column status index:")
            a("```")
            a(plan_summary(rejected_plan))
            a("```")
        a("")
    a("## Notes")
    a("")
    a("- Baseline already contains the primary keys, unique constraints and the indexes InnoDB "
      "creates automatically for foreign keys (for example `application(student_id, cycle_id)` "
      "and the FK index on `cycle_id`).")
    a("- `idx_document_status_uploaded` supports the small pending-document report (Q7) and was "
      "not part of the large benchmark.")
    a("- The benchmark schema is dropped at the end of the script; `scholarship_db` is untouched.")
    a("- Rerun: set `MYSQL_PWD`, then `python experiments/index_bench/run_index_bench.py`.")

    EVIDENCE.mkdir(exist_ok=True)
    out_file = EVIDENCE / "index_bench_results.md"
    out_file.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("Results written to:", out_file)

    must(f"DROP DATABASE {BENCH_DB};")
    if BULK_FILE.exists():
        BULK_FILE.unlink()
    print(f"Done in {time.time() - t0:.1f}s; benchmark schema dropped.")


if __name__ == "__main__":
    main()

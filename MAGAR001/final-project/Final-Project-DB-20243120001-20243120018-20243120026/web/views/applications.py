from __future__ import annotations

from collections import defaultdict

from flask import abort, g, render_template, request

from auth import login_required, roles_required
from db import query_all, query_one
import repository as repo

STATUS_TABS = [
    ("", "All"),
    ("submitted", "Submitted"),
    ("under_review", "Under review"),
    ("awarded", "Awarded"),
    ("rejected", "Rejected"),
    ("shortlisted", "Shortlisted"),
]


def _student_applications():
    student_id = g.user["student_id"]
    applications = repo.own_applications(student_id)
    awarded = [a for a in applications if a.get("award_status") and a["award_status"] != "cancelled"]
    return render_template(
        "applications_student.html",
        applications=applications,
        awarded_total=sum(float(a["amount"] or 0) for a in awarded),
        awarded_count=len(awarded),
    )


def _committee_applications():
    status = (request.args.get("status") or "").strip()
    allowed = {value for value, _label in STATUS_TABS if value}
    if status not in allowed:
        status = ""
    q = (request.args.get("q") or "").strip()[:80]

    sql = """
        SELECT aps.application_id, aps.student_id, aps.student_name, aps.dept_name,
               aps.cycle_id, aps.scholarship_name, aps.term_name, aps.status,
               aps.family_income, aps.submitted_at, aps.review_count, aps.final_score,
               aw.award_id, aw.amount AS award_amount, aw.status AS award_status
          FROM v_application_summary aps
          LEFT JOIN award aw ON aw.application_id = aps.application_id
         WHERE 1 = 1
    """
    params = []
    if status:
        sql += " AND aps.status = %s"
        params.append(status)
    if q:
        like = f"%{q}%"
        sql += " AND (aps.student_name LIKE %s OR aps.student_id LIKE %s OR aps.scholarship_name LIKE %s)"
        params.extend([like, like, like])
    sql += " ORDER BY aps.submitted_at DESC, aps.application_id DESC"
    applications = query_all(sql, params)

    counts = {row["status"]: int(row["n"]) for row in query_all(
        "SELECT status, COUNT(*) AS n FROM application GROUP BY status"
    )}
    tabs = []
    for value, label in STATUS_TABS:
        count = sum(counts.values()) if value == "" else counts.get(value, 0)
        if value and count == 0:
            continue
        tabs.append({"value": value, "label": label, "count": count})

    return render_template(
        "applications.html",
        applications=applications,
        tabs=tabs,
        status=status,
        q=q,
        total=sum(counts.values()),
    )


def _application_detail(application_id):
    role = g.user["role"]
    application = query_one(
        """SELECT a.application_id, a.student_id, a.cycle_id, a.status, a.family_income,
                  a.submitted_at, a.statement,
                  s.full_name AS student_name, s.email, s.phone, s.enrollment_year,
                  d.dept_name, f.faculty_name,
                  c.quota, c.award_amount AS cycle_amount, c.deadline, c.open_date,
                  c.status AS cycle_status, c.min_gpa, c.min_credits, c.max_family_income,
                  sc.scholarship_name, sc.scholarship_code, sc.sponsor, sc.description,
                  t.term_name, cat.category_name, g.cgpa, g.credits_earned
             FROM application a
             JOIN student s ON s.student_id = a.student_id
             JOIN department d ON d.dept_id = s.dept_id
             JOIN faculty f ON f.faculty_id = d.faculty_id
             JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
             JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
             JOIN scholarship_category cat ON cat.category_id = sc.category_id
             JOIN academic_term t ON t.term_id = c.term_id
             LEFT JOIN v_student_gpa g ON g.student_id = s.student_id
            WHERE a.application_id = %s""",
        (application_id,),
    )
    if not application:
        abort(404)
    if role == "student" and application["student_id"] != g.user["student_id"]:
        abort(404)

    documents = query_all(
        "SELECT * FROM application_document WHERE application_id = %s ORDER BY doc_id",
        (application_id,),
    )
    timeline = query_all(
        """SELECT old_status, new_status, changed_by, changed_at, note
             FROM application_status_log
            WHERE application_id = %s
            ORDER BY log_id""",
        (application_id,),
    )
    award = query_one(
        """SELECT award_id, rank_no, amount, status, awarded_at, approved_by
             FROM award WHERE application_id = %s""",
        (application_id,),
    )

    can_review = role in ("committee", "admin")
    reviews = []
    if can_review:
        review_rows = query_all(
            """SELECT r.review_id, r.assignment_id, r.recommendation, r.overall_comment,
                      r.submitted_at, rv.reviewer_id, rv.full_name AS reviewer_name,
                      rd.dept_name AS reviewer_dept, ra.conflict_flag,
                      ra.status AS assignment_status
                 FROM review r
                 JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
                 JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
                 JOIN department rd ON rd.dept_id = rv.dept_id
                WHERE ra.application_id = %s
                ORDER BY r.review_id""",
            (application_id,),
        )
        score_rows = query_all(
            """SELECT r.review_id, cc.criterion_id, cc.criterion_name, cc.weight,
                      cc.max_score, rs.score
                 FROM review r
                 JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
                 JOIN review_score rs ON rs.review_id = r.review_id
                 JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
                WHERE ra.application_id = %s
                ORDER BY r.review_id, cc.criterion_id""",
            (application_id,),
        )
        by_review = defaultdict(list)
        for row in score_rows:
            by_review[row["review_id"]].append(row)
        for review in review_rows:
            scores = by_review.get(review["review_id"], [])
            review["scores"] = scores
            weight_sum = sum(float(s["weight"]) for s in scores)
            if scores and weight_sum:
                total = sum(float(s["score"]) / float(s["max_score"]) * float(s["weight"]) for s in scores) * 100 / weight_sum
                review["total"] = round(total, 2)
                for s in scores:
                    s["pct"] = round(float(s["score"]) * 100 / float(s["max_score"]), 1)
            else:
                review["total"] = None
            reviews.append(review)

    return render_template(
        "application_detail.html",
        application=application,
        documents=documents,
        timeline=timeline,
        award=award,
        reviews=reviews,
        can_review=can_review,
        is_student=role == "student",
    )


def register(app):
    @app.route("/applications")
    @login_required
    def applications():
        role = g.user["role"]
        if role == "student":
            return _student_applications()
        if role in ("committee", "admin"):
            return _committee_applications()
        abort(403)

    @app.route("/applications/<int:application_id>")
    @roles_required("student", "committee", "admin")
    def application_detail(application_id):
        return _application_detail(application_id)

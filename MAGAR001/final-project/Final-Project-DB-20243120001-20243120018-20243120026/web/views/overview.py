from __future__ import annotations

from datetime import datetime

from flask import g, redirect, render_template, url_for

from auth import login_required
from db import query_all, query_one
import repository as repo


def _greeting():
    hour = datetime.now().hour
    if hour < 12:
        return "Good morning"
    if hour < 18:
        return "Good afternoon"
    return "Good evening"


def _student_overview():
    user = g.user
    student_id = user["student_id"]
    profile = repo.student_profile(student_id)
    applications = repo.own_applications(student_id)
    open_cycles = repo.open_cycles_for_student(student_id)

    for cycle in open_cycles:
        cycle["eligible"] = bool(
            profile
            and float(profile["cgpa"]) >= float(cycle["min_gpa"])
            and int(profile["credits_earned"]) >= int(cycle["min_credits"])
        )

    awarded = [a for a in applications if a.get("award_status") and a["award_status"] != "cancelled"]
    awarded_total = sum(float(a["amount"] or 0) for a in awarded)
    hero_cycle = open_cycles[0] if open_cycles else None
    hero_details = repo.get_cycle(hero_cycle["cycle_id"]) if hero_cycle else None

    return render_template(
        "overview_student.html",
        profile=profile,
        applications=applications,
        open_cycles=open_cycles,
        hero_cycle=hero_cycle,
        hero_details=hero_details,
        awarded_total=awarded_total,
        awarded_count=len(awarded),
        in_review_count=sum(1 for a in applications if a["status"] == "under_review"),
        greeting=_greeting(),
    )


def _reviewer_overview():
    reviewer_id = g.user["reviewer_id"]
    assignments = query_all(
        """SELECT ra.assignment_id, ra.application_id, ra.assigned_at, ra.due_date,
                  ra.status, ra.conflict_flag,
                  a.student_id, s.full_name AS student_name, d.dept_name AS student_dept,
                  sc.scholarship_name, c.cycle_id, t.term_name,
                  r.review_id, r.recommendation, r.submitted_at AS review_submitted_at
             FROM review_assignment ra
             JOIN application a ON a.application_id = ra.application_id
             JOIN student s ON s.student_id = a.student_id
             JOIN department d ON d.dept_id = s.dept_id
             JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
             JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
             JOIN academic_term t ON t.term_id = c.term_id
             LEFT JOIN review r ON r.assignment_id = ra.assignment_id
            WHERE ra.reviewer_id = %s
            ORDER BY (ra.status = 'completed'), ra.due_date, ra.assignment_id DESC""",
        (reviewer_id,),
    )
    totals = repo.weighted_totals([a["review_id"] for a in assignments])
    for row in assignments:
        row["score"] = totals.get(row["review_id"]) if row["review_id"] else None

    total = len(assignments)
    completed = sum(1 for a in assignments if a["status"] == "completed")
    pending = total - completed
    conflicts = sum(1 for a in assignments if a["conflict_flag"])
    scored = [float(a["score"]) for a in assignments if a.get("score") is not None]
    avg_score = round(sum(scored) / len(scored), 1) if scored else None
    next_pending = next(
        (a for a in assignments if a["status"] != "completed" and not a["conflict_flag"]), None
    )

    return render_template(
        "overview_reviewer.html",
        assignments=assignments,
        total=total,
        completed=completed,
        pending=pending,
        conflicts=conflicts,
        avg_score=avg_score,
        next_pending=next_pending,
        greeting=_greeting(),
    )


def _committee_overview():
    counts = query_one(
        """SELECT COUNT(*) AS total,
                  COALESCE(SUM(status = 'submitted'), 0) AS submitted,
                  COALESCE(SUM(status = 'under_review'), 0) AS under_review,
                  COALESCE(SUM(status = 'shortlisted'), 0) AS shortlisted,
                  COALESCE(SUM(status = 'awarded'), 0) AS awarded,
                  COALESCE(SUM(status = 'rejected'), 0) AS rejected
             FROM application"""
    )
    award_totals = query_one(
        "SELECT COUNT(*) AS count, COALESCE(SUM(amount), 0) AS total"
        " FROM award WHERE status <> 'cancelled'"
    )
    cycles = repo.list_cycles(statuses=repo.ACTIVE_STATUSES)
    focus = next((c for c in cycles if c["status"] in ("reviewing", "closed")), None)
    if focus is None and cycles:
        focus = cycles[0]
    ranking = []
    if focus:
        ranking = query_all(
            """SELECT cycle_id, application_id, student_id, student_name,
                      review_count, final_score, rank_no
                 FROM v_cycle_ranking
                WHERE cycle_id = %s
                ORDER BY rank_no, application_id""",
            (focus["cycle_id"],),
        )

    return render_template(
        "overview_committee.html",
        counts=counts,
        award_totals=award_totals,
        cycles=cycles,
        focus=focus,
        ranking=ranking,
        greeting=_greeting(),
    )


def _finance_overview():
    totals = query_one(
        "SELECT COUNT(*) AS awards_count, COALESCE(SUM(amount), 0) AS total_awarded"
        " FROM award WHERE status <> 'cancelled'"
    )
    ledger = query_one(
        """SELECT COALESCE(SUM(paid_total), 0) AS paid,
                  COALESCE(SUM(committed_total), 0) AS committed,
                  COALESCE(SUM(remaining_amount), 0) AS remaining
             FROM v_finance_awards"""
    )
    payments = query_one(
        "SELECT COUNT(*) AS count, COALESCE(SUM(amount), 0) AS total"
        " FROM disbursement WHERE status = 'paid'"
    )
    attention = query_all(
        """SELECT *
             FROM v_finance_awards
            WHERE status IN ('approved', 'pending') OR remaining_amount > 0
            ORDER BY FIELD(status, 'approved', 'pending', 'disbursed', 'cancelled'), award_id DESC
            LIMIT 8"""
    )
    recent_payments = query_all(
        """SELECT d.disbursement_id, d.award_id, d.installment_no, d.amount, d.method,
                  d.reference_no, d.paid_date, s.full_name AS student_name,
                  sc.scholarship_name
             FROM disbursement d
             JOIN award aw ON aw.award_id = d.award_id
             JOIN application a ON a.application_id = aw.application_id
             JOIN student s ON s.student_id = a.student_id
             JOIN scholarship_cycle c ON c.cycle_id = aw.cycle_id
             JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
            WHERE d.status = 'paid'
            ORDER BY d.paid_date DESC, d.disbursement_id DESC
            LIMIT 5"""
    )
    paid_pct = round(float(ledger["paid"]) * 100 / float(totals["total_awarded"]), 1) if totals["total_awarded"] else 0
    outstanding_count = sum(1 for row in attention if float(row["remaining_amount"] or 0) > 0)
    ready_count = sum(1 for row in attention if row["status"] == "approved" and float(row["remaining_amount"] or 0) > 0)

    return render_template(
        "overview_finance.html",
        totals=totals,
        ledger=ledger,
        payments=payments,
        attention=attention,
        recent_payments=recent_payments,
        paid_pct=paid_pct,
        outstanding_count=outstanding_count,
        ready_count=ready_count,
        greeting=_greeting(),
    )


def _admin_overview():
    counts = query_one(
        """SELECT COUNT(*) AS total,
                  COALESCE(SUM(status = 'submitted'), 0) AS submitted,
                  COALESCE(SUM(status = 'under_review'), 0) AS under_review,
                  COALESCE(SUM(status = 'shortlisted'), 0) AS shortlisted,
                  COALESCE(SUM(status = 'awarded'), 0) AS awarded,
                  COALESCE(SUM(status = 'rejected'), 0) AS rejected
             FROM application"""
    )
    people = query_one(
        """SELECT (SELECT COUNT(*) FROM student) AS students,
                  (SELECT COUNT(*) FROM reviewer) AS reviewers,
                  (SELECT COUNT(*) FROM review) AS reviews,
                  (SELECT COUNT(*) FROM award WHERE status <> 'cancelled') AS awards_count,
                  (SELECT COALESCE(SUM(amount), 0) FROM award WHERE status <> 'cancelled') AS awarded_total"""
    )
    finance = query_one(
        """SELECT COALESCE(SUM(paid_total), 0) AS paid,
                  COALESCE(SUM(remaining_amount), 0) AS remaining
             FROM v_finance_awards"""
    )
    cycles = repo.list_cycles(statuses=repo.ACTIVE_STATUSES)
    dept_awards = query_all(
        """SELECT d.dept_name, COUNT(*) AS awards, COALESCE(SUM(aw.amount), 0) AS total
             FROM award aw
             JOIN application a ON a.application_id = aw.application_id
             JOIN student s ON s.student_id = a.student_id
             JOIN department d ON d.dept_id = s.dept_id
            WHERE aw.status <> 'cancelled'
            GROUP BY d.dept_name
            ORDER BY total DESC, d.dept_name"""
    )
    dept_max = max((float(row["total"]) for row in dept_awards), default=0)
    for row in dept_awards:
        row["share"] = round(float(row["total"]) * 100 / dept_max, 1) if dept_max else 0
    recent_apps = query_all(
        """SELECT application_id, student_id, student_name, scholarship_name, term_name,
                  status, submitted_at, final_score
             FROM v_application_summary
            ORDER BY submitted_at DESC, application_id DESC
            LIMIT 6"""
    )

    return render_template(
        "overview_admin.html",
        counts=counts,
        people=people,
        finance=finance,
        cycles=cycles,
        dept_awards=dept_awards,
        recent_apps=recent_apps,
        paid_pct=round(float(finance["paid"]) * 100 / float(people["awarded_total"]), 1) if people["awarded_total"] else 0,
    )


def register(app):
    @app.route("/")
    def index():
        if g.get("user"):
            return redirect(url_for("overview"))
        return redirect(url_for("login"))

    @app.route("/overview")
    @login_required
    def overview():
        role = g.user["role"]
        if role == "student":
            return _student_overview()
        if role == "reviewer":
            return _reviewer_overview()
        if role == "committee":
            return _committee_overview()
        if role == "finance":
            return _finance_overview()
        if role == "admin":
            return _admin_overview()
        return redirect(url_for("login"))

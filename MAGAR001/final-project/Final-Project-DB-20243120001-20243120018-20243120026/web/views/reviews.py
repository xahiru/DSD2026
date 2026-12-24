from __future__ import annotations

from decimal import Decimal

import pymysql
from flask import abort, flash, g, redirect, render_template, request, url_for

from auth import roles_required
from db import get_db, query_all, query_one
from helpers import friendly_db_error, parse_decimal
import repository as repo

ASSIGNMENT_SELECT = """
SELECT ra.assignment_id, ra.reviewer_id, ra.application_id, ra.assigned_at, ra.due_date,
       ra.status, ra.conflict_flag,
       a.student_id, a.statement, a.family_income, a.status AS application_status,
       a.submitted_at, s.full_name AS student_name, s.dept_id,
       d.dept_name AS student_dept,
       c.cycle_id, c.deadline, c.status AS cycle_status,
       sc.scholarship_name, sc.scholarship_code, t.term_name,
       r.review_id, r.recommendation, r.overall_comment,
       r.submitted_at AS review_submitted_at
  FROM review_assignment ra
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department d ON d.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
  LEFT JOIN review r ON r.assignment_id = ra.assignment_id
"""


def _own_assignments(reviewer_id):
    rows = query_all(
        ASSIGNMENT_SELECT
        + """ WHERE ra.reviewer_id = %s
              ORDER BY (ra.status = 'completed'), ra.due_date, ra.assignment_id DESC""",
        (reviewer_id,),
    )
    totals = repo.weighted_totals([row["review_id"] for row in rows])
    for row in rows:
        row["score"] = totals.get(row["review_id"]) if row["review_id"] else None
    return rows


def _assignments_list():
    rows = _own_assignments(g.user["reviewer_id"])
    total = len(rows)
    completed = sum(1 for r in rows if r["status"] == "completed")
    pending = total - completed
    conflicts = sum(1 for r in rows if r["conflict_flag"])

    wanted = (request.args.get("status") or "").strip()
    if wanted == "completed":
        visible = [r for r in rows if r["status"] == "completed"]
    elif wanted == "pending":
        visible = [r for r in rows if r["status"] != "completed"]
    else:
        wanted = ""
        visible = rows

    return render_template(
        "assignments.html",
        assignments=visible,
        total=total,
        completed=completed,
        pending=pending,
        conflicts=conflicts,
        status=wanted,
    )


def _assignment_detail(assignment_id):
    reviewer_id = g.user["reviewer_id"]
    assignment = query_one(
        ASSIGNMENT_SELECT + " WHERE ra.assignment_id = %s AND ra.reviewer_id = %s",
        (assignment_id, reviewer_id),
    )
    if not assignment:
        abort(404)

    criteria = repo.list_criteria(assignment["cycle_id"])
    scores_by_criterion = {}
    total = None
    if assignment["review_id"]:
        score_rows = query_all(
            """SELECT criterion_id, score FROM review_score WHERE review_id = %s""",
            (assignment["review_id"],),
        )
        scores_by_criterion = {int(row["criterion_id"]): row["score"] for row in score_rows}
        weight_sum = sum(float(c["weight"]) for c in criteria)
        if criteria and weight_sum and len(scores_by_criterion) == len(criteria):
            total = sum(
                float(scores_by_criterion[int(c["criterion_id"])]) / float(c["max_score"]) * float(c["weight"])
                for c in criteria
            ) * 100 / weight_sum
            total = round(total, 2)

    score_pct = {}
    for criterion in criteria:
        value = scores_by_criterion.get(int(criterion["criterion_id"]))
        score_pct[int(criterion["criterion_id"])] = (
            round(float(value) * 100 / float(criterion["max_score"]), 1) if value is not None else 0
        )

    errors = []
    form = {
        "recommendation": "",
        "overall_comment": "",
    }

    if request.method == "POST":
        if assignment["review_id"]:
            flash("This assignment already has a review.", "info")
            return redirect(url_for("assignment_detail", assignment_id=assignment_id))
        if assignment["conflict_flag"]:
            errors.append("This assignment is flagged as a conflict of interest and cannot be scored.")

        form = {
            "recommendation": (request.form.get("recommendation") or "").strip(),
            "overall_comment": (request.form.get("overall_comment") or "").strip(),
        }
        if form["recommendation"] not in ("award", "waitlist", "reject"):
            errors.append("Choose a recommendation.")
        if len(form["overall_comment"]) > 500:
            errors.append("Comment is too long.")

        score_values = []
        if not criteria:
            errors.append("This cycle has no scoring criteria.")
        for criterion in criteria:
            raw = (request.form.get(f"score_{criterion['criterion_id']}") or "").strip()
            value = parse_decimal(raw)
            if value is None or value < Decimal("0") or value > Decimal(str(criterion["max_score"])):
                errors.append(
                    f"Enter a score from 0 to {criterion['max_score']} for {criterion['criterion_name']}."
                )
            else:
                score_values.append((int(criterion["criterion_id"]), value))

        if not errors:
            conn = get_db()
            try:
                conn.begin()
                with conn.cursor() as cur:
                    cur.execute(
                        """INSERT INTO review (assignment_id, recommendation, overall_comment)
                           VALUES (%s, %s, %s)""",
                        (
                            assignment_id,
                            form["recommendation"],
                            form["overall_comment"] or None,
                        ),
                    )
                    review_id = cur.lastrowid
                    cur.executemany(
                        "INSERT INTO review_score (review_id, criterion_id, score) VALUES (%s, %s, %s)",
                        [(review_id, criterion_id, value) for criterion_id, value in score_values],
                    )
                conn.commit()
                flash("Review submitted.", "success")
                return redirect(url_for("assignment_detail", assignment_id=assignment_id))
            except pymysql.MySQLError as exc:
                conn.rollback()
                errors.append(friendly_db_error(exc))

    return render_template(
        "assignment_detail.html",
        assignment=assignment,
        criteria=criteria,
        scores_by_criterion=scores_by_criterion,
        score_pct=score_pct,
        total=total,
        errors=errors,
        form=form,
    )


def register(app):
    @app.route("/assignments")
    @roles_required("reviewer")
    def assignments():
        return _assignments_list()

    @app.route("/assignments/<int:assignment_id>", methods=["GET", "POST"])
    @roles_required("reviewer")
    def assignment_detail(assignment_id):
        return _assignment_detail(assignment_id)

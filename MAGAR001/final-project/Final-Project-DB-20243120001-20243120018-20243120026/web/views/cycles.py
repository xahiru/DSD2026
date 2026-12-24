from __future__ import annotations

from datetime import datetime
from decimal import Decimal

import pymysql
from flask import abort, flash, g, redirect, render_template, request, url_for

from auth import login_required, roles_required
from db import call_proc, query_all, query_one
from helpers import friendly_db_error, parse_decimal
import repository as repo


def _cycles_page():
    role = g.user["role"]
    if role == "student":
        student_id = g.user["student_id"]
        profile = repo.student_profile(student_id)
        cycles = repo.open_cycles_for_student(student_id)
        for cycle in cycles:
            cycle["eligible"] = bool(
                profile
                and float(profile["cgpa"]) >= float(cycle["min_gpa"])
                and int(profile["credits_earned"]) >= int(cycle["min_credits"])
            )
            cycle["criteria"] = repo.list_criteria(cycle["cycle_id"])
            cycle["details"] = repo.get_cycle(cycle["cycle_id"])
        return render_template(
            "cycles_student.html",
            cycles=cycles,
            profile=profile,
            greeting_name=g.user["first_name"],
        )

    view = request.args.get("view", "all")
    if view not in ("all", "active", "past"):
        view = "all"
    all_cycles = repo.list_cycles()
    active_count = sum(1 for c in all_cycles if c["status"] in repo.ACTIVE_STATUSES)
    past_count = sum(1 for c in all_cycles if c["status"] in repo.PAST_STATUSES)
    if view == "active":
        cycles = [c for c in all_cycles if c["status"] in repo.ACTIVE_STATUSES]
    elif view == "past":
        cycles = [c for c in all_cycles if c["status"] in repo.PAST_STATUSES]
    else:
        cycles = all_cycles
    return render_template(
        "cycles.html",
        cycles=cycles,
        view=view,
        active_count=active_count,
        past_count=past_count,
        total_count=len(all_cycles),
        greeting_name=g.user["first_name"],
    )


def _cycle_detail(cycle_id):
    cycle = repo.get_cycle(cycle_id)
    if not cycle:
        abort(404)
    criteria = repo.list_criteria(cycle_id)
    ranking = query_all(
        """SELECT cycle_id, application_id, student_id, student_name,
                  review_count, final_score, rank_no
             FROM v_cycle_ranking
            WHERE cycle_id = %s
            ORDER BY rank_no, application_id""",
        (cycle_id,),
    )
    applications = query_all(
        """SELECT a.application_id, a.student_id, s.full_name AS student_name,
                  a.status, a.submitted_at, a.family_income,
                  sc_res.final_score, sc_res.review_count,
                  aw.award_id, aw.amount AS award_amount, aw.status AS award_status, aw.rank_no
             FROM application a
             JOIN student s ON s.student_id = a.student_id
             LEFT JOIN v_application_score sc_res ON sc_res.application_id = a.application_id
             LEFT JOIN award aw ON aw.application_id = a.application_id
            WHERE a.cycle_id = %s
            ORDER BY (sc_res.final_score IS NULL), sc_res.final_score DESC, a.application_id""",
        (cycle_id,),
    )
    remaining = max(int(cycle["quota"]) - int(cycle["awards_count"]), 0)
    can_allocate = (
        cycle["status"] in ("reviewing", "closed")
        and remaining > 0
        and len(ranking) > 0
        and g.user["role"] in ("committee", "admin")
    )
    return render_template(
        "cycle_detail.html",
        cycle=cycle,
        criteria=criteria,
        ranking=ranking,
        applications=applications,
        remaining=remaining,
        can_allocate=can_allocate,
    )


def _allocate(cycle_id):
    cycle = repo.get_cycle(cycle_id)
    if not cycle:
        abort(404)
    try:
        awarded = call_proc("sp_allocate_scholarships", (cycle_id,))
        if awarded:
            flash(f"Allocated {int(awarded)} award{'s' if int(awarded) != 1 else ''}.", "success")
        else:
            flash("No awards were created. The quota is already filled.", "info")
    except pymysql.MySQLError as exc:
        flash(friendly_db_error(exc), "error")
    return redirect(url_for("cycle_detail", cycle_id=cycle_id))


def _apply(cycle_id):
    student_id = g.user["student_id"]
    cycle = repo.get_cycle(cycle_id)
    if not cycle:
        abort(404)
    criteria = repo.list_criteria(cycle_id)
    profile = repo.student_profile(student_id)

    existing = query_one(
        "SELECT application_id FROM application WHERE student_id = %s AND cycle_id = %s",
        (student_id, cycle_id),
    )
    if existing:
        flash("You already have an application in this cycle.", "info")
        return redirect(url_for("application_detail", application_id=existing["application_id"]))

    if cycle["status"] != "open":
        flash("This cycle is not open for applications.", "error")
        return redirect(url_for("cycles"))

    now = datetime.now()
    in_window = cycle["open_date"] <= now <= cycle["deadline"]
    if not in_window:
        flash("The application window for this cycle is closed.", "error")
        return redirect(url_for("cycles"))

    form = {
        "statement": "",
        "family_income": "",
        "transcript_ref": "docs/app/transcript.pdf",
        "income_ref": "docs/app/income_certificate.pdf",
    }
    errors = []

    if request.method == "POST":
        form["statement"] = (request.form.get("statement") or "").strip()
        form["family_income"] = (request.form.get("family_income") or "").strip()
        form["transcript_ref"] = (request.form.get("transcript_ref") or "").strip()
        form["income_ref"] = (request.form.get("income_ref") or "").strip()

        income = parse_decimal(form["family_income"])
        if not form["statement"]:
            errors.append("Add a short statement.")
        elif len(form["statement"]) > 4000:
            errors.append("Statement is too long.")
        if income is None or income < Decimal("0"):
            errors.append("Enter a valid family income.")
        if not form["transcript_ref"]:
            errors.append("Add a transcript reference.")
        elif len(form["transcript_ref"]) > 255:
            errors.append("Transcript reference is too long.")
        if form["income_ref"] and len(form["income_ref"]) > 255:
            errors.append("Income certificate reference is too long.")

        if not errors:
            try:
                new_id = call_proc(
                    "sp_submit_application",
                    (
                        student_id,
                        cycle_id,
                        form["statement"],
                        income,
                        form["transcript_ref"],
                        form["income_ref"] or None,
                    ),
                )
                flash("Application submitted.", "success")
                return redirect(url_for("application_detail", application_id=int(new_id)))
            except pymysql.MySQLError as exc:
                errors.append(friendly_db_error(exc))

    return render_template(
        "apply.html",
        cycle=cycle,
        criteria=criteria,
        profile=profile,
        form=form,
        errors=errors,
    )


def register(app):
    @app.route("/cycles")
    @login_required
    def cycles():
        role = g.user["role"]
        if role not in ("student", "committee", "admin"):
            abort(403)
        return _cycles_page()

    @app.route("/cycles/<int:cycle_id>")
    @roles_required("committee", "admin")
    def cycle_detail(cycle_id):
        return _cycle_detail(cycle_id)

    @app.route("/cycles/<int:cycle_id>/allocate", methods=["POST"])
    @roles_required("committee", "admin")
    def allocate(cycle_id):
        return _allocate(cycle_id)

    @app.route("/cycles/<int:cycle_id>/apply", methods=["GET", "POST"])
    @roles_required("student")
    def apply(cycle_id):
        return _apply(cycle_id)

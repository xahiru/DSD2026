from __future__ import annotations

from decimal import Decimal

import pymysql
from flask import abort, flash, g, redirect, render_template, request, url_for

from auth import roles_required
from db import call_proc, query_all, query_one
from helpers import friendly_db_error, parse_decimal

AWARD_TABS = [
    ("", "All"),
    ("approved", "Approved"),
    ("pending", "Pending"),
    ("disbursed", "Disbursed"),
]


def _awards_list():
    all_awards = query_all(
        """SELECT * FROM v_finance_awards
            ORDER BY FIELD(status, 'approved', 'pending', 'disbursed', 'cancelled'), award_id DESC"""
    )
    counts = {}
    for row in all_awards:
        counts[row["status"]] = counts.get(row["status"], 0) + 1

    wanted = (request.args.get("status") or "").strip()
    valid = {"approved", "pending", "disbursed"}
    if wanted not in valid:
        wanted = ""
    awards = all_awards if not wanted else [a for a in all_awards if a["status"] == wanted]

    tabs = []
    for value, label in AWARD_TABS:
        tabs.append({
            "value": value,
            "label": label,
            "count": len(all_awards) if value == "" else counts.get(value, 0),
        })

    totals = {
        "total": sum(float(a["amount"] or 0) for a in all_awards),
        "paid": sum(float(a["paid_total"] or 0) for a in all_awards),
        "remaining": sum(float(a["remaining_amount"] or 0) for a in all_awards),
    }

    return render_template(
        "awards.html",
        awards=awards,
        tabs=tabs,
        status=wanted,
        totals=totals,
        total_count=len(all_awards),
    )


def _award_detail(award_id):
    award = query_one("SELECT * FROM v_finance_awards WHERE award_id = %s", (award_id,))
    if not award:
        abort(404)

    disbursements = query_all(
        """SELECT disbursement_id, award_id, installment_no, amount, method, reference_no,
                  scheduled_date, paid_date, status
             FROM disbursement
            WHERE award_id = %s
            ORDER BY installment_no""",
        (award_id,),
    )
    remaining = float(award["remaining_amount"] or 0)
    can_pay = award["status"] == "approved" and remaining > 0.005

    errors = []
    form = {
        "amount": f"{remaining:.2f}",
        "method": "bank_transfer",
        "reference_no": f"REF-WEB-{int(award_id):04d}-{len(disbursements) + 1:02d}",
    }

    if request.method == "POST":
        if not can_pay:
            flash("This award cannot accept another payment.", "info")
            return redirect(url_for("award_detail", award_id=award_id))

        form = {
            "amount": (request.form.get("amount") or "").strip(),
            "method": (request.form.get("method") or "").strip(),
            "reference_no": (request.form.get("reference_no") or "").strip(),
        }
        amount = parse_decimal(form["amount"])
        if amount is None or amount <= Decimal("0"):
            errors.append("Enter a positive payment amount.")
        elif amount > Decimal(str(award["remaining_amount"])):
            errors.append(f"Amount cannot exceed the remaining balance of {float(award['remaining_amount']):,.2f}.")
        if form["method"] not in ("bank_transfer", "cheque", "cash"):
            errors.append("Choose a payment method.")
        if not form["reference_no"]:
            errors.append("Add a payment reference.")
        elif len(form["reference_no"]) > 40:
            errors.append("Reference is too long (max 40 characters).")

        if not errors:
            try:
                call_proc(
                    "sp_disburse_award",
                    (award_id, amount, form["method"], form["reference_no"]),
                )
                flash(f"Payment of ${float(amount):,.2f} recorded.", "success")
                return redirect(url_for("award_detail", award_id=award_id))
            except pymysql.MySQLError as exc:
                errors.append(friendly_db_error(exc))

    paid_pct = round(float(award["paid_total"] or 0) * 100 / float(award["amount"]), 1) if float(award["amount"] or 0) else 0

    return render_template(
        "award_detail.html",
        award=award,
        disbursements=disbursements,
        can_pay=can_pay,
        paid_pct=paid_pct,
        errors=errors,
        form=form,
    )


def register(app):
    @app.route("/awards")
    @roles_required("finance", "admin")
    def awards():
        return _awards_list()

    @app.route("/awards/<int:award_id>", methods=["GET", "POST"])
    @roles_required("finance", "admin")
    def award_detail(award_id):
        return _award_detail(award_id)

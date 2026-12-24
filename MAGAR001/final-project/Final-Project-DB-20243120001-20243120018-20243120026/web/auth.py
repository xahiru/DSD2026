from __future__ import annotations

from functools import wraps
import re
import secrets

import pymysql
from flask import abort, current_app, flash, g, redirect, render_template, request, session, url_for

from db import query_one
from helpers import avatar_initials, first_name, role_label

DEMO_ACCOUNTS = [
    {"role": "Student", "hint": "Krishna", "username": "s20243120001", "password": "Student@123"},
    {"role": "Reviewer", "hint": "Dr. Li", "username": "rev_li", "password": "Reviewer@123"},
    {"role": "Committee", "hint": "Prof. Wang", "username": "com_wang", "password": "Committee@123"},
    {"role": "Finance", "hint": "Ms. Zhao", "username": "fin_zhao", "password": "Finance@123"},
    {"role": "Admin", "hint": "System", "username": "admin_app", "password": "Admin@123"},
]


def csrf_token():
    token = session.get("_csrf")
    if not token:
        token = secrets.token_urlsafe(24)
        session["_csrf"] = token
    return token


def load_user():
    g.user = session.get("user")


def protect_post():
    if request.method != "POST":
        return None
    expected = session.get("_csrf") or ""
    provided = request.form.get("_csrf") or ""
    if not expected or not provided or not secrets.compare_digest(expected, provided):
        abort(400, description="Your session expired. Refresh the page and try again.")
    return None


def login_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if not g.get("user"):
            return redirect(url_for("login", next=request.path))
        return view(*args, **kwargs)

    return wrapped


def roles_required(*roles):
    def decorator(view):
        @wraps(view)
        @login_required
        def wrapped(*args, **kwargs):
            if g.user["role"] not in roles:
                abort(403)
            return view(*args, **kwargs)

        return wrapped

    return decorator


def _check_mysql_login(username, password):
    """Validate credentials by actually opening a MySQL session as that user."""
    try:
        conn = pymysql.connect(
            host=current_app.config["DB_HOST"],
            port=current_app.config["DB_PORT"],
            user=username,
            password=password,
            database=current_app.config["DB_NAME"],
            charset="utf8mb4",
            connect_timeout=5,
            read_timeout=5,
            write_timeout=5,
        )
        conn.close()
        return True, None
    except pymysql.err.OperationalError as exc:
        code = exc.args[0] if exc.args else None
        if code == 1045:
            return False, "Incorrect username or password."
        return False, "Database is not reachable right now."
    except pymysql.MySQLError:
        return False, "Could not sign in right now."


def _build_user(account):
    display_name = account["display_name"]
    display_short = re.sub(r"\s*\([^)]*\)", "", display_name).strip() or display_name
    return {
        "username": account["db_username"],
        "role": account["role_name"],
        "display_name": display_name,
        "display_short": display_short,
        "student_id": account["student_id"],
        "reviewer_id": account["reviewer_id"],
        "initials": avatar_initials(display_name),
        "first_name": first_name(display_name),
    }


def register(app):
    @app.route("/login", methods=["GET", "POST"])
    def login():
        if g.get("user"):
            return redirect(url_for("overview"))

        error = None
        username = ""
        if request.method == "POST":
            username = (request.form.get("username") or "").strip()
            password = request.form.get("password") or ""
            if not username or not password or len(username) > 64:
                error = "Enter your username and password."
            elif len(password) > 256:
                error = "Incorrect username or password."
            else:
                ok, message = _check_mysql_login(username, password)
                if not ok:
                    error = message
                else:
                    account = query_one(
                        """SELECT db_username, display_name, role_name, student_id, reviewer_id
                             FROM app_account
                            WHERE db_username = %s AND is_active = TRUE""",
                        (username,),
                    )
                    if not account:
                        error = "This account is not active in the web portal."
                    else:
                        user = _build_user(account)
                        session.clear()
                        session["user"] = user
                        session["_csrf"] = secrets.token_urlsafe(24)
                        return redirect(url_for("overview"))

        if error:
            flash(error, "error")
        return render_template(
            "login.html",
            demo_accounts=DEMO_ACCOUNTS,
            username=username,
            role_label=role_label,
        )

    @app.route("/logout", methods=["POST"])
    def logout():
        session.clear()
        return redirect(url_for("login"))

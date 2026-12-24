from __future__ import annotations

import os
from datetime import datetime
from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, g, render_template, request

BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")


def create_app():
    app = Flask(__name__)
    app.config.update(
        SECRET_KEY=os.getenv("SECRET_KEY", "grant-local-demo-secret-change-me"),
        DB_HOST=os.getenv("DB_HOST", "127.0.0.1"),
        DB_PORT=int(os.getenv("DB_PORT", "3306")),
        DB_USER=os.getenv("DB_USER", "admin_app"),
        DB_PASSWORD=os.getenv("DB_PASSWORD", "Admin@123"),
        DB_NAME=os.getenv("DB_NAME", "scholarship_db"),
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax",
    )

    from auth import register as register_auth
    from auth import csrf_token, load_user, protect_post, role_label
    from db import close_db
    from helpers import nav_for, register_template_helpers
    from views import applications, awards, cycles, overview, reviews

    app.teardown_appcontext(close_db)
    app.before_request(load_user)
    app.before_request(protect_post)
    register_template_helpers(app)
    register_auth(app)

    for module in (overview, cycles, applications, reviews, awards):
        module.register(app)

    @app.context_processor
    def inject_layout():
        user = g.get("user")
        return {
            "nav_items": nav_for(user["role"]) if user else [],
            "csrf_token": csrf_token,
            "role_label": role_label,
            "current_year": datetime.now().year,
        }

    @app.errorhandler(400)
    def bad_request(error):
        message = getattr(error, "description", None) or "Bad request."
        return render_template("error.html", code=400, title="Bad request", message=message), 400

    @app.errorhandler(403)
    def forbidden(_error):
        return render_template(
            "error.html",
            code=403,
            title="Not available",
            message="This page is not available for your account.",
        ), 403

    @app.errorhandler(404)
    def not_found(_error):
        return render_template(
            "error.html",
            code=404,
            title="Not found",
            message="That page does not exist.",
        ), 404

    @app.errorhandler(500)
    def server_error(_error):
        return render_template(
            "error.html",
            code=500,
            title="Something went wrong",
            message="The request could not be completed. Please try again.",
        ), 500

    return app


app = create_app()

if __name__ == "__main__":
    app.run(
        host="127.0.0.1",
        port=int(os.getenv("PORT", "5050")),
        debug=os.getenv("FLASK_DEBUG") == "1",
    )

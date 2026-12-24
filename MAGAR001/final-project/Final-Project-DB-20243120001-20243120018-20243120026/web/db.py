from __future__ import annotations

import pymysql
from flask import current_app, g


def _connect(**overrides):
    cfg = {
        "host": current_app.config["DB_HOST"],
        "port": current_app.config["DB_PORT"],
        "user": current_app.config["DB_USER"],
        "password": current_app.config["DB_PASSWORD"],
        "database": current_app.config["DB_NAME"],
        "charset": "utf8mb4",
        "cursorclass": pymysql.cursors.DictCursor,
        "autocommit": True,
        "connect_timeout": 6,
        "read_timeout": 20,
        "write_timeout": 20,
    }
    cfg.update(overrides)
    return pymysql.connect(**cfg)


def get_db():
    """Lazy per-request service connection (default: admin_app)."""
    db = g.get("db")
    if db is None or not db.open:
        db = _connect()
        g.db = db
    return db


def close_db(_exc=None):
    db = g.pop("db", None)
    if db is not None and db.open:
        try:
            db.close()
        except Exception:
            pass


def query_all(sql, params=()):
    with get_db().cursor() as cur:
        cur.execute(sql, params)
        return list(cur.fetchall())


def query_one(sql, params=()):
    with get_db().cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchone()


def execute(sql, params=()):
    with get_db().cursor() as cur:
        cur.execute(sql, params)
        return cur.lastrowid


def call_proc(name, in_args, out_var="proc_out"):
    """Call a stored procedure with IN args plus one OUT integer, return the OUT value."""
    conn = get_db()
    with conn.cursor() as cur:
        marks = ", ".join(["%s"] * len(in_args))
        cur.execute(f"CALL {name}({marks}, @{out_var})", tuple(in_args))
        while cur.nextset():
            pass
        cur.execute(f"SELECT @{out_var} AS value")
        row = cur.fetchone()
        return row["value"] if row else None

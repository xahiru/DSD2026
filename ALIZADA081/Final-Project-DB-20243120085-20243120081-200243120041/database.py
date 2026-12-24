"""MySQL connections live for one Flask request."""

import os
from contextlib import contextmanager

import pymysql
from flask import g


def db():
    if "db" not in g:
        g.db = pymysql.connect(
            host=os.getenv("DB_HOST", "127.0.0.1"),
            port=int(os.getenv("DB_PORT", "3306")),
            user=os.getenv("DB_USER", "event_desk"),
            password=os.getenv("DB_PASSWORD", ""),
            database=os.getenv("DB_NAME", "event_ticket_booking"),
            charset="utf8mb4",
            cursorclass=pymysql.cursors.DictCursor,
            autocommit=True,
            connect_timeout=5,
        )
    return g.db


def close_db(_error):
    connection = g.pop("db", None)
    if connection is not None:
        connection.close()


def rows(sql, values=()):
    with db().cursor() as cursor:
        cursor.execute(sql, values)
        return cursor.fetchall()


def one(sql, values=()):
    with db().cursor() as cursor:
        cursor.execute(sql, values)
        return cursor.fetchone()


@contextmanager
def transaction():
    """Group related inserts. The booking procedures manage their own transactions."""
    connection = db()
    connection.begin()
    try:
        with connection.cursor() as cursor:
            yield cursor
        connection.commit()
    except Exception:
        connection.rollback()
        raise


def call(sql, values):
    with db().cursor() as cursor:
        cursor.execute(sql, values)
        # Consume all procedure results before reading an OUT variable on this connection.
        while cursor.nextset():
            pass

"""Database helpers for the Hotel Booking demo.

By default the demo starts its own small MySQL instance on port 3308 and
loads the project SQL files.  Set DB_HOST / DB_PORT / DB_USER / DB_PASSWORD /
DB_NAME to use an existing MySQL server instead.
"""

from __future__ import annotations

import os
import shutil
import socket
import subprocess
import time
from pathlib import Path

import pymysql
from pymysql.cursors import DictCursor

BASE_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = BASE_DIR.parent
SQL_DIR = PROJECT_ROOT / "SQL"
# Runtime data lives outside the project folder.  The project path may contain
# '#' or spaces, which MySQL does not handle well in --datadir.
LOCAL_STATE_DIR = Path.home() / ".hotel_booking_demo"
LOCAL_DATA_DIR = LOCAL_STATE_DIR / "mysql-data"
LOCAL_LOG_FILE = LOCAL_STATE_DIR / "mysqld.log"
LOCAL_PORT = 3308

SQL_FILES = [
    "01_create_database.sql",
    "02_mock_data.sql",
    "04_procedures_triggers.sql",
    "06_security.sql",
]


def load_dotenv() -> None:
    """Read a simple key=value .env file next to app.py, if it exists."""
    env_file = BASE_DIR / ".env"
    if not env_file.exists():
        return
    for raw in env_file.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


def db_config(managed: bool | None = None) -> dict:
    """Return connection settings for PyMySQL."""
    load_dotenv()
    external = bool(os.environ.get("DB_HOST"))
    if managed is None:
        managed = not external
    return {
        "host": os.environ.get("DB_HOST", "127.0.0.1"),
        "port": int(os.environ.get("DB_PORT", LOCAL_PORT if managed else 3306)),
        "user": os.environ.get("DB_USER", "root"),
        "password": os.environ.get("DB_PASSWORD", ""),
        "database": os.environ.get("DB_NAME", "hotel_booking_db"),
        "charset": "utf8mb4",
        "cursorclass": DictCursor,
        "autocommit": True,
        "connect_timeout": 5,
    }


def connect(config: dict | None = None, with_database: bool = True):
    cfg = dict(config or db_config())
    if not with_database:
        cfg.pop("database", None)
    return pymysql.connect(**cfg)


def _port_open(host: str, port: int) -> bool:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.settimeout(0.6)
        return sock.connect_ex((host, port)) == 0


def _find_mysqld() -> Path:
    candidates = []
    # Prefer the stable 8.0 server when both 8.0 and 9.6 are installed.
    # MySQL 9.6 on Windows can leave undo tablespaces behind after --initialize.
    candidates += [
        Path(r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqld.exe"),
        Path(r"C:\Program Files\MySQL\MySQL Server 9.6\bin\mysqld.exe"),
    ]
    which = shutil.which("mysqld")
    if which:
        candidates.append(Path(which))
    candidates += [
        Path(r"C:\tools\mysql\current\bin\mysqld.exe"),
        Path("/usr/sbin/mysqld"),
        Path("/usr/local/mysql/bin/mysqld"),
    ]
    for candidate in candidates:
        if candidate.exists():
            return candidate
    raise RuntimeError(
        "MySQL server (mysqld) was not found. Install MySQL 8.0+ or set DB_HOST "
        "in DatabaseDemo/.env to use an existing server."
    )


def _find_mysql_client(mysqld: Path) -> str:
    sibling = mysqld.parent / ("mysql.exe" if os.name == "nt" else "mysql")
    if sibling.exists():
        return str(sibling)
    found = shutil.which("mysql")
    if not found:
        raise RuntimeError("MySQL command-line client (mysql) was not found.")
    return found


def _wait_for_server(config: dict, timeout: int = 75) -> bool:
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            conn = connect(config, with_database=False)
            conn.close()
            return True
        except Exception:
            time.sleep(0.6)
    return False


def _load_sql(config: dict, mysql_client: str, log) -> None:
    for name in SQL_FILES:
        path = SQL_DIR / name
        if not path.exists():
            raise RuntimeError(f"SQL file missing: {path}")
        cmd = [
            mysql_client,
            "--protocol=TCP",
            f"--host={config['host']}",
            f"--port={config['port']}",
            f"--user={config['user']}",
            "--default-character-set=utf8mb4",
        ]
        if config.get("password"):
            cmd.append(f"--password={config['password']}")
        log(f"  loading {name} ...")
        result = subprocess.run(
            cmd,
            input=path.read_bytes(),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=180,
        )
        if result.returncode != 0:
            err = result.stderr.decode("utf-8", "replace").strip()
            raise RuntimeError(f"Could not load {name}: {err}")


def ensure_database(log=print, manage: bool | None = None):
    """Make sure a MySQL server with the hotel database is ready.

    Returns (config, process_or_none).  When manage is True (or no DB_HOST is
    set), a private server is started on port 3308 if needed.
    """
    config = db_config(managed=manage)
    external = bool(os.environ.get("DB_HOST"))
    if manage is None:
        manage = not external
    if not manage:
        log(f"Using existing MySQL at {config['host']}:{config['port']} ...")
        try:
            conn = connect(config)
            conn.close()
        except Exception as exc:
            raise RuntimeError(
                f"Cannot connect to MySQL at {config['host']}:{config['port']}: {exc}"
            ) from exc
        return config, None

    mysqld = _find_mysqld()
    mysql_client = _find_mysql_client(mysqld)
    process = None

    already_up = _port_open(config["host"], config["port"])
    if already_up:
        if not _wait_for_server(config, timeout=3):
            raise RuntimeError(
                f"Port {config['port']} is already used by another program. "
                "Stop it or set DB_PORT in DatabaseDemo/.env."
            )
        log(f"Reusing MySQL already running on {config['host']}:{config['port']}.")
    else:
        LOCAL_STATE_DIR.mkdir(parents=True, exist_ok=True)
        LOCAL_DATA_DIR.mkdir(parents=True, exist_ok=True)
        initialized = (LOCAL_DATA_DIR / "mysql").exists()
        if not initialized:
            log("First run: creating a private MySQL data folder (about 20 seconds) ...")
            init = subprocess.run(
                [
                    str(mysqld),
                    "--no-defaults",
                    "--initialize-insecure",
                    f"--basedir={mysqld.parent.parent}",
                    f"--datadir={LOCAL_DATA_DIR}",
                    f"--log-error={LOCAL_STATE_DIR / 'init.log'}",
                ],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                timeout=180,
            )
            if init.returncode != 0:
                err = (init.stderr or b"").decode("utf-8", "replace").strip()
                log_text = ""
                if (LOCAL_STATE_DIR / "init.log").exists():
                    log_text = (LOCAL_STATE_DIR / "init.log").read_text(
                        encoding="utf-8", errors="replace"
                    )[-1200:]
                raise RuntimeError(
                    f"MySQL initialization failed. {err or log_text}"
                )

        log(f"Starting private MySQL on {config['host']}:{config['port']} ...")
        creation_flags = 0
        if os.name == "nt":
            creation_flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        process = subprocess.Popen(
            [
                str(mysqld),
                "--no-defaults",
                f"--basedir={mysqld.parent.parent}",
                f"--datadir={LOCAL_DATA_DIR}",
                f"--port={config['port']}",
                "--bind-address=127.0.0.1",
                "--mysqlx=0",
                "--performance-schema=OFF",
                f"--log-error={LOCAL_LOG_FILE}",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            creationflags=creation_flags,
        )
        if not _wait_for_server(config, timeout=75):
            tail = ""
            if LOCAL_LOG_FILE.exists():
                tail = LOCAL_LOG_FILE.read_text(encoding="utf-8", errors="replace")[-1200:]
            raise RuntimeError(f"MySQL did not start in time.\n{tail}")

    log("Loading the hotel SQL files (schema, data, routines, security) ...")
    _load_sql(config, mysql_client, log)
    log("Database is ready.")
    return config, process


def stop_local_server(config: dict | None = None) -> None:
    """Shut down the private MySQL instance cleanly."""
    cfg = config or db_config(managed=True)
    if cfg["host"] not in ("127.0.0.1", "localhost") or int(cfg["port"]) != LOCAL_PORT:
        return
    try:
        conn = connect(cfg, with_database=False)
        with conn.cursor() as cur:
            cur.execute("SHUTDOWN")
        conn.close()
    except Exception:
        pass

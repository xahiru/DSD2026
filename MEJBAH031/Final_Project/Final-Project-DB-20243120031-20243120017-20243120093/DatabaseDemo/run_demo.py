"""Start the Aurelia Hotel demo in one step.

    python run_demo.py

What it does:
  1. Starts a private MySQL server on 127.0.0.1:3308 (first run takes about 20 s).
  2. Loads the project SQL files (schema, mock data, routines, security).
  3. Starts the Flask website on 127.0.0.1:5000 and opens your browser.

Use --no-browser to skip opening the browser.  Set PORT=5050 to pick another
web port.  Set DB_HOST in DatabaseDemo/.env to use your own MySQL server.
"""

from __future__ import annotations

import argparse
import os
import socket
import sys
import threading
import time
import webbrowser

import db


def log(message: str = "") -> None:
    print(message, flush=True)


def pick_port(start: int) -> int:
    for port in range(start, start + 25):
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try:
                sock.bind(("127.0.0.1", port))
                return port
            except OSError:
                continue
    raise RuntimeError("No free web port was found between %d and %d." % (start, start + 24))


def open_browser_later(url: str, delay: float = 1.6) -> None:
    def worker() -> None:
        time.sleep(delay)
        try:
            webbrowser.open(url)
        except Exception:
            pass

    threading.Thread(target=worker, daemon=True).start()


def main() -> int:
    parser = argparse.ArgumentParser(description="Run the Aurelia Hotel demo website.")
    parser.add_argument("--no-browser", action="store_true", help="Do not open the browser.")
    parser.add_argument("--port", type=int, default=None, help="Web port (default 5000 or $PORT).")
    args = parser.parse_args()

    log("")
    log("  AURELIA HOTEL - Hotel Booking demo")
    log("  ----------------------------------------------")

    config, _process = db.ensure_database(log=log)
    managed = not bool(os.environ.get("DB_HOST"))
    env_port = os.environ.get("PORT", "").strip()
    preferred = args.port
    if not preferred:
        preferred = int(env_port) if env_port.isdigit() and int(env_port) > 0 else 5000
    try:
        port = pick_port(preferred)
    except RuntimeError as exc:
        log("ERROR: " + str(exc))
        return 1

    url = f"http://127.0.0.1:{port}"

    import app as webapp

    log("")
    log(f"  Website ready at:  {url}")
    log(f"  Database:          mysql://{config['user']}@{config['host']}:{config['port']}/{config['database']}")
    log("  Stop the demo:     press Ctrl+C in this window")
    log("")

    if not args.no_browser:
        open_browser_later(url)

    try:
        webapp.app.run(host="127.0.0.1", port=port, debug=False, use_reloader=False, threaded=True)
    except KeyboardInterrupt:
        log("\nStopping the demo ...")
    finally:
        if managed:
            log("Shutting down the private MySQL demo server ...")
            db.stop_local_server(config)
            log("Done.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

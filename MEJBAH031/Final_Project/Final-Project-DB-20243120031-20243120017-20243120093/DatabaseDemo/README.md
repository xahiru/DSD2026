# Aurelia Hotel — Hotel Booking & Room Management Demo

A complete demo website for the **Hotel Booking and Room Management System** database.
It uses the real MySQL schema, mock data, stored procedures, triggers, roles and
queries from the `SQL/` folder. Nothing is mocked in the browser: every booking,
check-in, check-out and chart comes from MySQL.

---

## 1. Quick start (recommended)

Requirements on this computer:

- **Python 3.10 or newer** with Flask and PyMySQL
- **MySQL 8.0 or newer** server files (`mysqld` and `mysql` must exist)

From the project root, run these two commands:

```bat
cd DatabaseDemo
python -m pip install -r requirements.txt
python run_demo.py
```

Or simply **double-click `DatabaseDemo/start_demo.bat`**.

Then open:

```
http://127.0.0.1:5000
```

The browser opens by itself. Keep the terminal window open while you present.
Press `Ctrl+C` in that window to stop the demo.

### What `run_demo.py` does for you

1. Starts a **private MySQL server** on `127.0.0.1:3308`. You do not need the
   root password of your normal MySQL service.
2. Loads these SQL files in order: `01_create_database.sql`,
   `02_mock_data.sql`, `04_procedures_triggers.sql`, `06_security.sql`.
3. Starts the Flask website on `127.0.0.1:5000`.
4. Opens the site in your default browser.

The **first run takes about 20 seconds** while it creates the private database
folder. Later runs take about 5 seconds.

The runtime database is stored at `C:\Users\<you>\.hotel_booking_demo` (not in
the project folder). Every start reloads the SQL files, so the demo always begins
with clean data: 30 rooms, 40 guests, 100 bookings and 100 payments.

Useful options:

```bat
python run_demo.py --no-browser      :: do not open the browser
python run_demo.py --port 5050       :: use another web port
```

---

## 2. What to show in the presentation (5-minute demo path)

1. **Overview** — live numbers from the database: 30 rooms, ¥89,110 paid revenue,
   current occupancy, pending payments, revenue chart, room map.
2. **Rooms → Book this room** — pick room 101, choose dates, choose a payment
   method and confirm. The form calls `sp_make_booking()`.
   - The success toast shows the new booking number and total.
   - Try the **same room and same dates again**. MySQL returns
     `Booking failed: room already booked (booking …)`. That is the overlap
     check inside the stored procedure.
3. **Bookings** — find the new booking at the top.
   - Click **Check in**. The `sp_check_in()` procedure runs and the trigger
     changes the room to `Occupied`.
   - Click **Check out**. `sp_check_out()` marks the payment as `Paid`, and the
     trigger changes the room back to `Available`.
   - **Cancel** cancels a booking and refunds its payment in one transaction.
4. **Rooms** — filter by Available / Occupied / Maintenance and by room type.
   Room 305 is under maintenance and cannot be booked.
5. **Guests** — search guests, filter by country, add a new guest.
6. **Insights & Reports** — pictures built from the project queries: Q4 monthly
   revenue, Q10 top guests, Q5 room-type performance, Q8 average stay, Q7 pending
   payments, Q9 rooms never booked, Q11 division query. May 2026 is the peak
   month with ¥25,750.
7. **Database → SQL Workbench** — click any of the 11 saved queries and press
   **Run query**. You can also edit the SQL and run your own read-only
   `SELECT`, `SHOW`, `DESCRIBE` or `EXPLAIN`. Write statements such as `DELETE`
   are blocked on purpose.
8. **Database → Rules that protect the data** — schema, 3 stored procedures,
   2 triggers, 1 function, 3 security roles, index comparisons, and the
   concurrency/recovery results.
9. **Guests → Add guest** — adding the same email twice is rejected by the
   `UNIQUE` constraint.

To reset everything during a talk, stop the terminal (`Ctrl+C`) and run
`python run_demo.py` again. All data returns to the original state.

---

## 3. Pages

| Page | Path | What it does |
|---|---|---|
| Overview | `/` | Live KPIs, revenue chart, room status donut, recent bookings, upcoming stays, room map |
| Rooms | `/rooms` | 30 room cards with photos, filters by status/type, search, "Book this room" |
| Bookings | `/bookings` | All 100 bookings, status tabs, search, create booking, check-in, check-out, cancel |
| Guests | `/guests` | 40 guest cards, search, country filter, add guest |
| Insights | `/insights` | Reports from the project queries with charts and tables |
| Database | `/database` | Schema explorer, SQL Workbench with 11 queries, routines, security roles, index and transaction facts |

The interface works on a projector (1440 px and wider) and on a phone-width
screen (tested at 390 px).

---

## 4. Database details

### Private demo database (default)

| Setting | Value |
|---|---|
| Host | `127.0.0.1` |
| Port | `3308` |
| User | `root` |
| Password | *(empty)* |
| Database | `hotel_booking_db` |

Connect with:

```bat
mysql --protocol=TCP -h 127.0.0.1 -P 3308 -u root hotel_booking_db
```

This server is private to the demo and listens only on localhost. The main
MySQL service on port 3306 is not touched.

### Security accounts created by `06_security.sql`

These accounts exist inside the private demo database and are used to
demonstrate least privilege:

| User | Password | Role | Access |
|---|---|---|---|
| `manager1` | `Mgr#Hotel2026` | Manager | All privileges on `hotel_booking_db` |
| `reception1` | `Rec#Hotel2026` | Receptionist | Daily operations, no `DELETE`, cannot read `staff.password_hash` |
| `report_user` | `Rep#Hotel2026` | Report viewer | `SELECT` on `v_guest_booking_summary` only |

These passwords are for the local classroom demo only. Do not reuse them.

To try the accounts:

```bat
mysql --protocol=TCP -h 127.0.0.1 -P 3308 -u reception1 -pRec#Hotel2026 hotel_booking_db
```

---

## 5. Use your own MySQL server (optional)

If you already loaded `hotel_booking_db` in your normal MySQL on port 3306:

```bat
mysql -u root -p < SQL\01_create_database.sql
mysql -u root -p < SQL\02_mock_data.sql
mysql -u root -p < SQL\04_procedures_triggers.sql
mysql -u root -p < SQL\06_security.sql
```

Then create `DatabaseDemo/.env` (copy `.env.example`) and fill in your details:

```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=hotel_booking_db
PORT=5000
```

Now `python run_demo.py` uses your server and does **not** start the private one.
With this mode, the SQL files are not reloaded automatically; run them yourself
again if you want to reset the data.

The app connects as the user in `.env`. To connect as `reception1` or
`report_user`, that user needs access to the server host and to the procedures.

Optional SQL files you can run by hand for the classroom discussion:

- `SQL/03_queries.sql` — the 11 queries
- `SQL/05_transactions_concurrency.sql` — ACID, rollback, savepoint, two-session test, recovery plan
- `SQL/07_index_performance.sql` — `EXPLAIN` before and after index creation

---

## 6. Troubleshooting

**"Port 3308 is already used by another program."**
Stop the other program, or change the private port. The port is fixed in
`db.py` (`LOCAL_PORT`). If an old demo MySQL is still running, restart Windows
or run:
`"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqladmin.exe" --protocol=TCP -h 127.0.0.1 -P 3308 -u root shutdown`

**"MySQL server (mysqld) was not found."**
Install MySQL Server 8.0+ or add its `bin` folder to `PATH`. If both 8.0 and
another version are installed, the launcher prefers the 8.0 server.

**"No module named flask" or "No module named pymysql".**
Run `python -m pip install -r requirements.txt` inside `DatabaseDemo`.

**Web port 5000 is busy.**
The launcher moves to the next free port and prints the real URL. You can also
set `PORT=5050` or run `python run_demo.py --port 5050`.

**Fonts look plain.**
The site asks Google Fonts for Playfair Display and Plus Jakarta Sans. Without
internet it falls back to Georgia and Segoe UI; everything still works.

**The page says "The front desk hit a problem".**
Check the terminal window: MySQL may have stopped. Press `Ctrl+C` and run
`python run_demo.py` again.

**Start with a completely fresh database.**
Stop the demo, delete the folder `C:\Users\<you>\.hotel_booking_demo`, then run
`python run_demo.py` again (first run takes about 20 seconds).

---

## 7. Project structure

```
DatabaseDemo/
├─ app.py                  Flask routes, page data and JSON API
├─ db.py                   MySQL connection + private demo server launcher
├─ queries.py              The 11 project queries for the SQL Workbench
├─ run_demo.py             One-command start script
├─ start_demo.bat          Double-click start for Windows
├─ requirements.txt        Flask, PyMySQL
├─ .env.example            Template for using your own MySQL
├─ templates/
│  ├─ base.html            Sidebar, top bar, booking modal, confirm dialog
│  ├─ dashboard.html       Overview page
│  ├─ rooms.html           Room board
│  ├─ bookings.html        Bookings table + actions
│  ├─ guests.html          Guest book + add guest modal
│  ├─ insights.html        Reports
│  ├─ database.html        Schema + SQL Workbench + trust layer
│  └─ error.html           404 / 500 page
├─ static/
│  ├─ css/style.css        Full theme, layout and animations
│  ├─ js/app.js            Booking form, filters, actions, workbench, toasts
│  └─ img/                 Local hero and room photos (no internet needed)
└─ README.md
```

The original `SQL/`, `Diagrams/` and `Presentation/` folders are not changed.

---

## 8. Notes and limits

- This is a local classroom demo, not a production site. Flask's built-in server
  is used for simplicity; there is no login screen.
- The SQL Workbench is read-only from the browser. It accepts one `SELECT`,
  `SHOW`, `DESCRIBE` or `EXPLAIN` statement at a time and blocks comments,
  multiple statements and write keywords.
- The demo data is a snapshot from January to August 2026. New bookings use
  dates you choose from today onward, so they appear at the top of the Bookings
  page with booking numbers above 100.
- The revenue report shows January to June 2026, because all mock payments after
  June are still `Pending`.
- Recovery: InnoDB redo/undo logs and the full restore drill were tested in the
  project. Point-in-time recovery with binlog replay is documented in
  `SQL/05_transactions_concurrency.sql` but was not run.
- Tested with Python 3.13.5, Flask 3.1.3, PyMySQL 1.2.4 and MySQL 8.0.45 on
  Windows 11.

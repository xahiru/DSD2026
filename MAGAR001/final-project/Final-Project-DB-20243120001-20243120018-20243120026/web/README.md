# Grant — Scholarship Portal (Web)

A light, editorial web front end for the Scholarship Application & Selection
Management System. It talks to the real MySQL database in `../database/`
(`scholarship_db`) and keeps that folder untouched.

**Stack:** Python 3 · Flask · PyMySQL · Jinja · hand-written CSS/JS
**Design:** light Mercury-inspired fintech look — warm paper background, white
cards, pastel gradient hero panels, Instrument Serif display type, Instrument
Sans UI type, dark pill buttons. Fonts are bundled locally (no CDN needed).

---

## 1. Run it

```powershell
cd web
python -m pip install -r requirements.txt
python app.py
```

Open **http://127.0.0.1:5050**.

MySQL 8.0 must be running with `scholarship_db` built from `../database/sql`
(already set up by `..\database\run_all.ps1`). The defaults in `app.py` match
the demo database; to override, copy `.env.example` to `.env` and edit it.

| Setting | Default | Notes |
|---|---|---|
| `PORT` | `5050` | Flask port (5000 is often occupied on Windows by WSL/Docker) |
| `DB_HOST` / `DB_PORT` | `127.0.0.1` / `3306` | MySQL server |
| `DB_NAME` | `scholarship_db` | Project database |
| `DB_USER` / `DB_PASSWORD` | `admin_app` / `Admin@123` | Service connection used by the Flask backend |
| `SECRET_KEY` | dev value | Set a random string in `.env` for anything beyond local demo |

---

## 2. Demo logins

Tap a role chip on the login screen to fill the credentials. Every login is
**verified against MySQL by actually opening a connection as that user**.

| Portal | Username | Password | Lands on |
|---|---|---|---|
| Student — Magar Krishna | `s20243120001` | `Student@123` | Overview with open cycle, own applications, profile |
| Student — Paudel Sangam | `s20243120018` | `Student@123` | Own data only |
| Reviewer — Dr. Li Ming | `rev_li` | `Reviewer@123` | Review queue, own assignments and scores |
| Committee — Prof. Wang | `com_wang` | `Committee@123` | Cycle watch, ranking, allocation, all applications |
| Finance — Ms. Zhao | `fin_zhao` | `Finance@123` | Outstanding balance, awards, record payment |
| Admin | `admin_app` | `Admin@123` | System overview + all committee/finance pages |

---

## 3. What each portal does

**Student**
- **Overview** — open cycle hero (award, deadline, eligibility check), own
  application stats, academic profile ring (CGPA / credits).
- **Open cycle** — full cycle card with rubric weights and eligibility checks.
- **Apply** — form that calls `sp_submit_application` (validates open cycle,
  window, GPA/credits/income, duplicates; inserts application + documents).
- **Applications** — own application list; detail page with statement,
  documents, status timeline and award if present.

**Reviewer**
- **Overview** — completion ring, average score given, conflict count, recent
  assignments.
- **Assignments** — own assignments (filter all / completed / pending) with
  weighted score; detail page shows the application, rubric and submitted
  review — or the scoring form for an un-reviewed, non-conflicting assignment.

**Committee**
- **Overview** — application mix, under-review count, awards, funds awarded,
  active cycles with quota progress, live ranking for the cycle in focus.
- **Cycles** — all cycles (All / Active / Past), quota progress, cycle detail
  with rubric, ranking and every application; **Allocate awards** button calls
  `sp_allocate_scholarships`.
- **Applications** — searchable, status-filtered list of all 53 applications;
  detail page with documents, reviews (weighted score + criteria bars),
  timeline and award.

**Finance**
- **Overview** — outstanding balance, paid percentage ring, needs-attention
  awards, recent payments.
- **Awards** — filter by Approved / Pending / Disbursed, paid progress bars.
- **Award detail** — amount, paid/committed/remaining, installment history,
  and a **Record payment** form that calls `sp_disburse_award`.

**Admin**
- System overview (students, applications, awards, funds, department totals,
  recent applications) plus the Committee **Cycles / Applications** and
  Finance **Awards** pages.

---

## 4. How it connects to MySQL

- **Login check:** the app opens a short-lived PyMySQL connection using the
  username/password typed by the user. Invalid MySQL credentials are rejected.
  The profile (role, student/reviewer link, display name) is loaded from
  `app_account`.
- **Backend queries:** use one configured service account (`admin_app` by
  default) because the restricted database views filter on the MySQL `USER()`
  of the direct connection. The Flask layer therefore applies the row filters
  itself (`student_id = session student`, `reviewer_id = session reviewer`)
  and gates every route by role.
- **Writes go through the database logic:**
  `sp_submit_application`, `sp_allocate_scholarships`, `sp_disburse_award`
  and direct `review` + `review_score` inserts inside a transaction (with the
  trigger marking the assignment completed).
- **CSRF:** every POST form carries a signed-session token; cross-site form
  posts without it get a 400.
- Works with both the current `scholarship_db` schema and the hardened version
  after re-running `..\database\run_all.ps1` (the app does not depend on the
  new `v_reviewer_scores` view).

> Demo actions such as allocating awards or recording a payment change data,
> just like the SQL demos. To restore the seed state run
> `..\database\run_all.ps1` (needs the MySQL root password).
> The login credentials above are local demo credentials only.

---

## 5. Folder map

```
web/
├─ app.py                 # Flask app factory, error pages, layout globals
├─ auth.py                # MySQL-verified login, roles, CSRF
├─ db.py                  # PyMySQL helpers + stored-procedure OUT helper
├─ repository.py          # Shared cycle / application / score queries
├─ helpers.py             # money/date/status formatting, nav items
├─ requirements.txt
├─ .env.example
├─ views/
│  ├─ overview.py         # role-aware landing dashboard for each portal
│  ├─ cycles.py           # open cycle, cycle detail, apply, allocate
│  ├─ applications.py     # own/all applications, detail, review breakdown
│  ├─ reviews.py          # reviewer assignments, scoring form
│  └─ awards.py           # finance awards, payment form
├─ templates/             # Jinja templates (base + per-role dashboards)
└─ static/
   ├─ css/app.css         # light theme + responsive layout + animation
   ├─ js/app.js           # demo chips, mobile sidebar, toasts, confirms
   ├─ fonts/              # Instrument Sans / Instrument Serif (local woff2)
   └─ img/favicon.svg
```

---

## 6. Short demo script

1. Login as **Student** → Overview shows the open Research Innovation Grant
   (`$4,000`, 19 days left) → **Apply** opens the form → submit (if not already
   applied) → lands on the new application timeline.
2. Logout, login as **Reviewer** → completion ring 9/9 → open an assignment to
   show the weighted review (e.g. 95.80 / 100) and rubric bars.
3. Login as **Committee** → Overview shows 53 applications / 10 under review /
   `$99,000` awarded → open **Cycles → Cycle 9** → ranking shows 95.00, 92.80,
   89.00… → **Allocate 3 awards** (confirm dialog) runs the stored procedure.
4. Login as **Finance** → `$8,500` outstanding / 91% paid → open award #21
   (`$3,000`, `$1,500` paid) → record the remaining `$1,500` payment.
5. Login as **Admin** → system overview and department totals.

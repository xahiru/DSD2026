# Final Project: Scholarship Application & Selection Management System

This is our group final project for the Database Design course. The complete group repository is linked as a Git submodule in the folder `Final-Project-DB-20243120001-20243120018-20243120026`, with its full commit history.

- Repository: https://github.com/magarkrishna/Database-Design-2026-Final-Project
- Commit history: https://github.com/magarkrishna/Database-Design-2026-Final-Project/commits/main

## Team

- **MAGAR KRISHNA (20243120001)** — group leader; database design, stored procedures and triggers, concurrency, indexing, security and web integration
- **PAUDEL SANGAM (20243120018)** — normalization, relational algebra, recovery, security and SQL support
- **LIZA MST SADIA AFRIN (20243120026)** — schema documentation, seed data, query outputs, web walkthrough and evidence

## About the project

The project is a MySQL 8.0 database system for managing scholarship cycles, student applications, document verification, reviewer scoring, quota-based award selection, disbursements, auditing and role-based access. It also includes an optional Flask + MySQL web portal for students, reviewers, the committee, finance and the administrator.

The database code and guides are in `database/`, and the web portal is in `web/`.

## Getting the code

Clone the course repository with submodules:

```bash
git clone --recurse-submodules https://github.com/xahiru/DSD2026.git
```

If you already have a clone, initialise the submodule from the repository root:

```bash
git submodule update --init
```

## Running the project

1. Make sure MySQL 8.0 is running, then rebuild the database. This resets the demo data.

   ```powershell
   cd MAGAR001/final-project/Final-Project-DB-20243120001-20243120018-20243120026/database
   $env:MYSQL_PWD = "<root password>"
   .\run_all.ps1
   ```

2. Start the web portal:

   ```powershell
   cd ../web
   python -m pip install -r requirements.txt
   python app.py
   ```

   Open http://127.0.0.1:5050 and choose a demo role on the login page.

For more detail, see `database/README.md` for the schema, SQL scripts and experiments, and `web/README.md` for the web portal and demo accounts. No `.env` files or local passwords are included in the repository.

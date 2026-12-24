# EventDesk

Event Planning and Ticket Booking System · Database Design and Domestic Database Systems · Yunnan University

EventDesk uses MySQL to keep ticket counts correct when customers and staff book the same event. The Flask app provides a customer shop and a staff dashboard. Staff can create events, book tickets, cancel reservations and verify QR passes.

The [database design](DESIGN.md) covers the schema, normalization and relational algebra. The [demo guide](DEMO.md) covers the SQL queries, locking, role checks, index comparison and backup restore.

## Set up MySQL

Use MySQL 8.0.18 or later in the 8.0 series and Python 3.11 or newer. The project was tested with MySQL 8.0.46 and Python 3.12. Start with an empty local database for the sample data. The scripts use `event_ticket_booking`.

Open each file in MySQL Workbench as the project administrator. Run the complete file in the order below so Workbench reads the procedure delimiters.

| Step | File | Purpose |
| --- | --- | --- |
| 1 | [01_schema.sql](sql/01_schema.sql) | Create the database, seven core tables, date index and catalog view. |
| 2 | [02_routines.sql](sql/02_routines.sql) | Install booking, cancellation and the status audit trigger. |
| 3 | [03_mock_data.sql](sql/03_mock_data.sql) | Load 872 sample records. Skip this step for an existing database. |
| 4 | [05_roles.sql](sql/05_roles.sql) | Grant access to the catalog reader, booking clerk and auditor. |
| 5 | [setup_dashboard.sql](setup_dashboard.sql) | Create staff views and the application role. |
| 6 | [upgrade_store.sql](upgrade_store.sql) | Add customer accounts, payment records, checkout and the views used by passes. |

The web app uses **both** steps 5 and 6. Run the remaining numbered scripts separately for the database demo. Script 07 creates and cancels a booking.

**Existing installation.** Back up first and stop Flask. For the same schema, rerun steps 2, 4, 5 and 6 in order. Replacing procedures can remove their grants. Keep the existing `.env` and signing key. The sample data script leaves existing project rows alone.

## Create the application account

On first setup, run the following in Workbench. Copy the generated password from the first result into `DB_PASSWORD` in your local `.env`. If the account already exists, keep its password and run just the last two statements.

```sql
CREATE USER 'event_desk'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
GRANT 'event_desk_operator' TO 'event_desk'@'localhost';
SET DEFAULT ROLE 'event_desk_operator' TO 'event_desk'@'localhost';
```

## Run on Windows

Open PowerShell in the folder containing `app.py`.

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
.\.venv\Scripts\python.exe -c "import secrets; print(secrets.token_hex(32))"
```

Edit `.env` locally. Use the generated Python value for `SECRET_KEY` and choose a separate staff sign-in password for `APP_PASSWORD`. Quote any password that contains `#` or spaces. Keep the signing key stable so existing QR passes remain valid. Keep passwords, keys and database dumps out of Git.

```powershell
.\.venv\Scripts\python.exe -m flask --app app run --host 127.0.0.1
```

- [Staff dashboard](http://127.0.0.1:5000/login) uses `APP_PASSWORD`.
- [Customer shop](http://127.0.0.1:5000/shop) accepts new customer registrations. Use a private browser window to keep staff and customer sessions separate.

If the app reports MySQL error 1045, check the server, port, account and `DB_PASSWORD`. The database password and dashboard password serve different purposes.

## Test the application

Run the form and access tests without connecting to MySQL.

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

For an end-to-end test, create a future event with five tickets. Register a customer with a new email, reserve two tickets, and copy the code on the pass. Staff should see three tickets left. Verify the code, cancel the booking and verify the old code again. The event should have five tickets available, and the pass should show **Cancelled**.

## Project scope

This is a local course project. The card option simulates a payment without collecting card details. The venue option records the amount due. A QR pass covers the whole booking and checks its current status. The app does not track entry scans or settle real payments.

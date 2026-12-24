# Database demonstration

Use a separate class database with the sample data. Run the SQL tests as a project administrator unless a step specifies the clerk. Use two independent connections for the last-ticket test.

## 1. Check the starting data

After setup, the seven core tables contain 872 rows. The two shop tables start empty. The seed schedules Campus Music Night for the next day and Software Workshop for the day after that. Check the MySQL clock before rehearsing.

```sql
USE event_ticket_booking;
SELECT NOW() AS server_time, event_name, starts_at, ticket_type_id, type_name, available
FROM event_catalog
WHERE ticket_type_id IN (1, 401, 402)
ORDER BY ticket_type_id;
```

The first two rows should show 25 General tickets and 10 VIP tickets for Campus Music Night. The last row is the single ticket for the concurrency test. Once an event has started, the booking procedure rejects new reservations. Use a fresh test database for the numbered examples, or show an earlier cancellation with query 7.

[04_queries.sql](sql/04_queries.sql) includes nine queries. Queries 1, 2 and 6 show the schedule and stock. Queries 3, 5 and 7 cover booking history, unused ticket types and cancellations. Queries 4, 8 and 9 calculate sales, group attendees by ticket count and check inventory.

## 2. Book, cancel and roll back

Run [07_transaction_demo.sql](sql/07_transaction_demo.sql) once. It sets `READ COMMITTED` for this session. Attendee 6 books two General tickets and then cancels. Check the three stock readings, 25 → 23 → 25, and the audit entry from `CONFIRMED` to `CANCELLED`.

To test rollback, run the following statements one at a time. On the sample data, attendee 999999 does not exist. MySQL should reject the booking with a foreign key error and restore the original stock.

```sql
SELECT available FROM ticket_types WHERE ticket_type_id = 1;
CALL book_tickets(999999, 1, 1, @invalid_booking);
SELECT available FROM ticket_types WHERE ticket_type_id = 1;
```

## 3. Compete for the last ticket

Check that `SELECT CONNECTION_ID();` gives different numbers in the two sessions.

**Session A** locks the stock row.

```sql
USE event_ticket_booking;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT available FROM ticket_types WHERE ticket_type_id = 402 FOR UPDATE;
```

**Session B** tries to reserve the same ticket. Leave this statement running.

```sql
USE event_ticket_booking;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
CALL book_tickets(7, 402, 1, @last_booking);
```

1. In A, run `ROLLBACK;` to release the lock. Wait for B to finish.
2. In A, run `CALL book_tickets(8, 402, 1, @second_booking);`. Expect “Insufficient tickets”.
3. In B, run `CALL cancel_booking(@last_booking);` to return the ticket.
4. Run query 9. An empty result means that available stock plus confirmed quantities equals capacity for every type.

The five starting bookings plus the two successful demo bookings give seven booking rows. Cancellations keep those rows for the audit history. Running the demos again or using the website changes the count.

## 4. Check permissions

The administrator can create a dedicated clerk account for this test. Keep the generated password private. Skip the first statement if the account already exists.

```sql
CREATE USER 'event_demo'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
GRANT 'event_booking_clerk' TO 'event_demo'@'localhost';
SET DEFAULT ROLE 'event_booking_clerk' TO 'event_demo'@'localhost';
```

Open a new connection as `event_demo`. Execute each statement separately. The catalog read should succeed. The final two checks should return error 1142. The last statement asks for an update plan without changing any rows.

```sql
SELECT CURRENT_USER(), CURRENT_ROLE();
SELECT * FROM event_ticket_booking.event_catalog LIMIT 3;
SELECT attendee_id FROM event_ticket_booking.attendees LIMIT 0;
EXPLAIN UPDATE event_ticket_booking.ticket_types SET available = available WHERE 1 = 0;
```

## 5. Compare query plans

Run [06_index_comparison.sql](sql/06_index_comparison.sql) as the administrator. Open each `EXPLAIN ANALYZE` result cell to see its plan. With the seed data, the table scan reads 400 events and the index range scan reads one. Both return the same event. Record the actual rows at the scan steps, as timings vary by server.

Run [08_prepared_query.sql](sql/08_prepared_query.sql) to search by a bound event name. An apostrophe in the second sample stays part of the input.

## 6. Restore a backup

Record the booking count and query 9 result. With no schema changes in progress, use PowerShell to write the dump outside the project folder. The command prompts for the administrator password. Choose a fresh file name for each backup.

```powershell
$backup = Join-Path $HOME ("eventdesk-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".sql")
mysqldump -h 127.0.0.1 -P 3306 -u root -p --single-transaction --no-tablespaces --routines --triggers --databases event_ticket_booking --result-file="$backup"
```

The dump carries the original database name and can replace tables. Restore only on a separate empty MySQL server with a suitable definer account. In the MySQL command-line client on that server, use `SOURCE` with the actual path to the copied dump.

```sql
SOURCE /tmp/event_ticket_booking_backup.sql
USE event_ticket_booking;
SELECT COUNT(*) AS booking_rows FROM bookings;
SHOW PROCEDURE STATUS WHERE Db = 'event_ticket_booking';
SHOW TRIGGERS;
```

Compare the count with the source and repeat query 9. The core installation has two booking procedures and the audit trigger. The shop adds `customer_checkout`. User accounts and role grants are separate from this database dump. For web access on the restored server, reapply steps 4–6 and the application account grants from the [README](README.md).

This test checks a logical backup. During crash recovery, InnoDB uses redo to recover changes and undo to roll back unfinished transactions.

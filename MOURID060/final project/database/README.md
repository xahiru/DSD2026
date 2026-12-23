# University Smart Facility database

PostgreSQL 17 implementation for the approved 12-entity ERD. The business
schema remains the original 12 tables and attributes. Separate
`university_security` and `university_crypto` schemas isolate the private
actor-signing key and PostgreSQL cryptographic extension; neither is a business
entity.

## Deliverables and clean-install order

From `E:\DBD`, set secrets in the Windows user environment:

```powershell
# Generate once in a trusted PowerShell session; do not print or commit values.
$bytes = New-Object byte[] 48
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes)
$env:DB_PASSWORD = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
[Environment]::SetEnvironmentVariable('DB_PASSWORD', $env:DB_PASSWORD, 'User')

$actorBytes = New-Object byte[] 32
$rng.GetBytes($actorBytes)
$env:UNIVERSITY_ACTOR_HMAC_KEY = [Convert]::ToBase64String($actorBytes).TrimEnd('=').Replace('+','-').Replace('/','_')
[Environment]::SetEnvironmentVariable('UNIVERSITY_ACTOR_HMAC_KEY', $env:UNIVERSITY_ACTOR_HMAC_KEY, 'User')
```

Compose requires `DB_PASSWORD`; it has no default. PostgreSQL is published
only on `127.0.0.1` at host port `DB_PORT` (default `5433`). For an existing
database whose bootstrap password differs from the new user-scoped secret,
keep the current container running, run
`.\database\security\rotate_admin_password.ps1`, and then run
`docker compose up -d` to recreate it. The helper rotates the bootstrap role
without printing the secret. For a new empty volume, start Compose directly
with `docker compose up -d`. Set passwords for other login roles separately
with `\password` or an external secret manager; never put them in SQL files.

Apply each file to `university_smart_facility` in this order:

1. `schema.sql` — original 12 tables, original keys/FKs/checks, baseline indexes,
   and the pre-existing reservation history trigger.
2. `constraints.sql` — status/priority checks, positive facility quantity, and
   active-reservation GiST exclusion constraint (`btree_gist` extension).
3. `security/actor_identity.sql` — `pgcrypto`, the private signing-key store,
   and security metadata schema.
4. `functions.sql` — signed actor context and transaction-safe reservation and
   cancellation functions.
5. `triggers.sql` — status history and room-capacity enforcement.
6. `indexes.sql` — room/date, maintenance queue, and FK workload indexes.
7. `seed.sql` — repeatable demonstration fixtures.
8. `security/roles.sql` — PostgreSQL database roles.
9. Run `security/provision_actor_key.ps1` from PowerShell after setting the
   Windows user-scoped `UNIVERSITY_ACTOR_HMAC_KEY`. The script provisions
   through the container's local PostgreSQL socket and does not require
   `DB_PASSWORD`; it stores the key only in the restricted
   `university_security` schema and does not print it. Its optional `-Database`
   parameter targets a named isolated database; the default is
   `university_smart_facility`.
10. `security/privileges.sql` — least-privilege grants, RLS, and transfer of
   project-object ownership to the normal administrator login.

The current live database was inspected before application. Additive scripts
preserve existing records; seed corrections only move the six known seeded
completed reservations and their creation times into the past.

To reapply the seed safely, run `seed.sql` again. It uses stable keys and
existence checks; it does not truncate tables. Password values in the seed are
the literal `DEMO-ONLY-NOT-A-VALID-PASSWORD-HASH`; they are not credentials and
must never be used for authentication.

## Reservation rules and function

Allowed values:

- Room status: `AVAILABLE`, `UNAVAILABLE`, `MAINTENANCE`.
- User account status: `ACTIVE`, `INACTIVE`, `SUSPENDED`.
- Reservation status: `PENDING`, `CONFIRMED`, `CANCELLED`, `REJECTED`,
  `COMPLETED`.
- Maintenance request status: `OPEN`, `IN_PROGRESS`, `RESOLVED`, `CLOSED`,
  `CANCELLED`.
- Maintenance priority: `LOW`, `MEDIUM`, `HIGH`, `URGENT`.

The exclusion constraint prevents overlapping half-open intervals for the same
room only while status is `PENDING` or `CONFIRMED`; cancelled, rejected, and
completed rows do not block availability. PostgreSQL's GiST constraint
serializes conflicting concurrent inserts. Capacity triggers lock the room row
while checking attendee count, so capacity changes and reservations cannot
race. Room capacity cannot be lowered below an active booking's attendee count.

The previous `app.current_user_id` setting was forgeable and is no longer
trusted. The backend authenticates the person, then signs the short-lived
`user_id:expiry_epoch` payload using `UNIVERSITY_ACTOR_HMAC_KEY` and HMAC-SHA256.
The database checks that signature against its private key store on every actor
lookup. Tokens expire within five minutes. A custom GUC can still be manually
set by a SQL client, but a forged or changed value fails signature validation.
The application role cannot read the key table.

With node-postgres, the trusted service should sign only the authenticated
server-side user ID, then set the context and make the operation in one
transaction:

```js
import crypto from 'node:crypto';

const expiryEpoch = Math.floor(Date.now() / 1000) + 120;
const signingKey = Buffer.from(
  process.env.UNIVERSITY_ACTOR_HMAC_KEY.replace(/-/g, '+').replace(/_/g, '/'),
  'base64'
);
const signature = crypto
  .createHmac('sha256', signingKey)
  .update(`${authenticatedUserId}:${expiryEpoch}`)
  .digest('hex');
await client.query('BEGIN');
await client.query(
  'SELECT university.set_authenticated_actor($1, $2, $3)',
  [authenticatedUserId, new Date(expiryEpoch * 1000), signature]
);
await client.query(
  'SELECT university.create_reservation($1, $2, $3, $4, $5)',
  [authenticatedUserId, roomId, startAt, endAt, attendeeCount]
);
await client.query('COMMIT');
```

The HMAC key must remain in the trusted service's secret environment and the
private database schema; never pass it to clients. `set_authenticated_actor`
accepts actor ID, expiry timestamp, and hex signature. Missing context returns
no actor; invalid, expired, unknown, or forged context is rejected. Reservation
status changes require a valid actor and are never attributed to the reservation
owner as a fallback. Administrative actions must carry the authenticated
administrator's signed actor ID.

The function validates actor/user, active account, room status, time range,
capacity, and current availability. The exclusion constraint remains the
race-safe final check. `university.cancel_reservation(reservation_id)` cancels
the caller's own pending/confirmed booking; the trigger writes its history.
See `tests/function_tests.sql` and `transactions/reservation_transaction.sql`.

The database account must not be exposed directly to untrusted clients. Student
row-level security limits rows based on a signed, short-lived context; the
signature does not replace backend authentication. Use TLS and keep PostgreSQL
bound to loopback for local development.

## Roles and security

- `university_admin`: existing Docker bootstrap login and cluster
  `SUPERUSER`. PostgreSQL protects the bootstrap superuser and rejected a
  demotion attempt, so do not use this account for application connections.
- `university_db_admin`: separate `LOGIN`, `NOSUPERUSER`, `NOCREATEDB`, and
  `NOCREATEROLE` administrator. It owns the `university` schema, all 12 project
  tables/sequences, and project functions. Its password is configured
  out-of-band in the Windows user environment for the local backend and is not
  stored in project files. Use this role for normal DBeaver database
  administration only when needed.
- `university_student` and `university_technician`: `NOLOGIN` group roles.
  Students see their own profile (never `password_hash`), reservations,
  history, and notifications. Technicians see maintenance assignments and
  room lookups, but not the users/password table.
- `university_app`: separate login for the trusted application; inherits only
  student permissions. Its password is configured out-of-band in the Windows
  user environment for the local backend; rotate it interactively with
  `\password university_app` only when updating the matching secret
  configuration.
- `university_restore_operator`: non-superuser `CREATEDB` login with no
  connection grant to the live application database. Set its password
  interactively before using the restore procedure. Its `CREATEDB` privilege is
  reserved for isolated restore validation.

Use `SET ROLE university_student` or
`SET ROLE university_technician` from an authorized administrator session to
demonstrate group-role restrictions; use a signed actor context for row
policies. See `security/security_tests.sql` and
`tests/actor_identity_tests.sql`.

The Compose file requires `DB_PASSWORD` and publishes PostgreSQL only on
`127.0.0.1`, default host port `5433`. It has no development password fallback.

## SQL injection prevention

Do not concatenate untrusted values into SQL:

```js
// Unsafe: never do this.
const sql = `SELECT * FROM university.rooms WHERE room_type = '${roomType}'`;
```

Bind values through node-postgres (`pg`):

```js
const result = await pool.query(
  `SELECT room_id, room_code
     FROM university.rooms
    WHERE room_type = $1 AND capacity >= $2`,
  [roomType, minimumCapacity]
);
```

For dynamic SQL inside PostgreSQL, bind values with `EXECUTE ... USING`; quote
dynamic identifiers with `format('%I', identifier)`. Never pass a value as an
identifier or interpolate request input. `queries.sql` includes a server-side
`PREPARE` example. The unsafe pattern is
`EXECUTE 'SELECT ... WHERE room_type = ''' || p_room_type || '''';`; the safe
pattern is `EXECUTE 'SELECT ... WHERE room_type = $1' USING p_room_type;`.

## Transactions, ACID, isolation, and recovery

- `transactions/acid_demo.sql`: commit, rollback, savepoint, and rollback-to.
- `transactions/isolation_levels.sql`: READ COMMITTED, REPEATABLE READ, and
  SERIALIZABLE commands.
- `transactions/isolation_walkthrough.md`: two-session snapshots and
  serializable-conflict walkthrough.
- `transactions/reservation_transaction.sql`: atomic booking function call.
- `transactions/maintenance_transaction.sql`: request selection, technician
  assignment, status update, and log insert as one transaction, followed by a
  failed-FK rollback demonstration.
- `transactions/concurrency_demo.md`: two-session overlapping booking test.
- `transactions/recovery_demo.md`: custom-format `pg_dump` and isolated
  `pg_restore` procedure.

Atomicity prevents partial work, consistency is maintained by constraints and
triggers, isolation is selectable per transaction, and durability is provided
by PostgreSQL WAL plus committed backup archives. Serializable conflicts
surface as SQLSTATE `40001`; retry the whole transaction.

## Storage design

PostgreSQL was selected for ACID transactions, mature constraint/locking
support, GiST exclusion constraints, and operational backup/recovery. The
existing `BIGINT GENERATED ALWAYS AS IDENTITY` keys provide compact,
monotonically generated identifiers; foreign keys use the same type. `VARCHAR`
is used for bounded names/status values, `TEXT` for descriptions and opaque
password-hash storage, `INTEGER` for capacities/counts, `BOOLEAN` for read
state, and `TIMESTAMPTZ` for events and reservations. Reservation times are
stored as instants; clients should send timezone-aware ISO-8601 values and
display them in the user's timezone.

Primary-key and unique constraints create supporting indexes. PostgreSQL does
not automatically index referencing foreign-key columns, so explicit B-tree
indexes support reservation/user lookups, unread notifications, maintenance
queues, reservation-history actors, and maintenance-log technicians. The GiST
exclusion index enforces overlap prevention. Indexes add storage and write
cost, so the small mock data set is not evidence of production performance. See
`performance/index_comparison.md`. The indexes on
`reservation_history.changed_by` and `maintenance_logs.technician_id` support
actor/technician history filtering and avoid full child-table scans during
referenced-user deletion checks. PostgreSQL may still choose sequential scans
on the small teaching dataset; see `performance/fk_index_comparison.sql` for
the before/after comparison.

No partitioning is justified for this small teaching database. Use regular
custom-format `pg_dump` backups, keep them outside source control, test
restores into a separate database, and retain a backup before any destructive
migration.

The documented clean-install sequence has been exercised in an isolated
database on this machine. A second physical machine was not available, so
cross-machine reproduction is not claimed.

## Verification commands

Run tests as `university_db_admin` (or the bootstrap account during setup).
Provision the actor key before the function, trigger, or security tests:

```powershell
.\database\security\provision_actor_key.ps1
docker compose exec -T postgres psql -X -U university_db_admin -d university_smart_facility -v ON_ERROR_STOP=1 -f /tmp/database_tests.sql
```

For local files, `docker compose cp .\database\<file>.sql postgres:/tmp/<file>.sql`
then use `docker compose exec -T postgres psql -X -U university_db_admin -d
university_smart_facility -v ON_ERROR_STOP=1 -f /tmp/<file>.sql`.

Test scripts are in `tests/`. `queries.sql` contains 12 reporting/search
queries. Performance plans are in `performance/explain_analyze.sql`.

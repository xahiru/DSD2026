# Database integration

## Existing database contract

The backend targets PostgreSQL 17 database `university_smart_facility`, schema
`university`. It consumes the existing 12 business tables:

| Table | Backend use |
|---|---|
| `roles` | Current role lookup (`STUDENT`, `ADMIN`, `TECHNICIAN`) |
| `users` | Authentication, account state, role, permitted profile fields |
| `buildings`, `floors`, `rooms` | Campus hierarchy, search, availability, administration |
| `facilities`, `room_facilities` | Facility search and room assignments |
| `reservations` | Owner/admin views and existing reservation functions |
| `reservation_history` | Trigger-generated status history |
| `maintenance_requests`, `maintenance_logs` | Reporter/assignee workflow and technician activity |
| `notifications` | Owner-scoped notifications and read state |

The implementation was inspected against the SQL files and live PostgreSQL
catalog. It uses existing `BIGINT` identities as strings, `TIMESTAMPTZ` for
times, constrained status/priority values, existing FKs and the half-open GiST
exclusion rule. It does not issue schema DDL.

## Existing function and trigger interface

The service calls the exact installed interfaces:

```text
university.set_authenticated_actor(
  p_user_id BIGINT,
  p_expires_at TIMESTAMPTZ,
  p_signature TEXT
) RETURNS VOID

university.create_reservation(
  p_user_id BIGINT,
  p_room_id BIGINT,
  p_start_at TIMESTAMPTZ,
  p_end_at TIMESTAMPTZ,
  p_attendee_count INTEGER
) RETURNS BIGINT

university.cancel_reservation(p_reservation_id BIGINT) RETURNS VOID
university.current_actor_id() RETURNS BIGINT
```

Each booking/cancellation/status transaction obtains one `pg` client, issues
`BEGIN`, sets the signed actor through the existing function, performs the
business call/update using parameterized SQL, and commits or rolls back. The
reservation function and GiST exclusion constraint remain the authoritative
capacity and double-booking protections. The existing status trigger writes
`reservation_history` with the verified actor; backend code does not insert
history rows directly.

The backend signs `user_id:expiry_epoch` with HMAC-SHA256, where expiry is
120 seconds in the future (within the database's five-minute maximum). The
key comes from the `UNIVERSITY_ACTOR_HMAC_KEY` Windows user environment and
must match the private verifier key already provisioned in
`university_security.actor_signing_keys`. The value is not passed to any API
client, logged, or stored in source. Any client-supplied actor fields are
rejected or ignored; the user ID comes from the signed JWT subject.

## PostgreSQL role boundaries and limitations

- `university_app` inherits `university_student`; it can read approved
  facility data, read own RLS-filtered user/reservation/history/notification
  rows, mark own notifications read, and execute reservation functions.
- It cannot read `password_hash`, insert users, manage buildings/rooms/
  facilities, or perform technician operations.
- `university_db_admin` is a `NOSUPERUSER` object owner. It is required for
  login/registration and administrative writes because the current database
  does not expose narrower stored procedures/grants for them. It bypasses RLS
  as the table owner (RLS is not forced), so use is separated into an
  `adminPool`, gated by live application roles, and bounded to static,
  parameterized repository queries. The app never connects as the Docker
  bootstrap superuser.
- Technician APIs use the owner pool because the `university_app` login is not
  a member of `university_technician`. Queries explicitly scope records to the
  authenticated reporter/assignee. Only assigned active technicians may add
  logs; the `technician_id` is derived from the authenticated identity.
- The owner pool can read the restricted key table due ownership, but backend
  code never queries it. Signing uses the separately configured environment
  key. Never expose a database pool or query capability to clients.

The above is the least-privilege boundary possible with the existing grants
without changing schema/security objects. If the owner-pool trust boundary is
not acceptable for deployment, the database must first provide narrower
pre-approved grants or security-definer APIs; this backend does not silently
alter them.

## Password storage and auth compatibility

`users.password_hash` is `TEXT NOT NULL`; the live seed contains 38
`DEMO-ONLY-NOT-A-VALID-PASSWORD-HASH` values and no bcrypt hashes. Those demo
accounts cannot authenticate. Registration writes bcrypt cost-12 hashes.
Login uses a dummy bcrypt comparison for missing/invalid-hash accounts and
returns the same generic invalid-credentials response. Password hashes are
never selected by student queries or returned in API payloads.

`university_app` and `university_db_admin` initially had no PostgreSQL login
passwords configured. The local provisioning script generated passwords for
those existing roles and stored them only in the Windows user environment;
the values are not in the repository. Do not use the bootstrap credential
for API traffic.

## Test isolation

Integration tests require a database whose name begins
`university_backend_test_`. `scripts/create-test-database.ps1` initializes a
fresh database with the existing SQL deliverables, provisions only its actor
verification row, and refuses to overwrite an existing DB. The integration
suite enforces that prefix before connecting. It does not use or mutate
`university_smart_facility`.

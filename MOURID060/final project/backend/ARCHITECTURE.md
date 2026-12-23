# Backend architecture

## Request flow

```text
Vanilla JS client
    -> Express security middleware (request ID, Helmet, CORS, JSON limit)
    -> /api/v1 routes
    -> authentication + current database account/role check
    -> Zod request validation
    -> module controller
    -> module service (parameterized SQL / transaction)
    -> node-postgres pool
    -> existing PostgreSQL schema, functions, triggers, constraints, and RLS
    -> consistent JSON response / error handler
```

No ORM is used. Services own SQL; controllers translate HTTP inputs/outputs.
The `auth`, `users`, `buildings`, `floors`, `rooms`, `facilities`,
`reservations`, `maintenance`, `notifications`, and `dashboard` modules each
have route, controller, service, and validation-schema files. Shared concerns
live in `src/config`, `src/middleware`, and `src/utils`.

## Database connection boundaries

Two PostgreSQL pools are configured with independent credentials:

- `university_app`: student-level database grants. It serves signed actor
  lookups, public facility reads, owner-scoped reservations/history, and
  owner-scoped notifications.
- `university_db_admin`: existing non-superuser owner of the business objects.
  The current schema does not expose administrative CRUD/authentication
  functions, and `university_app` cannot read `password_hash`, create users,
  administer facilities, or perform technician writes. The owner pool is
  therefore limited in code to login/registration, administrative APIs, the
  restricted maintenance/availability queries whose RLS grants are
  insufficient, and operations that the app role cannot execute.

`university_db_admin` is not a superuser, but it owns the schema and can bypass
RLS because the existing policies are not `FORCE ROW LEVEL SECURITY`. This is
a significant trust boundary: the backend must remain trusted, every admin
route checks the live application role, and maintenance queries add explicit
owner/assignment filters. There is no generic SQL endpoint. The app pool is
used wherever existing grants permit it. The bootstrap `university_admin`
superuser is never used by the running service.

The admin pool can access the private actor-key schema because it owns it.
Backend code does not read the database key: it signs with the
Windows-user-scoped `UNIVERSITY_ACTOR_HMAC_KEY` and calls the existing
validation function. The symmetric key is also stored in the database's
restricted verifier table as required by that function; it is never sent to
the browser.

## Identity and authorization

1. Login reads `users.password_hash` through the trusted owner pool because
   the application role is deliberately denied that column.
2. The API verifies bcrypt and `account_status`, then issues a short-lived JWT
   with `sub` and random `jti`. The token does not carry an authoritative role.
3. Every authenticated request calls
   `university.set_authenticated_actor(user_id, expires_at, signature)` in a
   short transaction using the app pool. The database verifies the HMAC,
   expiration, and active account; an owner-scoped query then loads the current
   role. This makes role/status changes effective immediately.
4. Each later business transaction requiring RLS or history attribution signs
   the authenticated server-side ID again, sets the context with the existing
   SQL function, and performs the operation on the same connection.
5. Student and administrator API checks use the live `roles.role_name` value.
   The request body cannot choose `user_id`, `role_id`, or actor identity.

Logout revocation is process-local and capped; access tokens expire within an
hour. A shared revocation store is required for multi-instance deployment.

## API modules

| Module | Responsibility |
|---|---|
| Auth | Student registration, login, current profile, logout |
| Users | Self-profile updates; admin user search, profile, role, and status |
| Buildings/Floors | Campus structure reads and admin CRUD |
| Rooms | Search/filter/details/availability, admin CRUD, facility assignment |
| Facilities | Facility reads and admin CRUD |
| Reservations | Database function create/cancel, RLS owner reads, admin status and history |
| Maintenance | Reporter/technician/admin-scoped requests, assignment and technician logs |
| Notifications | Owner-scoped reads/mark-read and admin notification creation |
| Dashboard | Admin aggregate counts |

## API conventions

- Prefix: `/api/v1`; JSON success responses use `{ "data": ..., "meta"?: ... }`.
- Errors use `{ "error": { "code", "message", "requestId" } }`.
- Lists support bounded page/limit pagination; maximum page size is 100.
- IDs remain decimal strings in JavaScript to avoid `BIGINT` precision loss.
- Request bodies are strict Zod objects, unknown keys are rejected, and SQL
  values are passed as `pg` parameters.
- Reservation conflicts return 409, check/capacity validation returns 422,
  authentication errors return 401, and role denial returns 403.

## Compatibility limits

- The database has exactly 12 business tables and no session/refresh-token,
  audit-log-for-all-admin-actions, or password-reset table. This backend does
  not add schema objects or fabricate those capabilities.
- `university_app` has only the documented student grants; login/registration
  and privileged workflows need the existing `university_db_admin` owner.
- The seeded password strings are invalid placeholders, not bcrypt hashes.
- The existing maintenance-log table requires `technician_id`. Only an
  authenticated assigned technician can create a log, avoiding false
  attribution of administrator actions to a technician.
- Logout revocations are local to one process; this is acceptable for local
  development but is not a distributed-session solution.

No database table, column, function, trigger, constraint, or index is changed
by the backend implementation.

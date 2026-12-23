# University Smart Facility backend

Local Node.js/Express REST API for the existing PostgreSQL 17 database. The
backend is JavaScript ES modules, uses `pg` (no ORM), bcrypt, JWT, Zod, Jest,
Supertest, Helmet, and OpenAPI/Swagger. It does not create, migrate, or alter
the business schema.

## Requirements and local startup

- Node.js 20 or newer and npm.
- The existing PostgreSQL container running on `127.0.0.1:5433`.
- Windows user-scoped `DB_PASSWORD` and `UNIVERSITY_ACTOR_HMAC_KEY` already
  provisioned as described by [the database setup guide](../database/README.md).

Install dependencies, then initialize the local backend credentials in
PowerShell:

```powershell
cd E:\DBD\backend
npm install

# Run once only when university_app and university_db_admin have no passwords.
.\scripts\provision-database-logins.ps1

# Start in the background and return after the health check succeeds.
npm run start:local
```

The database-login script creates random credentials for the existing
`university_app` and `university_db_admin` roles, stores them only in the
Windows user environment, and does not print them. It refuses to overwrite
roles that already have passwords. `initialize-local-secrets.ps1` generates a
JWT secret if one is missing. No `.env` file is needed; `.env.example` lists
the supported settings if a local dotenv workflow is preferred. Never commit
`.env` or paste secret values into source files.

The backend binds to `127.0.0.1:3000` by default. It does not use Docker.
`npm start` runs in the foreground and stays attached to its terminal;
`npm run start:local` starts a hidden local process, checks database health,
and returns promptly. For foreground development with automatic restarts when
backend files change, use `npm run dev` (Nodemon). It uses the same environment
variables and database configuration as `npm start`. Use `npm run stop:local`
to stop the managed local process.
Startup logs and the PID file are stored in the ignored `.local-run/` folder.
`DB_PASSWORD` is only the existing bootstrap credential; normal API
connections use the non-superuser `university_app` and `university_db_admin`
roles. Set `CORS_ORIGINS` to the exact browser origins used by the static
frontend. The default list is limited to common localhost development ports.

Endpoints:

- Health: `GET http://127.0.0.1:3000/health` (runs database connectivity
  queries against both pools).
- Swagger UI: `http://127.0.0.1:3000/api-docs`.
- OpenAPI JSON: `http://127.0.0.1:3000/api/v1/openapi.json`.
- API: `http://127.0.0.1:3000/api/v1`.

The server exits with a generic startup error if required secrets or either
database connection is unavailable. It never falls back to the PostgreSQL
superuser.

## Tests

Unit tests:

```powershell
npm run test:unit
```

For PostgreSQL integration tests, create a fresh, disposable database from the
existing SQL deliverables. The script refuses to overwrite any existing
database and only accepts the `university_backend_test_*` name prefix:

```powershell
.\scripts\create-test-database.ps1
$env:DB_NAME = 'university_backend_test_local'
$env:NODE_ENV = 'test'
npm run test:integration
```

The integration test also checks the database name prefix before running.
Tests create accounts and rows only in this isolated database; they do not
connect to `university_smart_facility`. The test database can be removed after
the suite with:

```powershell
docker exec university-facility-db psql -X -U university_admin -d postgres `
  -v ON_ERROR_STOP=1 -c "DROP DATABASE university_backend_test_local WITH (FORCE);"
```

Do not run that cleanup against a database name other than the explicitly
created test database. To run both suites, use `npm test` with the isolated
test database selected.

## Authentication notes

Registration creates `STUDENT` accounts only. The existing demonstration seed
uses the intentionally invalid `DEMO-ONLY-NOT-A-VALID-PASSWORD-HASH` marker,
so those seeded users cannot log in. Register real bcrypt-backed accounts or
provision a test fixture. Passwords are bcrypt-hashed at cost 12 and are never
returned by API responses.

JWTs use HS256, a required secret of at least 32 characters, a configured
issuer/audience, a maximum one-hour lifetime, and a 15-minute default TTL.
Logout revokes the token in this single-process instance until its expiry.
There is no refresh-token table or shared revocation store in the existing
schema; a process restart clears the in-memory revocation list, so access
tokens remain valid only until their short expiry. Use a shared session store
before horizontally scaling.

See [API_DOCUMENTATION.md](./API_DOCUMENTATION.md),
[DATABASE_INTEGRATION.md](./DATABASE_INTEGRATION.md), and
[ARCHITECTURE.md](./ARCHITECTURE.md) for endpoint, security, and database
details.

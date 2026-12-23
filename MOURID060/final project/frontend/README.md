# Campus Facilities frontend

Vanilla HTML, CSS, and JavaScript frontend for the existing REST API. It uses
the Yunnan University color palette and bilingual English / Simplified Chinese
labels. It is an academic project designed for the Yunnan University context,
not an official university platform.

## Run locally

1. Start PostgreSQL and the backend using the instructions in
   [backend README](../backend/README.md).
2. From this directory, run:

   ```powershell
   npm start
   ```

3. Open `http://127.0.0.1:5500`.

The local static server uses Node.js built-ins only. Port 5500 is already in
the backend's development CORS allowlist. No `.env` file or frontend package
installation is required.

Run the frontend unit tests with:

```powershell
npm test
```

## Features

- Student registration/login, room search with building, floor, type, status,
  capacity, and facility filters, availability checks, reservations, history,
  notifications, maintenance reporting, and profile updates.
- Administrator dashboards and CRUD for buildings, floors, rooms, facilities,
  room-facility assignments, users, reservations, and maintenance requests.
- Technician dashboard, assigned maintenance workflow, status updates, and
  work logs.
- Session-scoped bearer token storage, role-aware navigation, responsive
  layouts, and persisted language preference.

The UI reads and writes live data through the existing `/api/v1` endpoints; it
does not contain demo records. The supplied `assets/Yunnan_University_logo.png`
is used in the login and navigation branding and as the site icon. The primary
blue (`#1c3091`) and green (`#316b52`) are sampled from the supplied image; red
is reserved for semantic error and destructive-action states. The project is
designed for the Yunnan University context and is not an official university
platform.

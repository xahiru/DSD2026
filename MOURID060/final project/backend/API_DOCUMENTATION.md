# API documentation

Base URL: `http://127.0.0.1:3000/api/v1`. Except registration/login, requests
require `Authorization: Bearer <JWT>`. Swagger UI is available at
`/api-docs`; its OpenAPI document is `/api/v1/openapi.json`.

Successful JSON responses use `{ "data": value, "meta"?: pagination }`.
Paginated endpoints accept `page` (default 1) and `limit` (default 20, maximum
100). Errors use `{ "error": { "code": "...", "message": "...", "requestId":
"..." } }`.

## Authentication

| Method and path | Required role | Parameters/body | Success |
|---|---|---|---|
| `POST /auth/register` | Public; creates STUDENT only | `full_name`, `email`, `password` (12–72 UTF-8 bytes), optional nullable `student_number` | 201: user summary and bearer token |
| `POST /auth/login` | Public | `email`, `password` | 200: user summary and bearer token |
| `GET /auth/me` | Any authenticated user | None | 200: current active profile and current DB role |
| `POST /auth/logout` | Any authenticated user | None | 204; current-process token revoked until expiry |

Registration and login return no password hash. Disabled accounts are rejected
on every authenticated request. Access tokens default to 15 minutes; the
configured maximum is one hour.

## Campus and room catalogue

| Method and path | Required role | Parameters/body | Success |
|---|---|---|---|
| `GET /buildings` | Authenticated | `page`, `limit`, optional `search` | 200: buildings and total |
| `GET /buildings/:id` | Authenticated | Decimal ID | 200: building |
| `GET /buildings/:id/floors` | Authenticated | Building ID | 200: floors |
| `POST /buildings` | ADMIN | `building_name`, `building_code`, optional `location`, `description` | 201: building |
| `PATCH /buildings/:id` | ADMIN | Any non-empty subset of building fields | 200: updated building |
| `DELETE /buildings/:id` | ADMIN | Building ID | 204; FK conflict returns 409 |
| `GET /floors` | Authenticated | `page`, `limit`, optional `building_id`, `search` | 200: floors |
| `GET /floors/:id` | Authenticated | Floor ID | 200: floor |
| `POST /floors` | ADMIN | `building_id`, `floor_number`, optional `floor_name` | 201: floor |
| `PATCH /floors/:id` | ADMIN | Non-empty subset of floor fields | 200: updated floor |
| `DELETE /floors/:id` | ADMIN | Floor ID | 204; FK conflict returns 409 |
| `GET /rooms` | Authenticated | `page`, `limit`, optional `building_id`, `floor_id`, `room_type`, `status`, `min_capacity`, `search`, comma-separated `facility_ids` (all required) | 200: rooms with facility summaries |
| `GET /rooms/:id` | Authenticated | Room ID | 200: room details and facilities |
| `GET /rooms/:id/availability` | Authenticated | Query: timezone-aware `start_at`, `end_at`, positive `attendee_count` | 200: availability, room status, capacity |
| `POST /rooms` | ADMIN | `floor_id`, `room_name`, `room_code`, `room_type`, positive `capacity`, optional status/description | 201: room |
| `PATCH /rooms/:id` | ADMIN | Non-empty subset of room fields | 200: updated room |
| `DELETE /rooms/:id` | ADMIN | Room ID | 204; related records return 409 |
| `GET /rooms/:id/facilities` | Authenticated | Room ID | 200: assigned facilities |
| `PUT /rooms/:id/facilities` | ADMIN | `{ "facilities": [{ "facility_id": "1", "quantity": 3 }] }`; replaces assignments and quantities atomically; an empty array removes all assignments | 200: assignments |
| `GET /facilities` | Authenticated | `page`, `limit`, optional `search` | 200: facilities |
| `GET /facilities/:id` | Authenticated | Facility ID | 200: facility |
| `POST /facilities` | ADMIN | `facility_name`, optional `description` | 201: facility |
| `PATCH /facilities/:id` | ADMIN | Non-empty subset of facility fields | 200: updated facility |
| `DELETE /facilities/:id` | ADMIN | Facility ID | 204; FK conflict returns 409 |

## Users and reservations

| Method and path | Required role | Parameters/body | Success |
|---|---|---|---|
| `PATCH /users/me` | Authenticated | Optional `full_name`, `email`, `student_number`; at least one | 200: updated own profile |
| `GET /users` | ADMIN | `page`, `limit`, optional `search`, `role`, `status` | 200: user summaries (no hashes) |
| `GET /users/:id` | ADMIN | User ID | 200: user summary |
| `PATCH /users/:id` | ADMIN | Non-empty profile fields | 200: updated user |
| `PATCH /users/:id/status` | ADMIN | `account_status`: ACTIVE, INACTIVE, SUSPENDED | 200; last active admin is protected |
| `PATCH /users/:id/role` | ADMIN | `role_name`: STUDENT, ADMIN, TECHNICIAN | 200; last active admin is protected |
| `POST /reservations` | STUDENT | `room_id`, timezone-aware `start_at`, `end_at`, positive `attendee_count`; no user ID accepted | 201: reservation ID |
| `GET /reservations/my` | STUDENT | `page`, `limit`, optional `status` | 200: own reservations only |
| `GET /reservations` | STUDENT or ADMIN | Pagination; optional `status`, `room_id`, `user_id` (admin filters); students remain owner-scoped | 200: reservations |
| `GET /reservations/:id` | Owner or ADMIN | Reservation ID | 200: reservation; non-owner receives 404 |
| `GET /reservations/:id/history` | Owner or ADMIN | Reservation ID | 200: trigger-generated status history |
| `PATCH /reservations/:id/cancel` | STUDENT owner | Reservation ID | 200: cancelled reservation |
| `PATCH /reservations/:id/status` | ADMIN | `status`: CONFIRMED, CANCELLED, REJECTED, COMPLETED | 200: changed reservation and recorded history |

Reservation creation/cancellation and administrative status transitions use
the existing signed actor interface in a database transaction. PostgreSQL's
existing capacity logic, trigger, and exclusion constraint remain authoritative.
Conflicting bookings return 409; capacity/check violations return 422.

## Maintenance, notifications, and dashboard

| Method and path | Required role | Parameters/body | Success |
|---|---|---|---|
| `GET /maintenance` | STUDENT (own reports), assigned TECHNICIAN, or ADMIN | `page`, `limit`, optional `status`, `priority` | 200: visible requests |
| `POST /maintenance` | STUDENT or ADMIN | `room_id`, `title`, optional `description`, `priority` | 201: OPEN request |
| `GET /maintenance/:id` | Reporter, assigned TECHNICIAN, or ADMIN | Request ID | 200; unauthorized record is 404 |
| `PATCH /maintenance/:id` | Assigned TECHNICIAN or ADMIN | `status`; ADMIN may also set `priority` | 200: updated request |
| `PATCH /maintenance/:id/assign` | ADMIN | `technician_id` (active technician ID or null) | 200: assigned request |
| `GET /maintenance/:id/logs` | Assigned TECHNICIAN or ADMIN | Request ID | 200: activity logs |
| `POST /maintenance/:id/logs` | Assigned TECHNICIAN | `action_description` | 201: log attributed to authenticated technician |
| `GET /notifications` | STUDENT (own) or ADMIN | `page`, `limit`, optional `unread=true\|false` | 200: notifications |
| `POST /notifications` | ADMIN | `user_id`, `title`, `message` | 201: notification |
| `PATCH /notifications/:id/read` | Owner or ADMIN | Notification ID | 200: updated notification; non-owner receives 404 |
| `GET /dashboard/stats` | ADMIN | None | 200: aggregate user, room, reservation, maintenance, notification counts |

## Common errors

- `400 VALIDATION_ERROR` or `INVALID_JSON`: malformed request.
- `401 INVALID_TOKEN`, `INVALID_CREDENTIALS`, or `ACCOUNT_UNAVAILABLE`:
  missing/expired/revoked token, invalid credentials, or inactive account.
- `403 FORBIDDEN`: role/action is not allowed.
- `404 *_NOT_FOUND`: missing or intentionally hidden owner-scoped resource.
- `409 RESERVATION_CONFLICT`, `DUPLICATE_RESOURCE`, `RELATED_RECORD_EXISTS`,
  or `INVALID_STATUS_TRANSITION`: business/database conflict.
- `413 PAYLOAD_TOO_LARGE`, `422 CONSTRAINT_VIOLATION`, `429 RATE_LIMITED`,
  `500 INTERNAL_ERROR`, or `503` database/token service unavailable.

Detailed schemas and bearer authorization are available in the OpenAPI
document served by Swagger UI.

import { adminPool } from '../../config/database.js';

export async function statistics() {
  const result = await adminPool.query(
    `SELECT
       (SELECT count(*)::int FROM university.users WHERE account_status = 'ACTIVE') AS active_users,
       (SELECT count(*)::int FROM university.rooms WHERE status = 'AVAILABLE') AS available_rooms,
       (SELECT count(*)::int FROM university.reservations WHERE status IN ('PENDING', 'CONFIRMED')) AS active_reservations,
       (SELECT count(*)::int FROM university.reservations WHERE status = 'PENDING') AS pending_reservations,
       (SELECT count(*)::int FROM university.maintenance_requests WHERE status IN ('OPEN', 'IN_PROGRESS')) AS open_maintenance_requests,
       (SELECT count(*)::int FROM university.notifications WHERE is_read = FALSE) AS unread_notifications`,
  );
  return result.rows[0];
}

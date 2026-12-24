import { adminPool } from '../../config/database.js';
import { setActorContext } from '../../utils/actor-context.js';
import { HttpError } from '../../utils/http-error.js';
import { withTransaction } from '../../utils/transaction.js';

function visibility(actor) {
  if (actor.role === 'ADMIN') return { clause: '', values: [] };
  if (actor.role === 'TECHNICIAN') return { clause: 'mr.assigned_to = $1', values: [actor.userId] };
  return { clause: 'mr.reported_by = $1', values: [actor.userId] };
}

const select = `SELECT mr.request_id, mr.room_id, rm.room_code, rm.room_name,
                       mr.reported_by, reporter.full_name AS reporter_name,
                       mr.assigned_to, tech.full_name AS technician_name,
                       mr.title, mr.description, mr.priority, mr.status, mr.created_at
                  FROM university.maintenance_requests mr
                  JOIN university.rooms rm USING (room_id)
                  JOIN university.users reporter ON reporter.user_id = mr.reported_by
             LEFT JOIN university.users tech ON tech.user_id = mr.assigned_to`;

export async function list(actor, query) {
  const { clause: accessClause, values } = visibility(actor);
  const filters = accessClause ? [accessClause] : [];
  for (const [column, value] of [['status', query.status], ['priority', query.priority]]) {
    if (value) {
      values.push(value);
      filters.push(`mr.${column} = $${values.length}`);
    }
  }
  const where = filters.length ? `WHERE ${filters.join(' AND ')}` : '';
  const [rows, count] = await Promise.all([
    adminPool.query(
      `${select} ${where}
        ORDER BY CASE mr.priority WHEN 'URGENT' THEN 0 WHEN 'HIGH' THEN 1 WHEN 'MEDIUM' THEN 2 ELSE 3 END,
                 mr.created_at DESC
        LIMIT $${values.length + 1} OFFSET $${values.length + 2}`,
      [...values, query.limit, (query.page - 1) * query.limit],
    ),
    adminPool.query(`SELECT count(*)::int AS total FROM university.maintenance_requests mr ${where}`, values),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id, actor) {
  const access = visibility(actor);
  const idIndex = access.values.length + 1;
  const result = await adminPool.query(
    `${select} WHERE ${access.clause ? `${access.clause} AND ` : ''}mr.request_id = $${idIndex}`,
    [...access.values, id],
  );
  if (!result.rows[0]) throw new HttpError(404, 'MAINTENANCE_NOT_FOUND', 'Maintenance request not found.');
  return result.rows[0];
}

export async function create(actorId, input) {
  return withTransaction(adminPool, async (client) => {
    await setActorContext(client, actorId);
    const result = await client.query(
      `INSERT INTO university.maintenance_requests
         (room_id, reported_by, assigned_to, title, description, priority, status)
       VALUES ($1, $2, NULL, $3, $4, $5, 'OPEN')
       RETURNING request_id, room_id, reported_by, assigned_to, title, description, priority, status, created_at`,
      [input.room_id, actorId, input.title, input.description ?? null, input.priority],
    );
    return result.rows[0];
  });
}

const transitions = {
  OPEN: new Set(['IN_PROGRESS', 'CANCELLED']),
  IN_PROGRESS: new Set(['RESOLVED', 'CANCELLED']),
  RESOLVED: new Set(['IN_PROGRESS', 'CLOSED']),
  CLOSED: new Set(),
  CANCELLED: new Set(),
};

export async function update(id, actor, input) {
  if (actor.role === 'TECHNICIAN' && Object.hasOwn(input, 'priority')) {
    throw new HttpError(403, 'FORBIDDEN', 'Technicians may change request status but not priority.');
  }
  return withTransaction(adminPool, async (client) => {
    await setActorContext(client, actor.userId);
    const values = [id];
    let accessClause = '';
    if (actor.role === 'TECHNICIAN') {
      values.push(actor.userId);
      accessClause = ` AND assigned_to = $${values.length}`;
    }
    const current = await client.query(
      `SELECT request_id, status FROM university.maintenance_requests
        WHERE request_id = $1${accessClause} FOR UPDATE`,
      values,
    );
    if (!current.rows[0]) throw new HttpError(404, 'MAINTENANCE_NOT_FOUND', 'Maintenance request not found.');
    if (input.status && current.rows[0].status !== input.status
        && !transitions[current.rows[0].status]?.has(input.status)) {
      throw new HttpError(409, 'INVALID_STATUS_TRANSITION', 'The maintenance request cannot transition to that status.');
    }
    const updates = [];
    const updateValues = [];
    for (const key of ['status', 'priority']) {
      if (Object.hasOwn(input, key)) {
        updateValues.push(input[key]);
        updates.push(`${key} = $${updateValues.length}`);
      }
    }
    updateValues.push(id);
    const result = await client.query(
      `UPDATE university.maintenance_requests SET ${updates.join(', ')}
        WHERE request_id = $${updateValues.length}
        RETURNING request_id, room_id, reported_by, assigned_to, title, description, priority, status, created_at`,
      updateValues,
    );
    return result.rows[0];
  });
}

export async function assign(id, actorId, technicianId) {
  return withTransaction(adminPool, async (client) => {
    await setActorContext(client, actorId);
    if (technicianId !== null) {
      const technician = await client.query(
        `SELECT u.user_id FROM university.users u
         JOIN university.roles r USING (role_id)
         WHERE u.user_id = $1 AND r.role_name = 'TECHNICIAN' AND u.account_status = 'ACTIVE'`,
        [technicianId],
      );
      if (!technician.rowCount) throw new HttpError(422, 'INVALID_TECHNICIAN', 'An active technician account is required.');
    }
    const result = await client.query(
      `UPDATE university.maintenance_requests SET assigned_to = $2
        WHERE request_id = $1
        RETURNING request_id, room_id, reported_by, assigned_to, title, description, priority, status, created_at`,
      [id, technicianId],
    );
    if (!result.rows[0]) throw new HttpError(404, 'MAINTENANCE_NOT_FOUND', 'Maintenance request not found.');
    return result.rows[0];
  });
}

export async function listLogs(id, actor) {
  const request = await get(id, actor);
  const result = await adminPool.query(
    `SELECT log_id, request_id, technician_id, action_description, created_at
       FROM university.maintenance_logs WHERE request_id = $1 ORDER BY created_at DESC, log_id DESC`,
    [request.request_id],
  );
  return result.rows;
}

export async function addLog(id, actorId, description) {
  return withTransaction(adminPool, async (client) => {
    await setActorContext(client, actorId);
    const request = await client.query(
      `SELECT request_id FROM university.maintenance_requests
        WHERE request_id = $1 AND assigned_to = $2 AND status IN ('IN_PROGRESS', 'RESOLVED')
        FOR UPDATE`,
      [id, actorId],
    );
    if (!request.rowCount) {
      throw new HttpError(404, 'MAINTENANCE_NOT_FOUND', 'Assigned active maintenance request not found.');
    }
    const result = await client.query(
      `INSERT INTO university.maintenance_logs (request_id, technician_id, action_description)
       VALUES ($1, $2, $3)
       RETURNING log_id, request_id, technician_id, action_description, created_at`,
      [id, actorId, description],
    );
    return result.rows[0];
  });
}

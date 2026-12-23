import { adminPool, appPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';
import { withTransaction } from '../../utils/transaction.js';

function buildFilters(query) {
  const values = [];
  const filters = [];
  const add = (sql, value) => {
    values.push(value);
    filters.push(sql.replace('?', `$${values.length}`));
  };
  if (query.building_id) add('b.building_id = ?', query.building_id);
  if (query.floor_id) add('r.floor_id = ?', query.floor_id);
  if (query.room_type) add('r.room_type = ?', query.room_type);
  if (query.status) add('r.status = ?', query.status);
  if (query.min_capacity) add('r.capacity >= ?', query.min_capacity);
  if (query.search) add('(r.room_name ILIKE ? OR r.room_code ILIKE ? OR b.building_name ILIKE ?)', `%${query.search}%`);
  if (query.search) {
    const index = values.length;
    filters[filters.length - 1] = `(r.room_name ILIKE $${index} OR r.room_code ILIKE $${index} OR b.building_name ILIKE $${index})`;
  }
  if (query.facility_ids?.length) {
    values.push(query.facility_ids);
    const index = values.length;
    filters.push(
      `r.room_id IN (
         SELECT rf.room_id FROM university.room_facilities rf
          WHERE rf.facility_id = ANY($${index}::bigint[])
          GROUP BY rf.room_id
         HAVING count(DISTINCT rf.facility_id) = cardinality($${index}::bigint[])
       )`,
    );
  }
  return { values, where: filters.length ? `WHERE ${filters.join(' AND ')}` : '' };
}

const roomSelect = `
  SELECT r.room_id, r.floor_id, f.floor_number, b.building_id, b.building_name,
         r.room_name, r.room_code, r.room_type, r.capacity, r.status, r.description,
         COALESCE(facilities.items, '[]'::json) AS facilities
    FROM university.rooms r
    JOIN university.floors f USING (floor_id)
    JOIN university.buildings b USING (building_id)
    LEFT JOIN LATERAL (
      SELECT json_agg(json_build_object(
        'facility_id', fac.facility_id,
        'facility_name', fac.facility_name,
        'quantity', rf.quantity
      ) ORDER BY fac.facility_name) AS items
        FROM university.room_facilities rf
        JOIN university.facilities fac USING (facility_id)
       WHERE rf.room_id = r.room_id
    ) facilities ON TRUE`;

export async function list(query) {
  const { values, where } = buildFilters(query);
  const limitIndex = values.length + 1;
  const offsetIndex = values.length + 2;
  const pageValues = [...values, query.limit, (query.page - 1) * query.limit];
  const [rows, count] = await Promise.all([
    appPool.query(`${roomSelect} ${where} ORDER BY b.building_name, f.floor_number, r.room_code LIMIT $${limitIndex} OFFSET $${offsetIndex}`, pageValues),
    appPool.query(`SELECT count(*)::int AS total FROM university.rooms r JOIN university.floors f USING (floor_id) JOIN university.buildings b USING (building_id) ${where}`, values),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id) {
  const result = await appPool.query(`${roomSelect} WHERE r.room_id = $1`, [id]);
  if (!result.rows[0]) throw new HttpError(404, 'ROOM_NOT_FOUND', 'Room not found.');
  return result.rows[0];
}

export async function availability(id, input) {
  const result = await adminPool.query(
    `SELECT r.room_id, r.status, r.capacity,
            (r.status = 'AVAILABLE'
             AND r.capacity >= $4
             AND NOT EXISTS (
               SELECT 1 FROM university.reservations existing
                WHERE existing.room_id = r.room_id
                  AND existing.status IN ('PENDING', 'CONFIRMED')
                  AND tstzrange(existing.start_at, existing.end_at, '[)')
                      && tstzrange($2::timestamptz, $3::timestamptz, '[)')
             )) AS available
       FROM university.rooms r WHERE r.room_id = $1`,
    [id, input.start_at, input.end_at, input.attendee_count],
  );
  if (!result.rows[0]) throw new HttpError(404, 'ROOM_NOT_FOUND', 'Room not found.');
  return result.rows[0];
}

export async function create(input) {
  const result = await adminPool.query(
    `INSERT INTO university.rooms (floor_id, room_name, room_code, room_type, capacity, status, description)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING room_id, floor_id, room_name, room_code, room_type, capacity, status, description`,
    [input.floor_id, input.room_name, input.room_code, input.room_type, input.capacity, input.status, input.description ?? null],
  );
  return result.rows[0];
}

export async function update(id, input) {
  const columns = ['floor_id', 'room_name', 'room_code', 'room_type', 'capacity', 'status', 'description'];
  const values = [];
  const assignments = [];
  for (const column of columns) {
    if (Object.hasOwn(input, column)) {
      values.push(input[column]);
      assignments.push(`${column} = $${values.length}`);
    }
  }
  values.push(id);
  const result = await adminPool.query(
    `UPDATE university.rooms SET ${assignments.join(', ')}
      WHERE room_id = $${values.length}
      RETURNING room_id, floor_id, room_name, room_code, room_type, capacity, status, description`,
    values,
  );
  if (!result.rows[0]) throw new HttpError(404, 'ROOM_NOT_FOUND', 'Room not found.');
  return result.rows[0];
}

export async function remove(id) {
  const result = await adminPool.query('DELETE FROM university.rooms WHERE room_id = $1 RETURNING room_id', [id]);
  if (!result.rowCount) throw new HttpError(404, 'ROOM_NOT_FOUND', 'Room not found.');
}

export async function getFacilities(roomId) {
  await get(roomId);
  const result = await appPool.query(
    `SELECT f.facility_id, f.facility_name, f.description, rf.quantity
       FROM university.room_facilities rf
       JOIN university.facilities f USING (facility_id)
      WHERE rf.room_id = $1 ORDER BY f.facility_name`,
    [roomId],
  );
  return result.rows;
}

export async function setFacilities(roomId, facilities) {
  return withTransaction(adminPool, async (client) => {
    const room = await client.query('SELECT room_id FROM university.rooms WHERE room_id = $1 FOR UPDATE', [roomId]);
    if (!room.rowCount) throw new HttpError(404, 'ROOM_NOT_FOUND', 'Room not found.');
    await client.query('DELETE FROM university.room_facilities WHERE room_id = $1', [roomId]);
    if (facilities.length) {
      await client.query(
        `INSERT INTO university.room_facilities (room_id, facility_id, quantity)
         SELECT $1, assigned.facility_id, assigned.quantity
           FROM unnest($2::bigint[], $3::integer[])
                AS assigned(facility_id, quantity)`,
        [roomId, facilities.map((item) => item.facility_id), facilities.map((item) => item.quantity)],
      );
    }
    const result = await client.query(
      `SELECT f.facility_id, f.facility_name, rf.quantity
         FROM university.room_facilities rf JOIN university.facilities f USING (facility_id)
        WHERE rf.room_id = $1 ORDER BY f.facility_name`,
      [roomId],
    );
    return result.rows;
  });
}

import { adminPool, appPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';

export async function list(query) {
  const search = query.search ? `%${query.search}%` : null;
  const values = [search];
  const [rows, count] = await Promise.all([
    appPool.query(
      `SELECT facility_id, facility_name, description FROM university.facilities
        WHERE $1::text IS NULL OR facility_name ILIKE $1
        ORDER BY facility_name LIMIT $2 OFFSET $3`,
      [search, query.limit, (query.page - 1) * query.limit],
    ),
    appPool.query(
      `SELECT count(*)::int AS total FROM university.facilities
        WHERE $1::text IS NULL OR facility_name ILIKE $1`,
      values,
    ),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id) {
  const result = await appPool.query(
    'SELECT facility_id, facility_name, description FROM university.facilities WHERE facility_id = $1',
    [id],
  );
  if (!result.rows[0]) throw new HttpError(404, 'FACILITY_NOT_FOUND', 'Facility not found.');
  return result.rows[0];
}

export async function create(input) {
  const result = await adminPool.query(
    `INSERT INTO university.facilities (facility_name, description)
     VALUES ($1, $2) RETURNING facility_id, facility_name, description`,
    [input.facility_name, input.description ?? null],
  );
  return result.rows[0];
}

export async function update(id, input) {
  const values = [];
  const assignments = [];
  for (const key of ['facility_name', 'description']) {
    if (Object.hasOwn(input, key)) {
      values.push(input[key]);
      assignments.push(`${key} = $${values.length}`);
    }
  }
  values.push(id);
  const result = await adminPool.query(
    `UPDATE university.facilities SET ${assignments.join(', ')}
      WHERE facility_id = $${values.length}
      RETURNING facility_id, facility_name, description`,
    values,
  );
  if (!result.rows[0]) throw new HttpError(404, 'FACILITY_NOT_FOUND', 'Facility not found.');
  return result.rows[0];
}

export async function remove(id) {
  const result = await adminPool.query('DELETE FROM university.facilities WHERE facility_id = $1 RETURNING facility_id', [id]);
  if (!result.rowCount) throw new HttpError(404, 'FACILITY_NOT_FOUND', 'Facility not found.');
}

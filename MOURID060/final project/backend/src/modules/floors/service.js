import { adminPool, appPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';

export async function list(query) {
  const values = [];
  const where = [];
  if (query.building_id) {
    values.push(query.building_id);
    where.push(`f.building_id = $${values.length}`);
  }
  if (query.search) {
    values.push(`%${query.search}%`);
    where.push(`(f.floor_name ILIKE $${values.length} OR b.building_name ILIKE $${values.length})`);
  }
  const clause = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const pageValues = [...values, query.limit, (query.page - 1) * query.limit];
  const [rows, count] = await Promise.all([
    appPool.query(
      `SELECT f.floor_id, f.building_id, b.building_name, f.floor_number, f.floor_name
         FROM university.floors f JOIN university.buildings b USING (building_id)
         ${clause} ORDER BY b.building_name, f.floor_number, f.floor_id
         LIMIT $${values.length + 1} OFFSET $${values.length + 2}`,
      pageValues,
    ),
    appPool.query(
      `SELECT count(*)::int AS total FROM university.floors f
         JOIN university.buildings b USING (building_id) ${clause}`,
      values,
    ),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id) {
  const result = await appPool.query(
    `SELECT f.floor_id, f.building_id, b.building_name, f.floor_number, f.floor_name
       FROM university.floors f JOIN university.buildings b USING (building_id)
      WHERE f.floor_id = $1`,
    [id],
  );
  if (!result.rows[0]) throw new HttpError(404, 'FLOOR_NOT_FOUND', 'Floor not found.');
  return result.rows[0];
}

export async function create(input) {
  const result = await adminPool.query(
    `INSERT INTO university.floors (building_id, floor_number, floor_name)
     VALUES ($1, $2, $3)
     RETURNING floor_id, building_id, floor_number, floor_name`,
    [input.building_id, input.floor_number, input.floor_name ?? null],
  );
  return result.rows[0];
}

export async function update(id, input) {
  const columns = ['building_id', 'floor_number', 'floor_name'];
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
    `UPDATE university.floors SET ${assignments.join(', ')}
      WHERE floor_id = $${values.length}
      RETURNING floor_id, building_id, floor_number, floor_name`,
    values,
  );
  if (!result.rows[0]) throw new HttpError(404, 'FLOOR_NOT_FOUND', 'Floor not found.');
  return result.rows[0];
}

export async function remove(id) {
  const result = await adminPool.query('DELETE FROM university.floors WHERE floor_id = $1 RETURNING floor_id', [id]);
  if (!result.rowCount) throw new HttpError(404, 'FLOOR_NOT_FOUND', 'Floor not found.');
}

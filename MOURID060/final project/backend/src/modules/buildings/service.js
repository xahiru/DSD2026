import { adminPool, appPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';

export async function list(query) {
  const search = query.search ? `%${query.search}%` : null;
  const values = [search, query.limit, (query.page - 1) * query.limit];
  const [rows, count] = await Promise.all([
    appPool.query(
      `SELECT building_id, building_name, building_code, location, description
         FROM university.buildings
        WHERE $1::text IS NULL OR building_name ILIKE $1 OR building_code ILIKE $1
        ORDER BY building_name, building_id
        LIMIT $2 OFFSET $3`,
      values,
    ),
    appPool.query(
      `SELECT count(*)::int AS total FROM university.buildings
        WHERE $1::text IS NULL OR building_name ILIKE $1 OR building_code ILIKE $1`,
      [search],
    ),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id) {
  const result = await appPool.query(
    `SELECT building_id, building_name, building_code, location, description
       FROM university.buildings WHERE building_id = $1`,
    [id],
  );
  if (!result.rows[0]) throw new HttpError(404, 'BUILDING_NOT_FOUND', 'Building not found.');
  return result.rows[0];
}

export async function floors(id) {
  await get(id);
  const result = await appPool.query(
    `SELECT floor_id, building_id, floor_number, floor_name
       FROM university.floors WHERE building_id = $1
      ORDER BY floor_number, floor_id`,
    [id],
  );
  return result.rows;
}

export async function create(input) {
  const result = await adminPool.query(
    `INSERT INTO university.buildings (building_name, building_code, location, description)
     VALUES ($1, $2, $3, $4)
     RETURNING building_id, building_name, building_code, location, description`,
    [input.building_name, input.building_code, input.location ?? null, input.description ?? null],
  );
  return result.rows[0];
}

export async function update(id, input) {
  const columns = { building_name: 'building_name', building_code: 'building_code', location: 'location', description: 'description' };
  const assignments = [];
  const values = [];
  for (const [key, column] of Object.entries(columns)) {
    if (Object.hasOwn(input, key)) {
      values.push(input[key]);
      assignments.push(`${column} = $${values.length}`);
    }
  }
  values.push(id);
  const result = await adminPool.query(
    `UPDATE university.buildings SET ${assignments.join(', ')}
      WHERE building_id = $${values.length}
      RETURNING building_id, building_name, building_code, location, description`,
    values,
  );
  if (!result.rows[0]) throw new HttpError(404, 'BUILDING_NOT_FOUND', 'Building not found.');
  return result.rows[0];
}

export async function remove(id) {
  const result = await adminPool.query('DELETE FROM university.buildings WHERE building_id = $1 RETURNING building_id', [id]);
  if (!result.rowCount) throw new HttpError(404, 'BUILDING_NOT_FOUND', 'Building not found.');
}

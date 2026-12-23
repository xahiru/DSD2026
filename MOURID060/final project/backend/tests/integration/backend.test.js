import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { adminPool, appPool, closePools } from '../../src/config/database.js';
import { app } from '../../src/app.js';
import { config } from '../../src/config/env.js';

let student;
let admin;
let technician;
let studentToken;
let adminToken;
let technicianToken;
let room;
let reservationStart;

async function login(email, password) {
  const response = await request(app).post('/api/v1/auth/login').send({ email, password });
  expect(response.status).toBe(200);
  return response.body.data.access_token;
}

beforeAll(async () => {
  if (!process.env.DB_NAME?.startsWith('university_backend_test_')) {
    throw new Error('Integration tests require a database named university_backend_test_*; refusing to run elsewhere.');
  }
  await Promise.all([adminPool.query('SELECT 1')]);

  const password = 'integration-user-password';
  const passwordHash = await bcrypt.hash(password, 10);
  const roleRows = await adminPool.query(
    "SELECT role_id, role_name FROM university.roles WHERE role_name IN ('STUDENT', 'ADMIN', 'TECHNICIAN')",
  );
  const roleIds = Object.fromEntries(roleRows.rows.map((row) => [row.role_name, row.role_id]));

  async function createFixture(role, email, name) {
    const result = await adminPool.query(
      `INSERT INTO university.users
         (role_id, full_name, email, password_hash, student_number, account_status)
       VALUES ($1, $2, $3, $4, NULL, 'ACTIVE')
       ON CONFLICT (email) DO UPDATE
         SET role_id = EXCLUDED.role_id,
             full_name = EXCLUDED.full_name,
             password_hash = EXCLUDED.password_hash,
             account_status = 'ACTIVE'
       RETURNING user_id`,
      [roleIds[role], name, email, passwordHash],
    );
    return { userId: String(result.rows[0].user_id), email, password };
  }

  student = await createFixture('STUDENT', 'backend-test-student@university.invalid', 'Backend Test Student');
  admin = await createFixture('ADMIN', 'backend-test-admin@university.invalid', 'Backend Test Admin');
  technician = await createFixture('TECHNICIAN', 'backend-test-tech@university.invalid', 'Backend Test Technician');
  studentToken = await login(student.email, student.password);
  adminToken = await login(admin.email, admin.password);
  technicianToken = await login(technician.email, technician.password);

  const roomResult = await adminPool.query(
    `SELECT room_id, capacity FROM university.rooms
      WHERE room_code = 'R116' AND status = 'AVAILABLE'`,
  );
  room = roomResult.rows[0];
  if (!room) throw new Error('Clean-install test fixture room R116 is missing.');
  const futureDays = 1000 + Math.floor(Math.random() * 10_000);
  reservationStart = new Date(Date.now() + futureDays * 24 * 60 * 60 * 1000).toISOString();
});

afterAll(async () => {
  await closePools();
});

describe('backend API integration', () => {
  test('application connection is restricted and password hashes are not selectable', async () => {
    const appRole = await appPool.query('SELECT current_user AS role_name');
    expect(appRole.rows[0].role_name).toBe('university_app');
    await expect(appPool.query('SELECT password_hash FROM university.users LIMIT 1'))
      .rejects.toMatchObject({ code: '42501' });
    const adminRole = await adminPool.query(
      `SELECT r.rolsuper FROM pg_roles r WHERE r.rolname = current_user`,
    );
    expect(adminRole.rows[0].rolsuper).toBe(false);
  });

  test('connectivity, API spec and authentication endpoints work', async () => {
    await request(app).get('/health').expect(200).expect((res) => {
      expect(res.body.data.database).toBe('connected');
    });

    const spec = await request(app).get('/api/v1/openapi.json').expect(200);
    expect(spec.body.paths['/reservations/{id}/history']).toBeDefined();
    expect(spec.body.paths['/rooms/{id}/availability'].get.parameters)
      .toContainEqual(expect.objectContaining({ name: 'id', in: 'path', required: true }));
    await request(app).get('/api-docs').expect(301).expect((res) => {
      expect(res.headers.location).toBe('/api-docs/');
    });
    await request(app).get('/api-docs/').expect(200).expect((res) => {
      expect(res.headers['content-security-policy']).toContain("script-src 'self' 'unsafe-inline'");
    });

    const registered = await request(app).post('/api/v1/auth/register').send({
      full_name: 'Registered Test User',
      email: `registered-${Date.now()}@university.invalid`,
      password: 'a-strong-integration-password',
    }).expect(201);
    expect(registered.body.data.user.role).toBe('STUDENT');
    expect(registered.body.data.user.password_hash).toBeUndefined();
    const hashCheck = await adminPool.query(
      'SELECT password_hash LIKE $1 AS is_bcrypt FROM university.users WHERE user_id = $2',
      ['$2%', registered.body.data.user.user_id],
    );
    expect(hashCheck.rows[0].is_bcrypt).toBe(true);

    await request(app).post('/api/v1/auth/login')
      .send({ email: student.email, password: 'incorrect-password' })
      .expect(401);
    await request(app).get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${studentToken}`)
      .expect(200);
    const tampered = `${studentToken.slice(0, -1)}x`;
    await request(app).get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${tampered}`)
      .expect(401);
    const expired = jwt.sign(
      { sub: student.userId },
      config.JWT_SECRET,
      {
        algorithm: 'HS256',
        issuer: config.JWT_ISSUER,
        audience: config.JWT_AUDIENCE,
        expiresIn: -1,
        jwtid: 'expired-integration-token',
      },
    );
    await request(app).get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${expired}`)
      .expect(401);
    await request(app).post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${studentToken}`)
      .expect(204);
    await request(app).get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${studentToken}`)
      .expect(401);
    studentToken = await login(student.email, student.password);
  });

  test('enforces role access and account status on every authenticated request', async () => {
    await request(app).post('/api/v1/buildings')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ building_name: 'Denied', building_code: 'DENIED' })
      .expect(403);
    await request(app).get('/api/v1/users')
      .set('Authorization', `Bearer ${technicianToken}`)
      .expect(403);

    await adminPool.query(
      "UPDATE university.users SET account_status='SUSPENDED' WHERE user_id=$1",
      [student.userId],
    );
    await request(app).get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${studentToken}`)
      .expect(401);
    await adminPool.query(
      "UPDATE university.users SET account_status='ACTIVE' WHERE user_id=$1",
      [student.userId],
    );
    studentToken = await login(student.email, student.password);
  });

  test('buildings, floors, rooms and facilities support retrieval, filters and admin CRUD', async () => {
    const buildings = await request(app).get('/api/v1/buildings?page=1&limit=5')
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(buildings.body.data.length).toBeGreaterThan(0);

    const buildingId = String(buildings.body.data[0].building_id);
    const floors = await request(app).get(`/api/v1/buildings/${buildingId}/floors`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(Array.isArray(floors.body.data)).toBe(true);

    const filteredRooms = await request(app).get(`/api/v1/rooms?building_id=${buildingId}&status=AVAILABLE&min_capacity=1`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(filteredRooms.body.data.length).toBeGreaterThan(0);

    const injection = await request(app).get('/api/v1/rooms?search=%27%20OR%201%3D1%20--')
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(injection.body.meta.total).toBe(0);

    const adminHeaders = { Authorization: `Bearer ${adminToken}` };
    const building = await request(app).post('/api/v1/buildings').set(adminHeaders).send({
      building_name: 'Integration Building',
      building_code: `INT-${Date.now()}`,
      location: 'Test Campus',
    }).expect(201);
    const floor = await request(app).post('/api/v1/floors').set(adminHeaders).send({
      building_id: building.body.data.building_id,
      floor_number: 77,
      floor_name: 'Integration Floor',
    }).expect(201);
    const createdRoom = await request(app).post('/api/v1/rooms').set(adminHeaders).send({
      floor_id: floor.body.data.floor_id,
      room_name: 'Integration Room',
      room_code: `INT-R-${Date.now()}`,
      room_type: 'STUDY_ROOM',
      capacity: 4,
    }).expect(201);
    const facility = await request(app).post('/api/v1/facilities').set(adminHeaders).send({
      facility_name: `Integration Facility ${Date.now()}`,
      description: 'Test fixture',
    }).expect(201);
    const assignment = await request(app).put(`/api/v1/rooms/${createdRoom.body.data.room_id}/facilities`)
      .set(adminHeaders).send({ facilities: [{ facility_id: String(facility.body.data.facility_id), quantity: 3 }] }).expect(200);
    expect(assignment.body.data).toHaveLength(1);
    expect(assignment.body.data[0].quantity).toBe(3);
    await request(app).get(`/api/v1/rooms/${createdRoom.body.data.room_id}/facilities`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    const facilityFilter = await request(app)
      .get(`/api/v1/rooms?facility_ids=${facility.body.data.facility_id}`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(facilityFilter.body.data.some((item) => String(item.room_id) === String(createdRoom.body.data.room_id))).toBe(true);

    await request(app).patch(`/api/v1/buildings/${building.body.data.building_id}`)
      .set(adminHeaders).send({ location: 'Updated Test Campus' }).expect(200);
    await request(app).patch(`/api/v1/floors/${floor.body.data.floor_id}`)
      .set(adminHeaders).send({ floor_name: 'Updated Integration Floor' }).expect(200);
    await request(app).patch(`/api/v1/rooms/${createdRoom.body.data.room_id}`)
      .set(adminHeaders).send({ capacity: 5 }).expect(200);
    await request(app).patch(`/api/v1/facilities/${facility.body.data.facility_id}`)
      .set(adminHeaders).send({ description: 'Updated fixture' }).expect(200);
    await request(app).put(`/api/v1/rooms/${createdRoom.body.data.room_id}/facilities`)
      .set(adminHeaders).send({ facilities: [] }).expect(200);
    await request(app).delete(`/api/v1/rooms/${createdRoom.body.data.room_id}`).set(adminHeaders).expect(204);
    await request(app).delete(`/api/v1/floors/${floor.body.data.floor_id}`).set(adminHeaders).expect(204);
    await request(app).delete(`/api/v1/buildings/${building.body.data.building_id}`).set(adminHeaders).expect(204);
    await request(app).delete(`/api/v1/facilities/${facility.body.data.facility_id}`).set(adminHeaders).expect(204);
  });

  test('availability, capacity, no-overlap, adjacent booking, cancellation and history use PostgreSQL rules', async () => {
    const start = reservationStart;
    const startMs = Date.parse(start);
    const end = new Date(startMs + 60 * 60 * 1000).toISOString();
    const adjacentEnd = new Date(startMs + 2 * 60 * 60 * 1000).toISOString();
    const availability = await request(app)
      .get(`/api/v1/rooms/${room.room_id}/availability`)
      .query({ start_at: start, end_at: end, attendee_count: 2 })
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(availability.body.data.available).toBe(true);

    await request(app).post('/api/v1/reservations').set('Authorization', `Bearer ${studentToken}`).send({
      room_id: String(room.room_id), start_at: start, end_at: end,
      attendee_count: Number(room.capacity) + 1,
    }).expect(422);

    const first = await request(app).post('/api/v1/reservations').set('Authorization', `Bearer ${studentToken}`).send({
      room_id: String(room.room_id), start_at: start, end_at: end, attendee_count: 2,
    }).expect(201);
    await request(app).post('/api/v1/reservations').set('Authorization', `Bearer ${studentToken}`).send({
      room_id: String(room.room_id), start_at: start, end_at: end, attendee_count: 2,
    }).expect(409);

    const adjacent = await request(app).post('/api/v1/reservations').set('Authorization', `Bearer ${studentToken}`).send({
      room_id: String(room.room_id), start_at: end, end_at: adjacentEnd, attendee_count: 2,
    }).expect(201);
    const unavailable = await request(app)
      .get(`/api/v1/rooms/${room.room_id}/availability`)
      .query({ start_at: start, end_at: end, attendee_count: 2 })
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(unavailable.body.data.available).toBe(false);
    const mine = await request(app).get('/api/v1/reservations/my')
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(mine.body.data.some((item) => String(item.reservation_id) === String(first.body.data.reservation_id))).toBe(true);
    expect(mine.body.data.every((item) => String(item.user_id) === student.userId)).toBe(true);
    const anotherUsersReservation = await adminPool.query(
      'SELECT reservation_id FROM university.reservations WHERE user_id <> $1 LIMIT 1',
      [student.userId],
    );
    if (anotherUsersReservation.rowCount) {
      await request(app).get(`/api/v1/reservations/${anotherUsersReservation.rows[0].reservation_id}`)
        .set('Authorization', `Bearer ${studentToken}`).expect(404);
    }
    await request(app).patch(`/api/v1/reservations/${first.body.data.reservation_id}/cancel`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);

    const history = await request(app).get(`/api/v1/reservations/${first.body.data.reservation_id}/history`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(history.body.data.some((entry) => entry.new_status === 'CANCELLED'
      && String(entry.changed_by) === student.userId)).toBe(true);

    await request(app).patch(`/api/v1/reservations/${adjacent.body.data.reservation_id}/status`)
      .set('Authorization', `Bearer ${adminToken}`).send({ status: 'CONFIRMED' }).expect(200);
    const adminHistory = await request(app).get(`/api/v1/reservations/${adjacent.body.data.reservation_id}/history`)
      .set('Authorization', `Bearer ${adminToken}`).expect(200);
    expect(adminHistory.body.data.some((entry) => entry.new_status === 'CONFIRMED'
      && String(entry.changed_by) === admin.userId)).toBe(true);
  });

  test('maintenance visibility, technician assignment, status changes and logs are enforced', async () => {
    const submitted = await request(app).post('/api/v1/maintenance')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        room_id: String(room.room_id),
        title: 'Integration maintenance request',
        description: 'Fixture for technician workflow',
        priority: 'HIGH',
      }).expect(201);
    const requestId = submitted.body.data.request_id;
    await request(app).get(`/api/v1/maintenance/${requestId}`)
      .set('Authorization', `Bearer ${technicianToken}`).expect(404);
    await request(app).patch(`/api/v1/maintenance/${requestId}/assign`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ technician_id: technician.userId }).expect(200);
    await request(app).patch(`/api/v1/maintenance/${requestId}`)
      .set('Authorization', `Bearer ${technicianToken}`)
      .send({ status: 'IN_PROGRESS' }).expect(200);
    await request(app).patch(`/api/v1/maintenance/${requestId}`)
      .set('Authorization', `Bearer ${technicianToken}`)
      .send({ priority: 'URGENT' }).expect(403);
    await request(app).post(`/api/v1/maintenance/${requestId}/logs`)
      .set('Authorization', `Bearer ${technicianToken}`)
      .send({ action_description: 'Inspected fixture room' }).expect(201);
    const logs = await request(app).get(`/api/v1/maintenance/${requestId}/logs`)
      .set('Authorization', `Bearer ${technicianToken}`).expect(200);
    expect(logs.body.data).toHaveLength(1);
    expect(String(logs.body.data[0].technician_id)).toBe(technician.userId);
  });

  test('notifications are scoped to the current user and dashboard is administrator-only', async () => {
    const inserted = await adminPool.query(
      `INSERT INTO university.notifications (user_id, title, message)
       VALUES ($1, 'Integration notification', 'Unread fixture')
       RETURNING notification_id`,
      [student.userId],
    );
    const notificationId = inserted.rows[0].notification_id;
    const unread = await request(app).get('/api/v1/notifications?unread=true')
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(unread.body.data.some((item) => String(item.notification_id) === String(notificationId))).toBe(true);
    await request(app).patch(`/api/v1/notifications/${notificationId}/read`)
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    const otherUser = await adminPool.query(
      'SELECT user_id FROM university.users WHERE user_id <> $1 LIMIT 1',
      [student.userId],
    );
    const otherNotification = await adminPool.query(
      `INSERT INTO university.notifications (user_id, title, message)
       VALUES ($1, 'Private fixture', 'Belongs to a different user')
       RETURNING notification_id`,
      [otherUser.rows[0].user_id],
    );
    await request(app).patch(`/api/v1/notifications/${otherNotification.rows[0].notification_id}/read`)
      .set('Authorization', `Bearer ${studentToken}`).expect(404);
    const afterRead = await request(app).get('/api/v1/notifications?unread=true')
      .set('Authorization', `Bearer ${studentToken}`).expect(200);
    expect(afterRead.body.data.some((item) => String(item.notification_id) === String(notificationId))).toBe(false);
    await request(app).get('/api/v1/dashboard/stats')
      .set('Authorization', `Bearer ${studentToken}`).expect(403);
    await request(app).get('/api/v1/dashboard/stats')
      .set('Authorization', `Bearer ${adminToken}`).expect(200);
  });

  test('user management omits hashes and role changes take effect immediately', async () => {
    const users = await request(app).get('/api/v1/users?page=1&limit=100')
      .set('Authorization', `Bearer ${adminToken}`).expect(200);
    expect(users.body.data.every((user) => !Object.hasOwn(user, 'password_hash'))).toBe(true);
    await request(app).patch(`/api/v1/users/${student.userId}/role`)
      .set('Authorization', `Bearer ${adminToken}`).send({ role_name: 'TECHNICIAN' }).expect(200);
    await request(app).get('/api/v1/dashboard/stats')
      .set('Authorization', `Bearer ${studentToken}`).expect(403);
    await request(app).patch(`/api/v1/users/${student.userId}/role`)
      .set('Authorization', `Bearer ${adminToken}`).send({ role_name: 'STUDENT' }).expect(200);
    studentToken = await login(student.email, student.password);
  });
});

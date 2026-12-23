const bearer = [{ bearerAuth: [] }];
const ok = {
  '200': { description: 'Successful response.' },
  '400': { description: 'Request validation failed.' },
  '401': { description: 'Authentication required or token invalid.' },
  '403': { description: 'The authenticated role is not permitted.' },
  '404': { description: 'Resource not found.' },
  '409': { description: 'State, uniqueness, or reservation conflict.' },
  '413': { description: 'Request payload exceeds the configured limit.' },
  '422': { description: 'Database or business-rule validation failed.' },
  '429': { description: 'Authentication rate limit exceeded.' },
  '500': { description: 'Unexpected server error.' },
  '503': { description: 'Database or actor-authentication service unavailable.' },
};

function operation(summary, roles, { body, params, query, success = '200', pagination = true } = {}) {
  const responses = { ...ok };
  if (success === '201') {
    delete responses['200'];
    responses['201'] = { description: 'Resource created.' };
  }
  if (success === '204') {
    delete responses['200'];
    responses['204'] = { description: 'Operation completed without a response body.' };
  }
  const parameters = [];
  if (params) {
    parameters.push({ name: 'id', in: 'path', required: true, schema: { type: 'string', pattern: '^[1-9][0-9]*$' } });
  }
  if (query) {
    if (pagination) {
      parameters.push(
        { name: 'page', in: 'query', schema: { type: 'integer', minimum: 1, default: 1 } },
        { name: 'limit', in: 'query', schema: { type: 'integer', minimum: 1, maximum: 100, default: 20 } },
      );
    }
    parameters.push(...query);
  }
  return {
    summary,
    description: `Required role: ${roles}. Responses use { data, meta? } or { error }.`,
    tags: [summary.split(' ')[0]],
    ...(roles === 'Public' ? {} : { security: bearer }),
    ...(parameters.length ? { parameters } : {}),
    ...(body ? {
      requestBody: {
        required: true,
        content: { 'application/json': { schema: { $ref: `#/components/schemas/${body}` } } },
      },
    } : {}),
    responses,
  };
}

export const openapi = {
  openapi: '3.0.3',
  info: {
    title: 'University Smart Facility API',
    version: '1.0.0',
    description: 'REST API backed by the existing PostgreSQL university schema.',
  },
  servers: [{ url: '/api/v1' }],
  components: {
    securitySchemes: {
      bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
    },
    schemas: {
      Login: {
        type: 'object', additionalProperties: false, required: ['email', 'password'],
        properties: { email: { type: 'string', format: 'email' }, password: { type: 'string', minLength: 1, maxLength: 72 } },
      },
      Register: {
        type: 'object', additionalProperties: false, required: ['full_name', 'email', 'password'],
        properties: {
          full_name: { type: 'string', maxLength: 150 }, email: { type: 'string', format: 'email' },
          password: { type: 'string', minLength: 12, maxLength: 72 },
          student_number: { type: 'string', maxLength: 50, nullable: true },
        },
      },
      BuildingCreate: { type: 'object', required: ['building_name', 'building_code'], properties: {
        building_name: { type: 'string', maxLength: 150 }, building_code: { type: 'string', maxLength: 50 },
        location: { type: 'string', nullable: true }, description: { type: 'string', nullable: true },
      } },
      BuildingUpdate: { type: 'object', minProperties: 1, properties: {
        building_name: { type: 'string', maxLength: 150 }, building_code: { type: 'string', maxLength: 50 },
        location: { type: 'string', nullable: true }, description: { type: 'string', nullable: true },
      } },
      FloorCreate: { type: 'object', required: ['building_id', 'floor_number'], properties: {
        building_id: { type: 'string' }, floor_number: { type: 'integer' }, floor_name: { type: 'string', nullable: true },
      } },
      FloorUpdate: { type: 'object', minProperties: 1, properties: {
        building_id: { type: 'string' }, floor_number: { type: 'integer' }, floor_name: { type: 'string', nullable: true },
      } },
      RoomCreate: { type: 'object', required: ['floor_id', 'room_name', 'room_code', 'room_type', 'capacity'], properties: {
        floor_id: { type: 'string' }, room_name: { type: 'string' }, room_code: { type: 'string' },
        room_type: { type: 'string' }, capacity: { type: 'integer', minimum: 1 },
        status: { type: 'string', enum: ['AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE'] }, description: { type: 'string', nullable: true },
      } },
      RoomUpdate: { type: 'object', minProperties: 1, properties: {
        floor_id: { type: 'string' }, room_name: { type: 'string' }, room_code: { type: 'string' },
        room_type: { type: 'string' }, capacity: { type: 'integer', minimum: 1 },
        status: { type: 'string', enum: ['AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE'] }, description: { type: 'string', nullable: true },
      } },
      FacilityCreate: { type: 'object', required: ['facility_name'], properties: {
        facility_name: { type: 'string', maxLength: 100 }, description: { type: 'string', nullable: true },
      } },
      FacilityUpdate: { type: 'object', minProperties: 1, properties: {
        facility_name: { type: 'string', maxLength: 100 }, description: { type: 'string', nullable: true },
      } },
      FacilityAssignment: { type: 'object', required: ['facilities'], properties: {
        facilities: { type: 'array', items: { type: 'object', required: ['facility_id', 'quantity'], properties: {
          facility_id: { type: 'string' }, quantity: { type: 'integer', minimum: 1, maximum: 1000 },
        } } },
      } },
      UserProfileUpdate: { type: 'object', minProperties: 1, properties: {
        full_name: { type: 'string', maxLength: 150 }, email: { type: 'string', format: 'email' },
        student_number: { type: 'string', nullable: true },
      } },
      UserStatus: { type: 'object', required: ['account_status'], properties: {
        account_status: { type: 'string', enum: ['ACTIVE', 'INACTIVE', 'SUSPENDED'] },
      } },
      UserRole: { type: 'object', required: ['role_name'], properties: {
        role_name: { type: 'string', enum: ['STUDENT', 'ADMIN', 'TECHNICIAN'] },
      } },
      ReservationCreate: {
        type: 'object', additionalProperties: false, required: ['room_id', 'start_at', 'end_at', 'attendee_count'],
        properties: {
          room_id: { type: 'string', pattern: '^[1-9][0-9]*$' },
          start_at: { type: 'string', format: 'date-time' }, end_at: { type: 'string', format: 'date-time' },
          attendee_count: { type: 'integer', minimum: 1 },
        },
      },
      ReservationStatus: { type: 'object', required: ['status'], properties: {
        status: { type: 'string', enum: ['CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED'] },
      } },
      MaintenanceCreate: { type: 'object', required: ['room_id', 'title'], properties: {
        room_id: { type: 'string' }, title: { type: 'string', maxLength: 200 },
        description: { type: 'string', nullable: true }, priority: { type: 'string', enum: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'] },
      } },
      MaintenanceUpdate: { type: 'object', minProperties: 1, properties: {
        status: { type: 'string', enum: ['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'CANCELLED'] },
        priority: { type: 'string', enum: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'] },
      } },
      MaintenanceAssignment: { type: 'object', required: ['technician_id'], properties: {
        technician_id: { type: 'string', nullable: true },
      } },
      MaintenanceLog: { type: 'object', required: ['action_description'], properties: {
        action_description: { type: 'string', maxLength: 5000 },
      } },
      NotificationCreate: { type: 'object', required: ['user_id', 'title', 'message'], properties: {
        user_id: { type: 'string' }, title: { type: 'string', maxLength: 200 }, message: { type: 'string' },
      } },
      Error: {
        type: 'object', properties: {
          error: { type: 'object', properties: { code: { type: 'string' }, message: { type: 'string' }, requestId: { type: 'string' } } },
        },
      },
      DataResponse: { type: 'object', properties: { data: {} } },
    },
  },
  paths: {
    '/auth/register': { post: operation('Register student', 'Public', { body: 'Register', success: '201' }) },
    '/auth/login': { post: operation('Login', 'Public', { body: 'Login' }) },
    '/auth/me': { get: operation('Read current profile', 'Any authenticated user') },
    '/auth/logout': { post: operation('Logout', 'Any authenticated user', { success: '204' }) },
    '/buildings': {
      get: operation('List buildings', 'Any authenticated user', { query: [{ name: 'search', in: 'query', schema: { type: 'string' } }] }),
      post: operation('Create building', 'ADMIN', { body: 'BuildingCreate', success: '201' }),
    },
    '/buildings/{id}': {
      get: operation('Read building', 'Any authenticated user', { params: true }),
      patch: operation('Update building', 'ADMIN', { params: true, body: 'BuildingUpdate' }),
      delete: operation('Delete building', 'ADMIN', { params: true, success: '204' }),
    },
    '/buildings/{id}/floors': { get: operation('List building floors', 'Any authenticated user', { params: true }) },
    '/floors': {
      get: operation('List floors', 'Any authenticated user', { query: [{ name: 'building_id', in: 'query', schema: { type: 'string' } }] }),
      post: operation('Create floor', 'ADMIN', { body: 'FloorCreate', success: '201' }),
    },
    '/floors/{id}': {
      get: operation('Read floor', 'Any authenticated user', { params: true }),
      patch: operation('Update floor', 'ADMIN', { params: true, body: 'FloorUpdate' }),
      delete: operation('Delete floor', 'ADMIN', { params: true, success: '204' }),
    },
    '/rooms': {
      get: operation('List rooms', 'Any authenticated user', { query: [
        { name: 'building_id', in: 'query', schema: { type: 'string' } },
        { name: 'floor_id', in: 'query', schema: { type: 'string' } },
        { name: 'room_type', in: 'query', schema: { type: 'string' } },
        { name: 'status', in: 'query', schema: { type: 'string' } },
        { name: 'min_capacity', in: 'query', schema: { type: 'integer' } },
        { name: 'search', in: 'query', schema: { type: 'string' } },
        { name: 'facility_ids', in: 'query', schema: { type: 'string', example: '1,2' } },
      ] }),
      post: operation('Create room', 'ADMIN', { body: 'RoomCreate', success: '201' }),
    },
    '/rooms/{id}': {
      get: operation('Read room', 'Any authenticated user', { params: true }),
      patch: operation('Update room', 'ADMIN', { params: true, body: 'RoomUpdate' }),
      delete: operation('Delete room', 'ADMIN', { params: true, success: '204' }),
    },
    '/rooms/{id}/availability': {
      get: operation('Check room availability', 'Any authenticated user', { params: true, pagination: false, query: [
        { name: 'start_at', in: 'query', required: true, schema: { type: 'string', format: 'date-time' } },
        { name: 'end_at', in: 'query', required: true, schema: { type: 'string', format: 'date-time' } },
        { name: 'attendee_count', in: 'query', required: true, schema: { type: 'integer', minimum: 1 } },
      ] }),
    },
    '/rooms/{id}/facilities': {
      get: operation('List room facilities', 'Any authenticated user', { params: true }),
      put: operation('Replace room facilities', 'ADMIN', { params: true, body: 'FacilityAssignment' }),
    },
    '/facilities': {
      get: operation('List facilities', 'Any authenticated user', { query: [{ name: 'search', in: 'query', schema: { type: 'string' } }] }),
      post: operation('Create facility', 'ADMIN', { body: 'FacilityCreate', success: '201' }),
    },
    '/facilities/{id}': {
      get: operation('Read facility', 'Any authenticated user', { params: true }),
      patch: operation('Update facility', 'ADMIN', { params: true, body: 'FacilityUpdate' }),
      delete: operation('Delete facility', 'ADMIN', { params: true, success: '204' }),
    },
    '/users': { get: operation('List users', 'ADMIN', { query: [
      { name: 'search', in: 'query', schema: { type: 'string' } },
      { name: 'role', in: 'query', schema: { type: 'string', enum: ['STUDENT', 'ADMIN', 'TECHNICIAN'] } },
      { name: 'status', in: 'query', schema: { type: 'string', enum: ['ACTIVE', 'INACTIVE', 'SUSPENDED'] } },
    ] }) },
    '/users/me': { patch: operation('Update own profile', 'Any authenticated user', { body: 'UserProfileUpdate' }) },
    '/users/{id}': {
      get: operation('Read user', 'ADMIN', { params: true }),
      patch: operation('Update user profile', 'ADMIN', { params: true, body: 'UserProfileUpdate' }),
    },
    '/users/{id}/status': { patch: operation('Update account status', 'ADMIN', { params: true, body: 'UserStatus' }) },
    '/users/{id}/role': { patch: operation('Update account role', 'ADMIN', { params: true, body: 'UserRole' }) },
    '/reservations': {
      get: operation('List reservations', 'STUDENT or ADMIN', { query: [
        { name: 'status', in: 'query', schema: { type: 'string' } },
        { name: 'room_id', in: 'query', schema: { type: 'string' } },
        { name: 'user_id', in: 'query', schema: { type: 'string' } },
      ] }),
      post: operation('Create reservation', 'STUDENT', { body: 'ReservationCreate', success: '201' }),
    },
    '/reservations/my': { get: operation('List own reservations', 'STUDENT', { query: [{ name: 'status', in: 'query', schema: { type: 'string' } }] }) },
    '/reservations/{id}': { get: operation('Read reservation', 'Owner or ADMIN', { params: true }) },
    '/reservations/{id}/history': { get: operation('Read reservation history', 'Owner or ADMIN', { params: true }) },
    '/reservations/{id}/cancel': { patch: operation('Cancel own reservation', 'STUDENT', { params: true }) },
    '/reservations/{id}/status': { patch: operation('Set reservation status', 'ADMIN', { params: true, body: 'ReservationStatus' }) },
    '/maintenance': {
      get: operation('List maintenance requests', 'Owner, assigned TECHNICIAN, or ADMIN', { query: [
        { name: 'status', in: 'query', schema: { type: 'string' } },
        { name: 'priority', in: 'query', schema: { type: 'string' } },
      ] }),
      post: operation('Submit maintenance request', 'STUDENT or ADMIN', { body: 'MaintenanceCreate', success: '201' }),
    },
    '/maintenance/{id}': {
      get: operation('Read maintenance request', 'Owner, assigned TECHNICIAN, or ADMIN', { params: true }),
      patch: operation('Update maintenance request', 'Assigned TECHNICIAN or ADMIN', { params: true, body: 'MaintenanceUpdate' }),
    },
    '/maintenance/{id}/assign': { patch: operation('Assign technician', 'ADMIN', { params: true, body: 'MaintenanceAssignment' }) },
    '/maintenance/{id}/logs': {
      get: operation('List maintenance logs', 'Assigned TECHNICIAN or ADMIN', { params: true }),
      post: operation('Add maintenance log', 'Assigned TECHNICIAN', { params: true, body: 'MaintenanceLog', success: '201' }),
    },
    '/notifications': {
      get: operation('List notifications', 'STUDENT or ADMIN', { query: [{ name: 'unread', in: 'query', schema: { type: 'string', enum: ['true', 'false'] } }] }),
      post: operation('Create notification', 'ADMIN', { body: 'NotificationCreate', success: '201' }),
    },
    '/notifications/{id}/read': { patch: operation('Mark notification read', 'Owner or ADMIN', { params: true }) },
    '/dashboard/stats': { get: operation('Read dashboard statistics', 'ADMIN') },
  },
};

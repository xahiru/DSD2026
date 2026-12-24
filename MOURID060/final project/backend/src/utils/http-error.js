export class HttpError extends Error {
  constructor(status, code, message, details) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export function databaseError(error) {
  if (error instanceof HttpError) return error;
  if (error.type === 'entity.parse.failed') {
    return new HttpError(400, 'INVALID_JSON', 'Request body contains invalid JSON.');
  }
  if (error.type === 'entity.too.large') {
    return new HttpError(413, 'PAYLOAD_TOO_LARGE', 'Request body exceeds the allowed size.');
  }
  if (error.message === 'Origin is not allowed by CORS.') {
    return new HttpError(403, 'CORS_ORIGIN_DENIED', 'This origin is not allowed.');
  }

  switch (error.code) {
    case '23P01':
      return new HttpError(409, 'RESERVATION_CONFLICT', 'The room is already reserved for that time.');
    case '23505':
      return new HttpError(409, 'DUPLICATE_RESOURCE', 'A record with the supplied unique value already exists.');
    case '23503':
      return new HttpError(409, 'RELATED_RECORD_EXISTS', 'The operation conflicts with related records.');
    case '23514':
      return new HttpError(422, 'CONSTRAINT_VIOLATION', 'The supplied values violate a database rule.');
    case '42501':
      return new HttpError(403, 'FORBIDDEN', 'The operation is not permitted.');
    case '40001':
      return new HttpError(409, 'TRANSACTION_CONFLICT', 'The operation conflicted with another transaction; retry it.');
    case '55000':
      return new HttpError(503, 'DATABASE_AUTH_CONTEXT_UNAVAILABLE', 'The database actor-authentication service is unavailable.');
    default:
      return new HttpError(500, 'INTERNAL_ERROR', 'An unexpected error occurred.');
  }
}

import { HttpError } from '../utils/http-error.js';

export function notFound(req, _res, next) {
  next(new HttpError(404, 'NOT_FOUND', `Route ${req.method} ${req.path} was not found.`));
}

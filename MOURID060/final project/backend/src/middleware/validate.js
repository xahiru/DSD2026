import { HttpError } from '../utils/http-error.js';

export function validate(schemas) {
  return (req, _res, next) => {
    const parsed = {};
    for (const [key, schema] of Object.entries(schemas)) {
      const result = schema.safeParse(req[key]);
      if (!result.success) {
        return next(new HttpError(400, 'VALIDATION_ERROR', 'Request validation failed.', result.error.issues));
      }
      parsed[key] = result.data;
    }
    req.validated = parsed;
    next();
  };
}

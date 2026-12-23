import { databaseError } from '../utils/http-error.js';
import { config } from '../config/env.js';

export function errorHandler(error, req, res, _next) {
  const safeError = databaseError(error);
  if (safeError.status >= 500) {
    console.error('Request failed.', {
      requestId: req.id,
      databaseCode: error.code ?? undefined,
    });
  }

  const body = {
    error: {
      code: safeError.code,
      message: safeError.message,
      requestId: req.id,
    },
  };
  if (safeError.details && config.NODE_ENV !== 'production') {
    body.error.details = safeError.details;
  }
  res.status(safeError.status).json(body);
}

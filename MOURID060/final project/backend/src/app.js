import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import swaggerUi from 'swagger-ui-express';
import { config } from './config/env.js';
import { appPool, adminPool } from './config/database.js';
import { HttpError } from './utils/http-error.js';
import { errorHandler } from './middleware/error-handler.js';
import { notFound } from './middleware/not-found.js';
import { requestId } from './utils/request-id.js';
import { sendData } from './utils/response.js';
import { openapi } from './docs/openapi.js';
import authRoutes from './modules/auth/routes.js';
import userRoutes from './modules/users/routes.js';
import buildingRoutes from './modules/buildings/routes.js';
import floorRoutes from './modules/floors/routes.js';
import roomRoutes from './modules/rooms/routes.js';
import facilityRoutes from './modules/facilities/routes.js';
import reservationRoutes from './modules/reservations/routes.js';
import maintenanceRoutes from './modules/maintenance/routes.js';
import notificationRoutes from './modules/notifications/routes.js';
import dashboardRoutes from './modules/dashboard/routes.js';

export const app = express();

app.disable('x-powered-by');
app.use(requestId);
app.use(helmet());
app.use(cors({
  origin(origin, callback) {
    if (!origin || config.corsOrigins.includes(origin)) return callback(null, true);
    return callback(new HttpError(403, 'CORS_ORIGIN_DENIED', 'This origin is not allowed.'));
  },
  credentials: false,
}));
app.use(express.json({ limit: '64kb', strict: true }));

app.get('/health', async (_req, res, next) => {
  try {
    await Promise.all([appPool.query('SELECT 1'), adminPool.query('SELECT 1')]);
    sendData(res, { status: 'ok', database: 'connected' });
  } catch (error) {
    next(error);
  }
});

app.get('/api/v1/openapi.json', (_req, res) => res.json(openapi));
app.use('/api-docs', (_req, res, next) => {
  // Swagger UI's inline bootstrap is allowed only on the documentation route.
  res.setHeader(
    'Content-Security-Policy',
    "default-src 'self'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'; img-src 'self' data:; object-src 'none'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; font-src 'self' data:; connect-src 'self'",
  );
  next();
}, swaggerUi.serve, swaggerUi.setup(openapi, {
  explorer: true,
  swaggerOptions: { persistAuthorization: false },
}));

const api = express.Router();
api.use('/auth', authRoutes);
api.use('/users', userRoutes);
api.use('/buildings', buildingRoutes);
api.use('/floors', floorRoutes);
api.use('/rooms', roomRoutes);
api.use('/facilities', facilityRoutes);
api.use('/reservations', reservationRoutes);
api.use('/maintenance', maintenanceRoutes);
api.use('/notifications', notificationRoutes);
api.use('/dashboard', dashboardRoutes);
app.use('/api/v1', api);

app.use(notFound);
app.use(errorHandler);

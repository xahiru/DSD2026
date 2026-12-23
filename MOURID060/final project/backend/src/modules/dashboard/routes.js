import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import { querySchema } from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.get('/stats', authenticate, requireRoles('ADMIN'), validate({ query: querySchema }), controller.statistics);
export default router;

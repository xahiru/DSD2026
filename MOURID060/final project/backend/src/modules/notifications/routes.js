import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as schemas from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.use(authenticate);
router.get('/', requireRoles('STUDENT', 'ADMIN'), validate({ query: schemas.listQuery }), controller.list);
router.post('/', requireRoles('ADMIN'), validate({ body: schemas.createBody }), controller.create);
router.patch('/:id/read', requireRoles('STUDENT', 'ADMIN'), validate({ params: schemas.idParams }), controller.markRead);
export default router;

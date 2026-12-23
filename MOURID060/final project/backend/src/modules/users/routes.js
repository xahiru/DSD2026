import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as schemas from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.use(authenticate);
router.patch('/me', validate({ body: schemas.updateProfileBody }), controller.updateMe);
router.get('/', requireRoles('ADMIN'), validate({ query: schemas.listQuery }), controller.list);
router.get('/:id', requireRoles('ADMIN'), validate({ params: schemas.idParams }), controller.get);
router.patch('/:id', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.updateProfileBody }), controller.update);
router.patch('/:id/status', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.statusBody }), controller.setStatus);
router.patch('/:id/role', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.roleBody }), controller.setRole);
export default router;

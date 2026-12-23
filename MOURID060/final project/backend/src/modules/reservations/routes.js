import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as schemas from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.use(authenticate);
router.get('/my', requireRoles('STUDENT'), validate({ query: schemas.listQuery }), controller.list);
router.post('/', requireRoles('STUDENT'), validate({ body: schemas.createBody }), controller.create);
router.get('/', requireRoles('STUDENT', 'ADMIN'), validate({ query: schemas.listQuery }), controller.list);
router.get('/:id/history', requireRoles('STUDENT', 'ADMIN'), validate({ params: schemas.idParams }), controller.history);
router.patch('/:id/cancel', requireRoles('STUDENT'), validate({ params: schemas.idParams }), controller.cancel);
router.patch('/:id/status', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.statusBody }), controller.setStatus);
router.get('/:id', requireRoles('STUDENT', 'ADMIN'), validate({ params: schemas.idParams }), controller.get);
export default router;

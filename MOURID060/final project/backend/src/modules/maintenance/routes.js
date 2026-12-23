import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as schemas from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.use(authenticate);
router.get('/', requireRoles('STUDENT', 'ADMIN', 'TECHNICIAN'), validate({ query: schemas.listQuery }), controller.list);
router.post('/', requireRoles('STUDENT', 'ADMIN'), validate({ body: schemas.createBody }), controller.create);
router.get('/:id/logs', requireRoles('ADMIN', 'TECHNICIAN'), validate({ params: schemas.idParams }), controller.listLogs);
router.post('/:id/logs', requireRoles('TECHNICIAN'), validate({ params: schemas.idParams, body: schemas.logBody }), controller.addLog);
router.patch('/:id/assign', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.assignmentBody }), controller.assign);
router.patch('/:id', requireRoles('ADMIN', 'TECHNICIAN'), validate({ params: schemas.idParams, body: schemas.updateBody }), controller.update);
router.get('/:id', requireRoles('STUDENT', 'ADMIN', 'TECHNICIAN'), validate({ params: schemas.idParams }), controller.get);
export default router;

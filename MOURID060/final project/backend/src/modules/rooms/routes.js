import { Router } from 'express';
import { authenticate, requireRoles } from '../../middleware/authenticate.js';
import { validate } from '../../middleware/validate.js';
import * as schemas from './schemas.js';
import * as controller from './controller.js';

const router = Router();
router.use(authenticate);
router.get('/', validate({ query: schemas.listQuery }), controller.list);
router.get('/:id/availability', validate({ params: schemas.idParams, query: schemas.availabilityQuery }), controller.availability);
router.get('/:id/facilities', validate({ params: schemas.idParams }), controller.getFacilities);
router.put('/:id/facilities', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.facilityAssignmentBody }), controller.setFacilities);
router.get('/:id', validate({ params: schemas.idParams }), controller.get);
router.post('/', requireRoles('ADMIN'), validate({ body: schemas.createBody }), controller.create);
router.patch('/:id', requireRoles('ADMIN'), validate({ params: schemas.idParams, body: schemas.updateBody }), controller.update);
router.delete('/:id', requireRoles('ADMIN'), validate({ params: schemas.idParams }), controller.remove);
export default router;

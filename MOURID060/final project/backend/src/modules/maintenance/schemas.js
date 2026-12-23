import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const priority = z.enum(['LOW', 'MEDIUM', 'HIGH', 'URGENT']);
const status = z.enum(['OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'CANCELLED']);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({ status: status.optional(), priority: priority.optional() });
export const createBody = z.object({
  room_id: id,
  title: z.string().trim().min(1).max(200),
  description: z.string().trim().max(5000).nullable().optional(),
  priority: priority.default('LOW'),
}).strict();
export const updateBody = z.object({
  status: status.optional(),
  priority: priority.optional(),
}).strict().refine((value) => Object.keys(value).length > 0);
export const assignmentBody = z.object({ technician_id: id.nullable() }).strict();
export const logBody = z.object({
  action_description: z.string().trim().min(1).max(5000),
}).strict();

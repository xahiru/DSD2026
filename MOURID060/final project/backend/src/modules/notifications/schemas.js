import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({ unread: z.enum(['true', 'false']).optional() });
export const createBody = z.object({
  user_id: id,
  title: z.string().trim().min(1).max(200),
  message: z.string().trim().min(1).max(10000),
}).strict();

import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({ search: z.string().trim().max(100).optional() });
export const createBody = z.object({
  facility_name: z.string().trim().min(1).max(100),
  description: z.string().trim().max(5000).nullable().optional(),
}).strict();
export const updateBody = z.object({
  facility_name: z.string().trim().min(1).max(100).optional(),
  description: z.string().trim().max(5000).nullable().optional(),
}).strict().refine((value) => Object.keys(value).length > 0);

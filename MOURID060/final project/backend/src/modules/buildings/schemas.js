import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const fields = {
  building_name: z.string().trim().min(1).max(150),
  building_code: z.string().trim().min(1).max(50),
  location: z.string().trim().max(5000).nullable().optional(),
  description: z.string().trim().max(5000).nullable().optional(),
};

export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({ search: z.string().trim().max(150).optional() });
export const createBody = z.object(fields).strict();
export const updateBody = z.object({
  building_name: fields.building_name.optional(),
  building_code: fields.building_code.optional(),
  location: fields.location,
  description: fields.description,
}).strict().refine((value) => Object.keys(value).length > 0);

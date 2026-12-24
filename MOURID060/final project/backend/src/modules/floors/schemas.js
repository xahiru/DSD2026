import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const floorNumber = z.number().int().min(-10).max(300);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({
  building_id: id.optional(),
  search: z.string().trim().max(100).optional(),
});
export const createBody = z.object({
  building_id: id,
  floor_number: z.coerce.number().pipe(floorNumber),
  floor_name: z.string().trim().max(100).nullable().optional(),
}).strict();
export const updateBody = z.object({
  building_id: id.optional(),
  floor_number: z.coerce.number().pipe(floorNumber).optional(),
  floor_name: z.string().trim().max(100).nullable().optional(),
}).strict().refine((value) => Object.keys(value).length > 0);

import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const date = z.string().datetime({ offset: true });
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({
  status: z.enum(['PENDING', 'CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED']).optional(),
  room_id: id.optional(),
  user_id: id.optional(),
});
export const createBody = z.object({
  room_id: id,
  start_at: date,
  end_at: date,
  attendee_count: z.number().int().min(1),
}).strict().refine((value) => Date.parse(value.end_at) > Date.parse(value.start_at), {
  path: ['end_at'], message: 'end_at must be later than start_at.',
});
export const statusBody = z.object({
  status: z.enum(['CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED']),
}).strict();

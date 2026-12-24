import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const roomType = z.string().trim().min(1).max(50);
const status = z.enum(['AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE']);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({
  building_id: id.optional(),
  floor_id: id.optional(),
  room_type: roomType.optional(),
  status: status.optional(),
  min_capacity: z.coerce.number().int().min(1).optional(),
  search: z.string().trim().max(150).optional(),
  facility_ids: z.string().optional().transform((value) => value?.split(',').filter(Boolean)),
}).superRefine((query, context) => {
  if (query.facility_ids?.some((value) => !/^[1-9]\d*$/.test(value))) {
    context.addIssue({ code: 'custom', path: ['facility_ids'], message: 'Facility IDs must be positive integers.' });
  }
  if ((query.facility_ids?.length ?? 0) > 20) {
    context.addIssue({ code: 'custom', path: ['facility_ids'], message: 'At most 20 facility filters are allowed.' });
  }
});
export const availabilityQuery = z.object({
  start_at: z.string().datetime({ offset: true }),
  end_at: z.string().datetime({ offset: true }),
  attendee_count: z.coerce.number().int().min(1),
}).strict().refine((value) => Date.parse(value.end_at) > Date.parse(value.start_at), {
  path: ['end_at'], message: 'end_at must be later than start_at.',
});
export const createBody = z.object({
  floor_id: id,
  room_name: z.string().trim().min(1).max(150),
  room_code: z.string().trim().min(1).max(50),
  room_type: roomType,
  capacity: z.number().int().min(1).max(10000),
  status: status.default('AVAILABLE'),
  description: z.string().trim().max(5000).nullable().optional(),
}).strict();
export const updateBody = z.object({
  floor_id: id.optional(),
  room_name: z.string().trim().min(1).max(150).optional(),
  room_code: z.string().trim().min(1).max(50).optional(),
  room_type: roomType.optional(),
  capacity: z.number().int().min(1).max(10000).optional(),
  status: status.optional(),
  description: z.string().trim().max(5000).nullable().optional(),
}).strict().refine((value) => Object.keys(value).length > 0);
export const facilityAssignmentBody = z.object({
  facilities: z.array(z.object({
    facility_id: id,
    quantity: z.number().int().min(1).max(1000),
  }).strict()).max(50).refine(
    (items) => new Set(items.map((item) => item.facility_id)).size === items.length,
    'Facility IDs must be unique.',
  ),
}).strict();

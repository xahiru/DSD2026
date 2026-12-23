import { z } from 'zod';
import { paginationSchema } from '../../utils/pagination.js';

const id = z.string().regex(/^[1-9]\d*$/);
const accountStatus = z.enum(['ACTIVE', 'INACTIVE', 'SUSPENDED']);
const roleName = z.enum(['STUDENT', 'ADMIN', 'TECHNICIAN']);
export const idParams = z.object({ id }).strict();
export const listQuery = paginationSchema.extend({
  search: z.string().trim().max(150).optional(),
  role: roleName.optional(),
  status: accountStatus.optional(),
});
export const updateProfileBody = z.object({
  full_name: z.string().trim().min(1).max(150).optional(),
  email: z.string().trim().email().max(150).transform((value) => value.toLowerCase()).optional(),
  student_number: z.string().trim().max(50).nullable().optional(),
}).strict().refine((value) => Object.keys(value).length > 0);
export const statusBody = z.object({ account_status: accountStatus }).strict();
export const roleBody = z.object({ role_name: roleName }).strict();

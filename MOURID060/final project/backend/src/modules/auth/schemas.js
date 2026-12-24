import { z } from 'zod';

const password = z.string().min(12).max(72).refine(
  (value) => Buffer.byteLength(value, 'utf8') <= 72,
  'Password must be at most 72 UTF-8 bytes.',
);

export const registerSchema = z.object({
  full_name: z.string().trim().min(1).max(150),
  email: z.string().trim().email().max(150).transform((value) => value.toLowerCase()),
  password,
  student_number: z.string().trim().max(50).nullable().optional(),
}).strict();

export const loginSchema = z.object({
  email: z.string().trim().email().max(150).transform((value) => value.toLowerCase()),
  password: z.string().min(1).max(72).refine(
    (value) => Buffer.byteLength(value, 'utf8') <= 72,
    'Password must be at most 72 UTF-8 bytes.',
  ),
}).strict();

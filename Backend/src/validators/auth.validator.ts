import { z } from 'zod';

export const registerSchema = z.object({
  nama: z.string().min(2, 'Nama minimal 2 karakter').max(100).optional(),
  name: z.string().min(2, 'Nama minimal 2 karakter').max(100).optional(),
  email: z.string().email('Format email tidak valid'),
  password: z.string().min(6, 'Password minimal 6 karakter'),
  phone: z.string().optional(),
  no_hp: z.string().optional(),
  noHp: z.string().optional(),
  alamat: z.string().optional(),
  role: z.enum(['admin', 'buyer', 'pembeli', 'ADMIN', 'BUYER', 'PEMBELI']).default('buyer').optional(),
});

export const loginSchema = z.object({
  email: z.string().email('Format email tidak valid'),
  password: z.string().min(1, 'Password tidak boleh kosong'),
});

export const updateProfileSchema = z.object({
  nama: z.string().min(2, 'Nama minimal 2 karakter').max(100).optional(),
  name: z.string().min(2, 'Nama minimal 2 karakter').max(100).optional(),
  no_hp: z.string().optional(),
  noHp: z.string().optional(),
  alamat: z.string().optional(),
});

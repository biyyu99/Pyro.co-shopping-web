import { z } from 'zod';

export const createCategorySchema = z.object({
  nama: z.string().min(2, 'Nama kategori minimal 2 karakter').max(100).optional(),
  nama_kategori: z.string().min(2, 'Nama kategori minimal 2 karakter').max(100).optional(),
  slug: z.string().optional(),
  deskripsi: z.string().optional(),
});

export const updateCategorySchema = z.object({
  nama: z.string().min(2, 'Nama kategori minimal 2 karakter').max(100).optional(),
  nama_kategori: z.string().min(2, 'Nama kategori minimal 2 karakter').max(100).optional(),
  slug: z.string().optional(),
  deskripsi: z.string().optional(),
});

import { z } from 'zod';

const emptyToUndefined = (val: unknown) => {
  if (typeof val === 'string' && val.trim() === '') return undefined;
  return val;
};

export const createProductSchema = z.object({
  nama: z.preprocess(emptyToUndefined, z.string().min(2).max(150).optional()),
  nama_produk: z.preprocess(emptyToUndefined, z.string().min(2).max(150).optional()),
  category_id: z.preprocess(emptyToUndefined, z.coerce.number().int().positive().optional()),
  kategori_id: z.preprocess(emptyToUndefined, z.coerce.number().int().positive().optional()),
  slug: z.preprocess(emptyToUndefined, z.string().optional()),
  deskripsi: z.preprocess(emptyToUndefined, z.string().optional()),
  harga: z.coerce.number().nonnegative('Harga harus bernilai positif'),
  stok: z.preprocess(emptyToUndefined, z.coerce.number().int().nonnegative().default(10).optional()),
  ukuran: z.preprocess(emptyToUndefined, z.union([z.string(), z.array(z.string())]).default('All').optional()),
  sizes: z.preprocess(emptyToUndefined, z.union([z.string(), z.array(z.string())]).optional()),
  warna: z.preprocess(emptyToUndefined, z.string().default('Standard').optional()),
});

export const updateProductSchema = z.object({
  nama: z.preprocess(emptyToUndefined, z.string().min(2).max(150).optional()),
  nama_produk: z.preprocess(emptyToUndefined, z.string().min(2).max(150).optional()),
  category_id: z.preprocess(emptyToUndefined, z.coerce.number().int().positive().optional()),
  kategori_id: z.preprocess(emptyToUndefined, z.coerce.number().int().positive().optional()),
  slug: z.preprocess(emptyToUndefined, z.string().optional()),
  deskripsi: z.preprocess(emptyToUndefined, z.string().optional()),
  harga: z.preprocess(emptyToUndefined, z.coerce.number().nonnegative().optional()),
  stok: z.preprocess(emptyToUndefined, z.coerce.number().int().nonnegative().optional()),
  ukuran: z.preprocess(emptyToUndefined, z.union([z.string(), z.array(z.string())]).optional()),
  sizes: z.preprocess(emptyToUndefined, z.union([z.string(), z.array(z.string())]).optional()),
  is_active: z.preprocess(emptyToUndefined, z.coerce.boolean().optional()),
});

import { z } from 'zod';

export const createOrderSchema = z.object({
  address_id: z.coerce.number().int().positive().optional(),
  nama_penerima: z.string().min(2).optional(),
  no_hp: z.string().min(8).optional(),
  alamat_kirim: z.string().min(5).optional(),
  metode_pembayaran: z
    .enum(['bank_transfer', 'transfer_bank', 'ewallet', 'credit_card', 'kartu_kredit', 'cod'])
    .default('bank_transfer')
    .optional(),
  ongkir: z.coerce.number().nonnegative().default(0).optional(),
  catatan: z.string().optional(),
});

export const updateOrderStatusSchema = z.object({
  status: z.enum([
    'pending_payment',
    'paid',
    'shipped',
    'completed',
    'cancelled',
    'menunggu_pembayaran',
    'sudah_dibeli',
    'dikirim',
    'selesai',
    'dibatalkan',
  ]),
  no_resi: z.string().optional(),
});

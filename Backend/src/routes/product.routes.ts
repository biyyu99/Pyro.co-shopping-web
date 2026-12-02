import { Router } from 'express';
import {
  createProduct,
  deleteProduct,
  getProductById,
  getProducts,
  updateProduct,
} from '../controllers/product.controller';
import { requireAuth, requireRole } from '../middleware/auth';
import { upload } from '../middleware/upload';

const router = Router();

// Publik: Melihat produk (bisa filter kategori, gender, pencarian, sortir, pagination)
router.get('/', getProducts);
router.get('/:id', getProductById);

// Khusus Admin: Tambah, edit, dan hapus produk (lengkap dengan upload/ganti foto ke Cloudinary)
router.post('/', requireAuth, requireRole('admin'), upload.single('image'), createProduct);
router.put('/:id', requireAuth, requireRole('admin'), upload.single('image'), updateProduct);
router.delete('/:id', requireAuth, requireRole('admin'), deleteProduct);

export default router;

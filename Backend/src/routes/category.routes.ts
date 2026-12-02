import { Router } from 'express';
import {
  createCategory,
  deleteCategory,
  getCategories,
  getCategoryById,
  updateCategory,
} from '../controllers/category.controller';
import { requireAuth, requireRole } from '../middleware/auth';

const router = Router();

// Publik: Pembeli & Pengunjung bisa melihat kategori
router.get('/', getCategories);
router.get('/:id', getCategoryById);

// Khusus Admin: Menambah, mengubah, dan menghapus kategori
router.post('/', requireAuth, requireRole('admin'), createCategory);
router.put('/:id', requireAuth, requireRole('admin'), updateCategory);
router.delete('/:id', requireAuth, requireRole('admin'), deleteCategory);

export default router;

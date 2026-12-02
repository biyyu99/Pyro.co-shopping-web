import { Router } from 'express';
import {
  addToCart,
  clearCart,
  getCart,
  removeFromCart,
  updateCartQuantity,
} from '../controllers/cart.controller';
import { requireAuth } from '../middleware/auth';

const router = Router();

// Semua rute keranjang belanja butuh login (Pembeli)
router.use(requireAuth);

router.get('/', getCart);
router.post('/', addToCart);
router.put('/:id', updateCartQuantity);
router.delete('/:id', removeFromCart);
router.delete('/', clearCart);

export default router;

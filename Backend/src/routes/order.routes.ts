import { Router } from 'express';
import {
  cancelOrder,
  createOrder,
  getAllOrders,
  getMyOrders,
  getOrderById,
  updateOrderStatus,
} from '../controllers/order.controller';
import { requireAuth, requireRole } from '../middleware/auth';

const router = Router();

router.use(requireAuth);

// Rute untuk Pembeli
router.post('/', createOrder); // Checkout
router.get('/my', getMyOrders); // Riwayat pesanan sendiri
router.get('/:id', getOrderById); // Detail pesanan
router.put('/:id/cancel', cancelOrder); // Batalkan pesanan

// Rute untuk Admin
router.get('/', requireRole('admin'), getAllOrders); // Kelola seluruh pesanan toko
router.put('/:id/status', requireRole('admin'), updateOrderStatus); // Update status pesanan

export default router;

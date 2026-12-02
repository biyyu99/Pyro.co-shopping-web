import { Router } from 'express';
import authRoutes from './auth.routes';
import categoryRoutes from './category.routes';
import productRoutes from './product.routes';
import cartRoutes from './cart.routes';
import orderRoutes from './order.routes';
import dashboardRoutes from './dashboard.routes';

const router = Router();

// Endpoint cek kesehatan server (healthcheck)
router.get('/', (_req, res) => {
  res.json({
    message: 'Selamat datang di API Backend Pyro.co Shopping!',
    status: 'Server aktif dan berjalan',
    endpoints: {
      auth: '/api/auth (register, login, logout, me)',
      categories: '/api/categories (CRUD & filter)',
      products: '/api/products (CRUD, upload Cloudinary, filter kategori, search)',
      cart: '/api/cart (tambah keranjang, kelola item)',
      orders: '/api/orders (checkout, riwayat pesanan, status)',
      dashboard: '/api/dashboard/admin & /api/dashboard/pembeli',
    },
  });
});

router.use('/auth', authRoutes);
router.use('/categories', categoryRoutes);
router.use('/products', productRoutes);
router.use('/cart', cartRoutes);
router.use('/orders', orderRoutes);
router.use('/dashboard', dashboardRoutes);

export default router;

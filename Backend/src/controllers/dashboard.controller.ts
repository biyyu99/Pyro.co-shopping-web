import { pool } from '../config/db';
import { asyncHandler } from '../utils/asyncHandler';

// Helper mapping status database (Bahasa Inggris) ke status Frontend Flutter
const mapStatusToFrontend = (status: string): string => {
  switch (status?.toLowerCase()) {
    case 'pending_payment':
    case 'menunggu_pembayaran':
      return 'Menunggu Pembayaran';
    case 'paid':
    case 'sudah_dibeli':
      return 'Diproses';
    case 'shipped':
    case 'dikirim':
      return 'Dikirim';
    case 'completed':
    case 'selesai':
      return 'Selesai';
    case 'cancelled':
    case 'dibatalkan':
      return 'Dibatalkan';
    default:
      return status || 'Menunggu Pembayaran';
  }
};

// 1. DASHBOARD ADMIN
export const getAdminDashboard = asyncHandler(async (_req, res) => {
  // A. Ringkasan Utama dari v_admin_summary
  const summaryRes = await pool.query('SELECT * FROM v_admin_summary');
  const summary = summaryRes.rows[0] || {};

  // Total pendapatan omset
  const revenueRes = await pool.query(
    "SELECT COALESCE(SUM(total), 0) AS total_pendapatan, COUNT(id)::int AS total_pesanan FROM orders WHERE status IN ('paid', 'shipped', 'completed')"
  );

  // Status pesanan breakdown
  const statusRes = await pool.query(`
    SELECT
      COUNT(CASE WHEN status = 'pending_payment' THEN 1 END)::int AS menunggu,
      COUNT(CASE WHEN status = 'paid' THEN 1 END)::int AS diproses,
      COUNT(CASE WHEN status = 'shipped' THEN 1 END)::int AS dikirim,
      COUNT(CASE WHEN status = 'completed' THEN 1 END)::int AS selesai,
      COUNT(CASE WHEN status = 'cancelled' THEN 1 END)::int AS dibatalkan
    FROM orders
  `);

  // Total pembeli terdaftar
  const userCount = await pool.query("SELECT COUNT(*)::int AS total_pembeli FROM users WHERE role = 'buyer'");

  // B. 5 Pesanan Terbaru dari v_admin_orders
  const recentOrdersRes = await pool.query(`
    SELECT id,
           order_code,
           order_code AS kode_order,
           order_code AS order_number,
           buyer_name AS pembeli,
           buyer_name AS nama_pembeli,
           total,
           total AS total_harga,
           status,
           created_at
    FROM v_admin_orders
    LIMIT 5
  `);

  const recentOrders = recentOrdersRes.rows.map((o) => ({
    ...o,
    status: mapStatusToFrontend(o.status),
    total: parseFloat(o.total),
    total_harga: parseFloat(o.total_harga),
  }));

  // C. Peringatan Stok Menipis dari v_low_stock_products (stock <= 5)
  const lowStockRes = await pool.query(
    `SELECT id,
            product_name AS produk,
            product_name AS nama_produk,
            category_name AS kategori,
            total_stock AS total_stok,
            total_stock AS stok,
            stock_warning
     FROM v_low_stock_products
     LIMIT 5`
  );

  // D. Produk Paling Laris
  const topProducts = await pool.query(`
    SELECT oi.product_name AS nama_produk, COALESCE(SUM(oi.quantity), 0)::int AS total_terjual
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.id
    WHERE o.status IN ('paid', 'shipped', 'completed')
    GROUP BY oi.product_name
    ORDER BY total_terjual DESC
    LIMIT 5
  `);

  res.json({
    message: 'Dashboard Admin berhasil dimuat',
    data: {
      ringkasan: {
        total_pendapatan: parseFloat(revenueRes.rows[0]?.total_pendapatan || 0),
        total_pesanan: parseInt(revenueRes.rows[0]?.total_pesanan || 0),
        total_produk: parseInt(summary.total_product_stock || 0),
        total_pembeli: userCount.rows[0]?.total_pembeli || 0,
        pesanan_sudah_dibeli: parseInt(summary.paid_orders || 0),
        total_barang_dibeli: parseInt(summary.total_items_sold || 0),
      },
      status_pesanan: statusRes.rows[0],
      pesanan_terbaru: recentOrders,
      stok_menipis: lowStockRes.rows,
      produk_terlaris: topProducts.rows,
    },
  });
});

// 2. DASHBOARD PEMBELI
export const getBuyerDashboard = asyncHandler(async (req, res) => {
  const userId = req.user?.id;

  // Profil singkat
  const userQuery = await pool.query(
    `SELECT u.id, u.name, u.email, u.phone, u.role, u.created_at,
            (SELECT a.full_address FROM addresses a WHERE a.user_id = u.id ORDER BY a.is_default DESC, a.id DESC LIMIT 1) AS alamat
     FROM users u
     WHERE u.id = $1`,
    [userId]
  );

  const user = userQuery.rows[0];

  // Statistik belanja
  const statsQuery = await pool.query(
    `SELECT
      COALESCE(SUM(CASE WHEN status IN ('paid', 'shipped', 'completed') THEN total ELSE 0 END), 0) AS total_pengeluaran,
      COUNT(id)::int AS total_pesanan,
      COUNT(CASE WHEN status IN ('pending_payment', 'paid', 'shipped') THEN 1 END)::int AS pesanan_aktif,
      COUNT(CASE WHEN status = 'completed' THEN 1 END)::int AS pesanan_selesai
    FROM orders
    WHERE user_id = $1`,
    [userId]
  );

  // Jumlah item di keranjang
  const cartCount = await pool.query(
    `SELECT COALESCE(SUM(quantity), 0)::int AS total_item_keranjang
     FROM v_cart_detail
     WHERE user_id = $1`,
    [userId]
  );

  // 5 Pesanan terakhir
  const recentOrdersRes = await pool.query(
    `SELECT id,
            order_code AS kode_order,
            order_code AS order_number,
            total,
            total AS total_harga,
            status,
            created_at
     FROM orders
     WHERE user_id = $1
     ORDER BY created_at DESC
     LIMIT 5`,
    [userId]
  );

  const recentOrders = recentOrdersRes.rows.map((o) => ({
    ...o,
    status: mapStatusToFrontend(o.status),
    total: parseFloat(o.total),
    total_harga: parseFloat(o.total_harga),
  }));

  res.json({
    message: 'Dashboard Pembeli berhasil dimuat',
    data: {
      profil: {
        id: user.id,
        name: user.name,
        nama: user.name,
        email: user.email,
        role: user.role === 'admin' ? 'ADMIN' : 'PEMBELI',
        phone: user.phone,
        no_hp: user.phone,
        alamat: user.alamat || null,
        created_at: user.created_at,
      },
      statistik: {
        total_pengeluaran: parseFloat(statsQuery.rows[0]?.total_pengeluaran || 0),
        total_pesanan: statsQuery.rows[0]?.total_pesanan || 0,
        pesanan_aktif: statsQuery.rows[0]?.pesanan_aktif || 0,
        pesanan_selesai: statsQuery.rows[0]?.pesanan_selesai || 0,
        total_item_keranjang: cartCount.rows[0]?.total_item_keranjang || 0,
      },
      pesanan_terakhir: recentOrders,
    },
  });
});

import { pool } from '../config/db';
import { AppError } from '../utils/AppError';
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

const mapStatusToDb = (status: string): string => {
  switch (status?.toLowerCase()) {
    case 'menunggu pembayaran':
    case 'menunggu_pembayaran':
    case 'pending_payment':
      return 'pending_payment';
    case 'diproses':
    case 'sudah_dibeli':
    case 'paid':
      return 'paid';
    case 'dikirim':
    case 'shipped':
      return 'shipped';
    case 'selesai':
    case 'completed':
      return 'completed';
    case 'dibatalkan':
    case 'cancelled':
      return 'cancelled';
    default:
      return 'pending_payment';
  }
};

// Helper: aggregate rows dari v_order_detail menjadi 1 objek pesanan + items[]
const aggregateOrderRows = (rows: any[]) => {
  if (rows.length === 0) return null;

  const first = rows[0];
  const items = rows
    .filter((r) => r.item_id !== null)
    .map((r) => ({
      id: r.item_id,
      variant_id: r.variant_id,
      product_id: r.product_id,
      nama_produk: r.product_name,
      product_name: r.product_name,
      ukuran: r.size,
      size: r.size,
      warna: r.color,
      color: r.color,
      harga: parseFloat(r.unit_price),
      harga_satuan: parseFloat(r.unit_price),
      unit_price: parseFloat(r.unit_price),
      jumlah: r.quantity,
      quantity: r.quantity,
      subtotal: parseFloat(r.item_subtotal),
      image_url: r.image_url,
    }));

  return {
    id: first.order_id,
    order_code: first.order_code,
    kode_order: first.order_code,
    order_number: first.order_code,
    user_id: first.user_id,
    nama_penerima: first.recipient_name,
    recipient_name: first.recipient_name,
    no_hp: first.phone,
    phone: first.phone,
    alamat_pengiriman: first.shipping_address,
    alamat_kirim: first.shipping_address,
    shipping_address: first.shipping_address,
    subtotal: parseFloat(first.subtotal),
    ongkir: parseFloat(first.shipping_cost),
    shipping_cost: parseFloat(first.shipping_cost),
    total: parseFloat(first.total),
    total_harga: parseFloat(first.total),
    status: mapStatusToFrontend(first.status),
    no_resi: first.tracking_number,
    tracking_number: first.tracking_number,
    catatan: first.notes,
    notes: first.notes,
    created_at: first.created_at,
    nama_pembeli: first.buyer_name,
    buyer_name: first.buyer_name,
    email_pembeli: first.buyer_email,
    buyer_email: first.buyer_email,
    no_hp_pembeli: first.buyer_phone,
    buyer_phone: first.buyer_phone,
    metode_pembayaran: first.payment_method,
    payment_method: first.payment_method,
    status_pembayaran: first.payment_status,
    payment_status: first.payment_status,
    bukti_url: first.proof_url,
    proof_url: first.proof_url,
    items,
  };
};

// 1. BUAT PESANAN (CHECKOUT DARI KERANJANG)
export const createOrder = asyncHandler(async (req, res) => {
  const userId = req.user?.id;
  const {
    address_id,
    alamat_pengiriman,
    alamat_kirim,
    nama_penerima,
    no_hp,
    phone,
    metode_pembayaran = 'bank_transfer',
    ongkir = 0,
    catatan,
  } = req.body;

  const targetAddress = alamat_pengiriman || alamat_kirim;
  const targetPhone = phone || no_hp;

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // 1. Pastikan alamat pengiriman ada
    let targetAddressId = address_id;
    if (!targetAddressId) {
      const addrRes = await client.query(
        'SELECT id FROM addresses WHERE user_id = $1 ORDER BY is_default DESC, id DESC LIMIT 1',
        [userId]
      );

      if (addrRes.rows.length > 0) {
        targetAddressId = addrRes.rows[0].id;
      } else {
        const userRes = await client.query('SELECT name, phone FROM users WHERE id = $1', [userId]);
        const user = userRes.rows[0];

        const newAddr = await client.query(
          `INSERT INTO addresses (user_id, label, recipient_name, phone, full_address, city, province, is_default)
           VALUES ($1, 'Home', $2, $3, $4, 'City', 'Province', TRUE)
           RETURNING id`,
          [
            userId,
            nama_penerima || user.name,
            targetPhone || user.phone || '0800000000',
            targetAddress || 'Buyer Shipping Address',
          ]
        );
        targetAddressId = newAddr.rows[0].id;
      }
    }

    // Normalisasi metode pembayaran untuk enum PostgreSQL
    let paymentMethodEnum = 'bank_transfer';
    const methodLower = (metode_pembayaran || '').toLowerCase();
    if (methodLower.includes('ewallet') || methodLower.includes('e-wallet')) {
      paymentMethodEnum = 'ewallet';
    } else if (methodLower.includes('cod')) {
      paymentMethodEnum = 'cod';
    } else if (methodLower.includes('kredit') || methodLower.includes('credit')) {
      paymentMethodEnum = 'credit_card';
    }

    // Panggil stored procedure checkout() dari SQL.sql
    const checkoutRes = await client.query(
      'SELECT checkout($1, $2, $3, $4) AS order_id',
      [userId, targetAddressId, paymentMethodEnum, ongkir || 0]
    );

    const orderId = checkoutRes.rows[0].order_id;

    if (catatan) {
      await client.query('UPDATE orders SET notes = $1 WHERE id = $2', [catatan, orderId]);
    }

    await client.query('COMMIT');

    const rows = await pool.query(
      'SELECT * FROM v_order_detail WHERE order_id = $1',
      [orderId]
    );

    const orderData = aggregateOrderRows(rows.rows);

    res.status(201).json({
      message: 'Pesanan berhasil dibuat!',
      order: orderData,
    });
  } catch (error: any) {
    await client.query('ROLLBACK');
    throw new AppError(400, error.message || 'Gagal memproses checkout pesanan');
  } finally {
    client.release();
  }
});

// 2. GET PESANAN SAYA (PEMBELI)
export const getMyOrders = asyncHandler(async (req, res) => {
  const userId = req.user?.id;

  const result = await pool.query(
    'SELECT * FROM v_order_detail WHERE user_id = $1 ORDER BY created_at DESC',
    [userId]
  );

  const ordersMap = new Map<number, any[]>();
  for (const row of result.rows) {
    const key = row.order_id;
    if (!ordersMap.has(key)) ordersMap.set(key, []);
    ordersMap.get(key)!.push(row);
  }

  const formatted = Array.from(ordersMap.values()).map((rows) => aggregateOrderRows(rows)!);

  res.json({
    message: 'Riwayat pesanan berhasil diambil',
    data: formatted,
  });
});

// 3. GET DETAIL PESANAN BY ID
export const getOrderById = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const user = req.user;

  let result;
  if (user?.role === 'admin') {
    result = await pool.query(
      'SELECT * FROM v_order_detail WHERE order_id = $1',
      [id]
    );
  } else {
    result = await pool.query(
      'SELECT * FROM v_order_detail WHERE order_id = $1 AND user_id = $2',
      [id, user?.id]
    );
  }

  if (result.rows.length === 0) {
    throw new AppError(404, 'Pesanan tidak ditemukan');
  }

  const orderData = aggregateOrderRows(result.rows);

  res.json({
    data: orderData,
  });
});

// 4. GET ALL ORDERS (HANYA ADMIN)
export const getAllOrders = asyncHandler(async (req, res) => {
  const { status, search } = req.query;

  const conditions: string[] = [];
  const values: any[] = [];
  let paramIdx = 1;

  if (status) {
    conditions.push(`status = $${paramIdx++}`);
    values.push(mapStatusToDb(status as string));
  }

  if (search) {
    conditions.push(`(order_code ILIKE $${paramIdx} OR buyer_name ILIKE $${paramIdx})`);
    values.push(`%${search}%`);
    paramIdx++;
  }

  const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

  const result = await pool.query(
    `SELECT id,
            order_code,
            order_code AS kode_order,
            order_code AS order_number,
            buyer_name AS nama_pembeli,
            buyer_name,
            total,
            total      AS total_harga,
            status,
            payment_status AS status_bayar,
            payment_status,
            tracking_number AS no_resi,
            tracking_number,
            created_at
     FROM v_admin_orders
     ${whereClause}
     ORDER BY created_at DESC`,
    values
  );

  const formatted = result.rows.map((o) => ({
    ...o,
    status: mapStatusToFrontend(o.status),
    total_harga: parseFloat(o.total_harga || o.total),
  }));

  res.json({
    message: 'Semua pesanan berhasil diambil',
    total: formatted.length,
    data: formatted,
  });
});

// 5. UPDATE STATUS PESANAN (HANYA ADMIN)
export const updateOrderStatus = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { status, no_resi, tracking_number } = req.body;

  const dbStatus = mapStatusToDb(status);
  const resi = tracking_number || no_resi || null;

  const result = await pool.query(
    `UPDATE orders
     SET status = $1,
         tracking_number = COALESCE($2, tracking_number),
         updated_at = NOW()
     WHERE id = $3
     RETURNING *`,
    [dbStatus, resi, id]
  );

  if (result.rows.length === 0) {
    throw new AppError(404, 'Pesanan tidak ditemukan');
  }

  if (dbStatus === 'paid' || dbStatus === 'completed') {
    await pool.query("UPDATE payments SET status = 'success', paid_at = NOW() WHERE order_id = $1", [id]);
  }

  const updated = result.rows[0];

  res.json({
    message: `Status pesanan #${updated.order_code} berhasil diubah menjadi '${status}'`,
    data: {
      id: updated.id,
      order_number: updated.order_code,
      order_code: updated.order_code,
      kode_order: updated.order_code,
      status: mapStatusToFrontend(updated.status),
      total_harga: parseFloat(updated.total),
    },
  });
});

// 6. BATALKAN PESANAN
export const cancelOrder = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const user = req.user;

  if (user?.role !== 'admin') {
    const check = await pool.query('SELECT user_id FROM orders WHERE id = $1', [id]);
    if (check.rows.length === 0 || check.rows[0].user_id != user?.id) {
      throw new AppError(404, 'Pesanan tidak ditemukan');
    }
  }

  await pool.query('SELECT cancel_order($1)', [id]);

  res.json({
    message: 'Pesanan berhasil dibatalkan dan stok produk telah dikembalikan',
  });
});

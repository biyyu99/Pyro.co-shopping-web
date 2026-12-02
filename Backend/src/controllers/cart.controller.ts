import { pool } from '../config/db';
import { AppError } from '../utils/AppError';
import { asyncHandler } from '../utils/asyncHandler';

// 1. GET KERANJANG BELANJA PEMBELI
export const getCart = asyncHandler(async (req, res) => {
  const userId = req.user?.id;

  const result = await pool.query(
    `SELECT cart_item_id AS id,
            product_id,
            quantity      AS jumlah,
            quantity,
            product_name  AS nama_produk,
            price         AS harga,
            stock         AS stok,
            image_url,
            subtotal,
            size          AS ukuran,
            color         AS warna,
            variant_id
     FROM v_cart_detail
     WHERE user_id = $1
     ORDER BY cart_item_id DESC`,
    [userId]
  );

  const items = result.rows.map((it) => ({
    ...it,
    harga: parseFloat(it.harga),
    subtotal: parseFloat(it.subtotal),
  }));

  const total = items.reduce((acc, item) => acc + item.subtotal, 0);

  res.json({
    message: 'Keranjang belanja berhasil diambil',
    total_item: items.length,
    total_belanja: total,
    data: items,
  });
});

// 2. TAMBAH BARANG KE KERANJANG (Mendukung pemilihan ukuran baju)
export const addToCart = asyncHandler(async (req, res) => {
  const userId = req.user?.id;
  const { product_id, variant_id, ukuran, size, jumlah = 1, quantity } = req.body;
  const qty = Math.max(1, parseInt(quantity ?? jumlah));
  const selectedSize = size || ukuran;

  // Pastikan user memiliki keranjang di tabel carts
  let cartRes = await pool.query('SELECT id FROM carts WHERE user_id = $1', [userId]);
  let cartId: number;
  if (cartRes.rows.length === 0) {
    const newCart = await pool.query('INSERT INTO carts (user_id) VALUES ($1) RETURNING id', [userId]);
    cartId = newCart.rows[0].id;
  } else {
    cartId = cartRes.rows[0].id;
  }

  // Tentukan variant_id (bisa langsung kirim variant_id ATAU product_id + ukuran)
  let targetVariantId = variant_id;
  if (!targetVariantId && product_id) {
    let findVariant;
    if (selectedSize) {
      findVariant = await pool.query(
        'SELECT id, stock FROM product_variants WHERE product_id = $1 AND LOWER(size) = LOWER($2) LIMIT 1',
        [product_id, selectedSize]
      );
    } else {
      findVariant = await pool.query(
        'SELECT id, stock FROM product_variants WHERE product_id = $1 ORDER BY id ASC LIMIT 1',
        [product_id]
      );
    }

    if (findVariant.rows.length === 0) {
      throw new AppError(404, `Varian ukuran '${selectedSize || 'standar'}' tidak ditemukan`);
    }
    targetVariantId = findVariant.rows[0].id;
  }

  if (!targetVariantId) {
    throw new AppError(400, 'product_id atau variant_id wajib disertakan');
  }

  const variantCheck = await pool.query(
    'SELECT id, stock FROM product_variants WHERE id = $1',
    [targetVariantId]
  );

  if (variantCheck.rows.length === 0) {
    throw new AppError(404, 'Varian produk tidak ditemukan');
  }

  const variant = variantCheck.rows[0];
  if (variant.stock < qty) {
    throw new AppError(400, `Stok tidak mencukupi (sisa: ${variant.stock})`);
  }

  const insertResult = await pool.query(
    `INSERT INTO cart_items (cart_id, variant_id, quantity)
     VALUES ($1, $2, $3)
     ON CONFLICT (cart_id, variant_id)
     DO UPDATE SET quantity = cart_items.quantity + EXCLUDED.quantity
     RETURNING *`,
    [cartId, targetVariantId, qty]
  );

  res.status(201).json({
    message: 'Barang berhasil ditambahkan ke keranjang',
    data: insertResult.rows[0],
  });
});

// 3. UPDATE JUMLAH ITEM DI KERANJANG
export const updateCartQuantity = asyncHandler(async (req, res) => {
  const userId = req.user?.id;
  const { id } = req.params;
  const { jumlah, quantity } = req.body;

  const qty = parseInt(quantity ?? jumlah);
  if (!qty || qty < 1) {
    throw new AppError(400, 'Jumlah harus minimal 1');
  }

  const check = await pool.query(
    `SELECT cart_item_id AS id, stock
     FROM v_cart_detail
     WHERE cart_item_id = $1 AND user_id = $2`,
    [id, userId]
  );

  if (check.rows.length === 0) {
    throw new AppError(404, 'Item keranjang tidak ditemukan');
  }

  if (check.rows[0].stock < qty) {
    throw new AppError(400, `Stok hanya tersedia ${check.rows[0].stock}`);
  }

  const result = await pool.query(
    'UPDATE cart_items SET quantity = $1 WHERE id = $2 RETURNING *',
    [qty, id]
  );

  res.json({
    message: 'Jumlah barang di keranjang berhasil diperbarui',
    data: result.rows[0],
  });
});

// 4. HAPUS 1 ITEM DARI KERANJANG
export const removeFromCart = asyncHandler(async (req, res) => {
  const userId = req.user?.id;
  const { id } = req.params;

  const result = await pool.query(
    `DELETE FROM cart_items
     WHERE id = $1 AND cart_id IN (SELECT id FROM carts WHERE user_id = $2)
     RETURNING *`,
    [id, userId]
  );

  if (result.rows.length === 0) {
    throw new AppError(404, 'Item keranjang tidak ditemukan');
  }

  res.json({
    message: 'Barang berhasil dihapus dari keranjang',
  });
});

// 5. KOSONGKAN SELURUH KERANJANG
export const clearCart = asyncHandler(async (req, res) => {
  const userId = req.user?.id;

  await pool.query(
    'DELETE FROM cart_items WHERE cart_id IN (SELECT id FROM carts WHERE user_id = $1)',
    [userId]
  );

  res.json({
    message: 'Keranjang belanja berhasil dikosongkan',
  });
});

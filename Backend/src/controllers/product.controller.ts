import { pool } from '../config/db';
import { AppError } from '../utils/AppError';
import { asyncHandler } from '../utils/asyncHandler';
import { uploadImage } from '../utils/imageUpload';
import { createProductSchema, updateProductSchema } from '../validators/product.validator';

const generateSlug = (text: string) => {
  return text
    .toLowerCase()
    .trim()
    .replace(/[^\w\s-]/g, '')
    .replace(/[\s_-]+/g, '-')
    .replace(/^-+|-+$/g, '');
};

const parseSizes = (input: string | string[] | undefined): string[] => {
  if (!input) return ['All'];
  const rawList = Array.isArray(input) ? input : input.split(',');
  const cleaned = rawList.map((s) => s.trim()).filter((s) => s.length > 0);
  return cleaned.length > 0 ? Array.from(new Set(cleaned)) : ['All'];
};

const formatProductRow = (p: any) => ({
  id: p.id,
  name: p.name,
  nama: p.name,
  nama_produk: p.name,
  slug: p.slug,
  description: p.description,
  deskripsi: p.description,
  price: parseFloat(p.price),
  harga: parseFloat(p.price),
  image_url: p.image_url,
  gambar_url: p.image_url,
  is_active: p.is_active,
  created_at: p.created_at,
  category_id: p.category_id,
  kategori_id: p.category_id,
  category_name: p.category_name,
  nama_kategori: p.category_name,
  kategori: p.category_name,
  total_stock: p.total_stock,
  total_stok: p.total_stock,
  stok: p.total_stock,
  size_variants: p.size_variants || [],
  varian_ukuran: p.size_variants || [],
});

// 1. GET ALL PRODUCTS
export const getProducts = asyncHandler(async (req, res) => {
  const {
    kategori,
    kategori_id,
    category_id,
    search,
    min_harga,
    max_harga,
    sort,
    page = '1',
    limit = '10',
  } = req.query;

  const pageNum = Math.max(1, parseInt(page as string) || 1);
  const limitNum = Math.max(1, parseInt(limit as string) || 10);
  const offset = (pageNum - 1) * limitNum;

  const conditions: string[] = ['is_active = TRUE'];
  const values: any[] = [];
  let paramIdx = 1;

  const targetCategoryId = category_id || kategori_id;
  if (targetCategoryId) {
    conditions.push(`category_id = $${paramIdx++}`);
    values.push(parseInt(targetCategoryId as string));
  }

  if (kategori) {
    conditions.push(`LOWER(category_name) = LOWER($${paramIdx++})`);
    values.push(kategori);
  }

  if (search) {
    conditions.push(`(name ILIKE $${paramIdx} OR COALESCE(description, '') ILIKE $${paramIdx})`);
    values.push(`%${search}%`);
    paramIdx++;
  }

  if (min_harga) {
    conditions.push(`price >= $${paramIdx++}`);
    values.push(parseFloat(min_harga as string));
  }
  if (max_harga) {
    conditions.push(`price <= $${paramIdx++}`);
    values.push(parseFloat(max_harga as string));
  }

  const whereClause = `WHERE ${conditions.join(' AND ')}`;

  let orderBy = 'ORDER BY created_at DESC';
  if (sort === 'termurah') {
    orderBy = 'ORDER BY price ASC';
  } else if (sort === 'termahal') {
    orderBy = 'ORDER BY price DESC';
  } else if (sort === 'terbaru') {
    orderBy = 'ORDER BY created_at DESC';
  }

  // Hitung total produk dari view
  const countQuery = `
    SELECT COUNT(*) FROM v_product_catalog
    ${whereClause}
  `;
  const countRes = await pool.query(countQuery, values);
  const totalItems = parseInt(countRes.rows[0].count);
  const totalPages = Math.ceil(totalItems / limitNum);

  // Ambil list produk langsung dari View v_product_catalog
  const productsQuery = `
    SELECT *
    FROM v_product_catalog
    ${whereClause}
    ${orderBy}
    LIMIT $${paramIdx++} OFFSET $${paramIdx++}
  `;
  values.push(limitNum, offset);

  const productsRes = await pool.query(productsQuery, values);

  res.json({
    message: 'Data produk berhasil diambil',
    pagination: {
      total: totalItems,
      page: pageNum,
      limit: limitNum,
      totalPages,
    },
    data: productsRes.rows.map(formatProductRow),
  });
});

// 2. GET PRODUCT BY ID (Detail Produk + Pilihan Ukuran Baju + Deskripsi)
export const getProductById = asyncHandler(async (req, res) => {
  const { id } = req.params;

  const productRes = await pool.query(
    'SELECT * FROM v_product_catalog WHERE id = $1',
    [id]
  );

  if (productRes.rows.length === 0) {
    throw new AppError(404, `Produk dengan ID ${id} tidak ditemukan`);
  }

  const formatted = formatProductRow(productRes.rows[0]);

  res.json({
    data: {
      ...formatted,
      variants: formatted.size_variants,
    },
  });
});

// 3. CREATE PRODUCT (Admin Only)
export const createProduct = asyncHandler(async (req, res) => {
  const {
    nama,
    nama_produk,
    category_id,
    kategori_id,
    slug,
    deskripsi,
    harga,
    ukuran,
    sizes,
    warna,
    stok,
  } = createProductSchema.parse(req.body);

  const prodName = (nama_produk || nama)?.trim();
  const catId = category_id || kategori_id;

  if (!prodName) {
    throw new AppError(400, 'Nama produk wajib diisi');
  }
  if (!catId) {
    throw new AppError(400, 'Kategori produk wajib dipilih');
  }

  let imageUrl = 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800';

  if (req.file) {
    const uploaded = await uploadImage(req.file.buffer);
    imageUrl = uploaded.url;
  }

  const prodSlug = (slug || generateSlug(prodName)) + '-' + Date.now().toString().slice(-4);

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const insertProd = await client.query(
      `INSERT INTO products (category_id, name, slug, description, price, image_url)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, category_id, name, slug, description, price, image_url, created_at`,
      [
        catId,
        prodName,
        prodSlug,
        deskripsi || null,
        harga,
        imageUrl,
      ]
    );

    const newProduct = insertProd.rows[0];

    // Buat varian untuk setiap ukuran yang dipilih (S, M, L, XL, dll)
    const sizeList = parseSizes(sizes ?? ukuran);
    const initialStock = stok !== undefined ? stok : 10;
    const createdVariants = [];

    for (let i = 0; i < sizeList.length; i++) {
      const sz = sizeList[i];
      const sku = `SKU-${newProduct.id}-${sz.replace(/[^a-zA-Z0-9]/g, '').toUpperCase() || i}-${Math.floor(1000 + Math.random() * 9000)}`;
      const insertVar = await client.query(
        `INSERT INTO product_variants (product_id, sku, size, color, stock)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING *`,
        [newProduct.id, sku, sz, warna || 'Standard', initialStock]
      );
      createdVariants.push(insertVar.rows[0]);
    }

    await client.query('COMMIT');

    const totalInitialStock = initialStock * createdVariants.length;

    res.status(201).json({
      message: 'Produk berhasil ditambahkan',
      data: {
        id: newProduct.id,
        name: newProduct.name,
        nama_produk: newProduct.name,
        nama: newProduct.name,
        kategori_id: newProduct.category_id,
        category_id: newProduct.category_id,
        description: newProduct.description,
        deskripsi: newProduct.description,
        price: parseFloat(newProduct.price),
        harga: parseFloat(newProduct.price),
        stock: totalInitialStock,
        stok: totalInitialStock,
        total_stok: totalInitialStock,
        image_url: newProduct.image_url,
        gambar_url: newProduct.image_url,
        variants: createdVariants,
      },
    });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
});

// 4. UPDATE PRODUCT (Admin Only)
export const updateProduct = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const {
    nama,
    nama_produk,
    category_id,
    kategori_id,
    slug,
    deskripsi,
    harga,
    stok,
    ukuran,
    sizes,
    is_active,
  } = updateProductSchema.parse(req.body);

  const prodName = (nama_produk || nama)?.trim();
  const catId = category_id || kategori_id;

  const check = await pool.query('SELECT * FROM products WHERE id = $1', [id]);
  if (check.rows.length === 0) {
    throw new AppError(404, `Produk dengan ID ${id} tidak ditemukan`);
  }

  const current = check.rows[0];
  let imageUrl = current.image_url;

  if (req.file) {
    const uploaded = await uploadImage(req.file.buffer);
    imageUrl = uploaded.url;
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const result = await client.query(
      `UPDATE products
       SET name = COALESCE($1, name),
           category_id = COALESCE($2, category_id),
           slug = COALESCE($3, slug),
           description = COALESCE($4, description),
           price = COALESCE($5, price),
           is_active = COALESCE($6, is_active),
           image_url = $7,
           updated_at = NOW()
       WHERE id = $8
       RETURNING *`,
      [
        prodName || null,
        catId || null,
        slug || null,
        deskripsi || null,
        harga || null,
        is_active !== undefined ? is_active : null,
        imageUrl,
        id,
      ]
    );

    const updated = result.rows[0];

    // Jika stok diupdate, update varian default pertama
    if (stok !== undefined) {
      await client.query(
        `UPDATE product_variants SET stock = $1 WHERE id = (SELECT id FROM product_variants WHERE product_id = $2 ORDER BY id ASC LIMIT 1)`,
        [stok, id]
      );
    }

    // Jika ukuran baru ditambahkan saat edit produk
    if (sizes || ukuran) {
      const sizeList = parseSizes(sizes ?? ukuran);
      const stockVal = stok !== undefined ? stok : 10;
      for (let i = 0; i < sizeList.length; i++) {
        const sz = sizeList[i];
        const existsVar = await client.query(
          'SELECT id FROM product_variants WHERE product_id = $1 AND LOWER(size) = LOWER($2) LIMIT 1',
          [id, sz]
        );
        if (existsVar.rows.length === 0) {
          const sku = `SKU-${id}-${sz.replace(/[^a-zA-Z0-9]/g, '').toUpperCase() || i}-${Math.floor(1000 + Math.random() * 9000)}`;
          await client.query(
            `INSERT INTO product_variants (product_id, sku, size, color, stock)
             VALUES ($1, $2, $3, 'Standard', $4)`,
            [id, sku, sz, stockVal]
          );
        }
      }
    }

    await client.query('COMMIT');

    res.json({
      message: 'Produk berhasil diperbarui',
      data: {
        id: updated.id,
        name: updated.name,
        nama_produk: updated.name,
        nama: updated.name,
        kategori_id: updated.category_id,
        category_id: updated.category_id,
        description: updated.description,
        deskripsi: updated.description,
        price: parseFloat(updated.price),
        harga: parseFloat(updated.price),
        stock: stok !== undefined ? stok : 10,
        stok: stok !== undefined ? stok : 10,
        image_url: updated.image_url,
        gambar_url: updated.image_url,
      },
    });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
});

// 5. DELETE PRODUCT (Admin Only)
export const deleteProduct = asyncHandler(async (req, res) => {
  const { id } = req.params;

  const result = await pool.query(
    'UPDATE products SET is_active = FALSE WHERE id = $1 RETURNING name',
    [id]
  );

  if (result.rows.length === 0) {
    throw new AppError(404, `Produk dengan ID ${id} tidak ditemukan`);
  }

  res.json({
    message: `Produk '${result.rows[0].name}' berhasil dinonaktifkan/dihapus`,
  });
});

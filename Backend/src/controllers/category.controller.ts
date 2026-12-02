import { pool } from '../config/db';
import { AppError } from '../utils/AppError';
import { asyncHandler } from '../utils/asyncHandler';
import { createCategorySchema, updateCategorySchema } from '../validators/category.validator';

const generateSlug = (text: string) => {
  return text
    .toLowerCase()
    .trim()
    .replace(/[^\w\s-]/g, '')
    .replace(/[\s_-]+/g, '-')
    .replace(/^-+|-+$/g, '');
};

// 1. GET ALL CATEGORIES
export const getCategories = asyncHandler(async (_req, res) => {
  const result = await pool.query(`
    SELECT c.id, c.name, c.name AS nama_kategori, c.slug, c.description, c.description AS deskripsi,
           COUNT(p.id)::int AS total_produk
    FROM categories c
    LEFT JOIN products p ON c.id = p.category_id AND p.is_active = TRUE
    GROUP BY c.id
    ORDER BY c.name ASC
  `);

  res.json({
    data: result.rows,
  });
});

// 2. GET CATEGORY BY ID
export const getCategoryById = asyncHandler(async (req, res) => {
  const { id } = req.params;

  const result = await pool.query(
    'SELECT id, name, name AS nama_kategori, slug, description, description AS deskripsi FROM categories WHERE id = $1',
    [id]
  );

  if (result.rows.length === 0) {
    throw new AppError(404, `Kategori dengan ID ${id} tidak ditemukan`);
  }

  res.json({
    data: result.rows[0],
  });
});

// 3. CREATE CATEGORY (Admin Only)
export const createCategory = asyncHandler(async (req, res) => {
  const { nama, nama_kategori, slug, deskripsi } = createCategorySchema.parse(req.body);
  const catName = (nama_kategori || nama)?.trim();

  if (!catName) {
    throw new AppError(400, 'Nama kategori wajib diisi');
  }

  const catSlug = slug || generateSlug(catName);

  const existing = await pool.query(
    'SELECT id FROM categories WHERE LOWER(name) = LOWER($1) OR slug = $2',
    [catName, catSlug]
  );
  if (existing.rows.length > 0) {
    throw new AppError(409, `Kategori '${catName}' atau slug '${catSlug}' sudah ada`);
  }

  const result = await pool.query(
    'INSERT INTO categories (name, slug, description) VALUES ($1, $2, $3) RETURNING id, name, name AS nama_kategori, slug, description, description AS deskripsi',
    [catName, catSlug, deskripsi || null]
  );

  res.status(201).json({
    message: 'Kategori baru berhasil ditambahkan',
    data: result.rows[0],
  });
});

// 4. UPDATE CATEGORY (Admin Only)
export const updateCategory = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { nama, nama_kategori, slug, deskripsi } = updateCategorySchema.parse(req.body);
  const catName = (nama_kategori || nama)?.trim();

  const check = await pool.query('SELECT id, name, slug FROM categories WHERE id = $1', [id]);
  if (check.rows.length === 0) {
    throw new AppError(404, `Kategori dengan ID ${id} tidak ditemukan`);
  }

  let catSlug = slug;
  if (!catSlug && catName && catName !== check.rows[0].name) {
    catSlug = generateSlug(catName);
  }

  const result = await pool.query(
    `UPDATE categories
     SET name = COALESCE($1, name),
         slug = COALESCE($2, slug),
         description = COALESCE($3, description)
     WHERE id = $4
     RETURNING id, name, name AS nama_kategori, slug, description, description AS deskripsi`,
    [catName || null, catSlug || null, deskripsi || null, id]
  );

  res.json({
    message: 'Kategori berhasil diperbarui',
    data: result.rows[0],
  });
});

// 5. DELETE CATEGORY (Admin Only)
export const deleteCategory = asyncHandler(async (req, res) => {
  const { id } = req.params;

  const result = await pool.query('DELETE FROM categories WHERE id = $1 RETURNING name', [id]);

  if (result.rows.length === 0) {
    throw new AppError(404, `Kategori dengan ID ${id} tidak ditemukan`);
  }

  res.json({
    message: `Kategori '${result.rows[0].name}' berhasil dihapus`,
  });
});

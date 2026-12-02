import bcrypt from 'bcryptjs';
import { pool } from '../config/db';
import { AppError } from '../utils/AppError';
import { asyncHandler } from '../utils/asyncHandler';
import { signToken } from '../utils/jwt';
import { loginSchema, registerSchema, updateProfileSchema } from '../validators/auth.validator';

const mapRoleToFrontend = (role: string) =>
  role?.toLowerCase() === 'admin' ? 'ADMIN' : 'PEMBELI';

// 1. REGISTER
export const register = asyncHandler(async (req, res) => {
  const { nama, name, email, password, phone, no_hp, noHp, alamat, role } = registerSchema.parse(req.body);
  const userName = (nama || name)?.trim();
  const userPhone = (phone || no_hp || noHp)?.trim() || null;

  if (!userName) {
    throw new AppError(400, 'Nama pengguna wajib diisi');
  }

  // Cek apakah email sudah terdaftar
  const existing = await pool.query('SELECT id FROM users WHERE email = $1', [email]);
  if (existing.rows.length > 0) {
    throw new AppError(409, 'Email sudah terdaftar. Silakan login atau gunakan email lain');
  }

  const hashedPassword = await bcrypt.hash(password, 10);
  const userRole = (role?.toLowerCase() === 'admin' ? 'admin' : 'buyer') as 'admin' | 'buyer';

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Simpan ke tabel users
    const result = await client.query(
      `INSERT INTO users (name, email, password_hash, phone, role)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, name, email, phone, role, is_active, created_at`,
      [userName, email, hashedPassword, userPhone, userRole]
    );

    const newUser = result.rows[0];

    // Jika alamat disertakan, simpan ke tabel addresses
    if (alamat && alamat.trim().length > 0) {
      await client.query(
        `INSERT INTO addresses (user_id, label, recipient_name, phone, full_address, city, province, is_default)
         VALUES ($1, 'Home', $2, $3, $4, 'City', 'Province', TRUE)`,
        [newUser.id, userName, userPhone || '0800000000', alamat.trim()]
      );
    }

    await client.query('COMMIT');

    const token = signToken(newUser.id, newUser.role, newUser.email, newUser.name);

    res.status(201).json({
      message: 'Registrasi berhasil',
      token,
      user: {
        id: newUser.id,
        name: newUser.name,
        nama: newUser.name,
        email: newUser.email,
        role: mapRoleToFrontend(newUser.role),
        phone: newUser.phone,
        no_hp: newUser.phone,
        alamat: alamat || null,
        created_at: newUser.created_at,
      },
    });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
});

// 2. LOGIN
export const login = asyncHandler(async (req, res) => {
  const { email, password } = loginSchema.parse(req.body);

  const result = await pool.query(
    `SELECT u.id, u.name, u.email, u.password_hash, u.role, u.phone, u.is_active, u.created_at,
            (SELECT a.full_address FROM addresses a WHERE a.user_id = u.id ORDER BY a.is_default DESC, a.id DESC LIMIT 1) AS alamat
     FROM users u
     WHERE u.email = $1`,
    [email]
  );

  const user = result.rows[0];

  if (!user || !user.is_active) {
    throw new AppError(401, 'Email atau password salah');
  }

  const isMatch = await bcrypt.compare(password, user.password_hash);
  if (!isMatch) {
    throw new AppError(401, 'Email atau password salah');
  }

  const token = signToken(user.id, user.role, user.email, user.name);

  res.json({
    message: `Login berhasil! Selamat datang, ${user.name}`,
    token,
    user: {
      id: user.id,
      name: user.name,
      nama: user.name,
      email: user.email,
      role: mapRoleToFrontend(user.role),
      phone: user.phone,
      no_hp: user.phone,
      alamat: user.alamat || null,
      created_at: user.created_at,
    },
  });
});

// 3. LOGOUT
export const logout = asyncHandler(async (_req, res) => {
  res.json({
    message: 'Logout berhasil! Silakan bersihkan token pada client',
  });
});

// 4. GET PROFILE (User Sedang Login)
export const getProfile = asyncHandler(async (req, res) => {
  const userId = req.user?.id;

  const result = await pool.query(
    `SELECT u.id, u.name, u.email, u.role, u.phone, u.is_active, u.created_at,
            (SELECT a.full_address FROM addresses a WHERE a.user_id = u.id ORDER BY a.is_default DESC, a.id DESC LIMIT 1) AS alamat
     FROM users u
     WHERE u.id = $1`,
    [userId]
  );

  if (result.rows.length === 0) {
    throw new AppError(404, 'Pengguna tidak ditemukan');
  }

  const user = result.rows[0];

  res.json({
    user: {
      id: user.id,
      name: user.name,
      nama: user.name,
      email: user.email,
      role: mapRoleToFrontend(user.role),
      phone: user.phone,
      no_hp: user.phone,
      alamat: user.alamat || null,
      created_at: user.created_at,
    },
  });
});

// 5. UPDATE PROFILE
export const updateProfile = asyncHandler(async (req, res) => {
  const userId = req.user?.id;
  const { nama, name, no_hp, noHp, alamat } = updateProfileSchema.parse(req.body);
  const userName = (nama || name)?.trim();
  const userPhone = (no_hp || noHp)?.trim();

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const result = await client.query(
      `UPDATE users
       SET name = COALESCE($1, name),
           phone = COALESCE($2, phone),
           updated_at = NOW()
       WHERE id = $3
       RETURNING id, name, email, role, phone, is_active, created_at`,
      [userName || null, userPhone || null, userId]
    );

    const updatedUser = result.rows[0];

    // Jika alamat diupdate, update alamat default atau buat baru
    if (alamat && alamat.trim().length > 0) {
      const addrCheck = await client.query(
        'SELECT id FROM addresses WHERE user_id = $1 ORDER BY is_default DESC, id DESC LIMIT 1',
        [userId]
      );
      if (addrCheck.rows.length > 0) {
        await client.query('UPDATE addresses SET full_address = $1 WHERE id = $2', [alamat.trim(), addrCheck.rows[0].id]);
      } else {
        await client.query(
          `INSERT INTO addresses (user_id, label, recipient_name, phone, full_address, city, province, is_default)
           VALUES ($1, 'Home', $2, $3, $4, 'City', 'Province', TRUE)`,
          [userId, updatedUser.name, updatedUser.phone || '0800000000', alamat.trim()]
        );
      }
    }

    await client.query('COMMIT');

    res.json({
      message: 'Profil berhasil diperbarui',
      user: {
        id: updatedUser.id,
        name: updatedUser.name,
        nama: updatedUser.name,
        email: updatedUser.email,
        role: mapRoleToFrontend(updatedUser.role),
        phone: updatedUser.phone,
        no_hp: updatedUser.phone,
        alamat: alamat || null,
        created_at: updatedUser.created_at,
      },
    });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
});

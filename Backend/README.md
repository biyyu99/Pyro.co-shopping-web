# 🔥 Pyro.co Backend API (Express + TypeScript)

Backend RESTful API untuk platform e-commerce / toko online **Pyro.co**, dibangun menggunakan **Express.js**, **TypeScript**, **PostgreSQL**, dan **Cloudinary**. 

Backend ini **sudah 100% disesuaikan dengan skema database PostgreSQL Anda (`SQL.sql`)** tanpa menulis ulang kode `CREATE TABLE` di dalam kode aplikasi. Koneksi langsung menggunakan `pg.Pool` murni.

---

## 🚀 Fitur Utama & Kesesuaian Skema Database

1. **Autentikasi (Tabel `users`)**
   - Registrasi & Login (`nama, email, password_hash, no_hp, role`)
   - Role sesuai PostgreSQL ENUM `user_role`: `'admin'` dan `'pembeli'`
   - Kompatibel dengan password hash bcrypt (yang dihasilkan oleh `crypt()` / `gen_salt('bf')` di `SQL.sql`)
   - Trigger otomatis `trg_create_cart` di database membuat keranjang belanja ketika pembeli baru mendaftar

2. **Kategori Produk (Tabel `categories`)**
   - `id, nama, slug, deskripsi`
   - Publik: Melihat daftar kategori beserta total produk aktif di dalamnya
   - Admin: Tambah, edit, dan hapus kategori

3. **Katalog Produk & Varian (Tabel `products` & `product_variants`)**
   - Kolom: `category_id, nama, slug, deskripsi, brand, gender, harga, gambar_url, is_active`
   - Filter lengkap:
     - **Filter Kategori**: `?kategori=Atasan` atau `?category_id=1`
     - **Filter Gender**: `?gender=pria` / `wanita` / `unisex` / `anak`
     - **Pencarian**: `?search=kaos` (mencari pada nama produk & deskripsi)
     - **Filter Rentang Harga**: `?min_harga=50000&max_harga=250000`
     - **Sortir**: `?sort=termurah`, `?sort=termahal`, atau `?sort=terbaru`
     - **Pagination**: `?page=1&limit=10`
   - Detail produk menyertakan varian ukuran, warna, dan stok dari tabel `product_variants`
   - Upload & Hapus Foto Produk otomatis ke **Cloudinary** (Khusus Admin)

4. **Keranjang Belanja (Tabel `carts` & `cart_items`)**
   - Terhubung dengan varian produk (`variant_id`, ukuran, warna)
   - Tambah barang, ubah kuantitas, hapus barang, atau kosongkan keranjang
   - Mengambil data belanja pembeli lengkap dengan subtotal per barang

5. **Pesanan & Checkout (Tabel `orders`, `order_items`, `payments`)**
   - Menjalankan fungsi atomik database `checkout(p_user_id, p_address_id, p_metode, p_ongkir)` yang ada di `SQL.sql`
   - Pengurangan stok varian aman dari race-condition di level PostgreSQL
   - Pembatalan pesanan menjalankan fungsi `cancel_order(p_order_id)` yang otomatis mengembalikan stok produk
   - Admin dapat memperbarui status pesanan (`menunggu_pembayaran`, `sudah_dibeli`, `dikirim`, `selesai`, `dibatalkan`) dan nomor resi

6. **Dashboard Lengkap (Menggunakan SQL Views di `SQL.sql`)**
   - **Dashboard Admin (`/api/dashboard/admin`)**:
     - Menggunakan view `v_admin_summary`, `v_admin_pesanan`, dan `v_admin_stok_produk`
     - Total omset, rincian status pesanan, stok produk menipis (<= 5), dan barang paling laris
   - **Dashboard Pembeli (`/api/dashboard/pembeli`)**:
     - Menggunakan view `v_riwayat_pesanan`, `v_keranjang`
     - Profil ringkas, total pengeluaran belanja selesai, pesanan aktif, total item di keranjang

---

## 📁 Struktur Folder

```text
Backend/
├── src/
│   ├── config/
│   │   ├── cloudinary.ts     # Konfigurasi Cloudinary SDK
│   │   ├── db.ts             # Koneksi murni PostgreSQL (pg.Pool)
│   │   └── env.ts            # Validasi konfigurasi .env (Zod)
│   ├── controllers/
│   │   ├── auth.controller.ts       # Register, Login, Logout, Profile
│   │   ├── category.controller.ts   # CRUD Kategori (nama, slug, deskripsi)
│   │   ├── product.controller.ts    # CRUD Produk & Varian (Cloudinary & Filter)
│   │   ├── cart.controller.ts       # Keranjang Belanja Pembeli
│   │   ├── order.controller.ts      # Checkout, Riwayat Pesanan, Cancel Order
│   │   └── dashboard.controller.ts  # Dashboard Admin & Pembeli via SQL Views
│   ├── middleware/
│   │   ├── auth.ts           # JWT Auth & Cek Role ('admin' / 'pembeli')
│   │   ├── errorHandler.ts   # Global Error Handler
│   │   └── upload.ts         # Multer Memory Storage untuk Foto
│   ├── routes/
│   │   ├── auth.routes.ts
│   │   ├── category.routes.ts
│   │   ├── product.routes.ts
│   │   ├── cart.routes.ts
│   │   ├── order.routes.ts
│   │   ├── dashboard.routes.ts
│   │   └── index.ts          # Root API router (/api)
│   ├── types/
│   │   └── express.d.ts      # Definisi Request.user
│   ├── utils/
│   │   ├── AppError.ts       # Custom Error
│   │   ├── asyncHandler.ts   # Async wrapper Express
│   │   ├── imageUpload.ts    # Helper Cloudinary
│   │   └── jwt.ts            # Helper Sign JWT Token
│   ├── validators/           # Skema validasi Zod
│   ├── app.ts                # Setup Express, Helmet, CORS
│   └── server.ts             # Entry point server
├── .env                      # File konfigurasi lokal Anda
├── .env.example              # Template variabel konfigurasi
├── README.md
├── package.json
└── tsconfig.json
```

---

## ⚙️ Cara Menjalankan

1. Pastikan database Anda sudah dibuat dan file `SQL.sql` sudah dieksekusi di PostgreSQL:
   ```bash
   createdb toko_fashion
   psql -d toko_fashion -f ../SQL.sql
   ```
2. Pastikan isi file `.env` di folder `Backend` sudah sesuai:
   ```env
   PORT=5000
   DB_HOST=127.0.0.1
   DB_PORT=5432
   DB_USER=postgres
   DB_PASSWORD=password_postgresql_anda
   DB_NAME=toko_fashion
   ```
3. Jalankan server:
   ```bash
   npm run dev
   ```
   Server aktif di `http://localhost:5000` (Base API: `http://localhost:5000/api`).

---

## 🔑 Akun Default dari `SQL.sql`

| Role | Email | Password | Keterangan |
| :--- | :--- | :--- | :--- |
| **admin** | `admin@tokofashion.com` | `admin123` | Akses penuh dashboard admin, kelola kategori, produk, dan order |
| **pembeli** | `budi@mail.com` | `pembeli123` | Contoh pembeli Budi Santoso |
| **pembeli** | `siti@mail.com` | `pembeli123` | Contoh pembeli Siti Aminah |

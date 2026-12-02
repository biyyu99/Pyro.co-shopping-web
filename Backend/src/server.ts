import app from './app';
import { pool } from './config/db';
import { env } from './config/env';

async function start() {
  try {
    // Tes koneksi ke database PostgreSQL
    const client = await pool.connect();
    client.release();
    console.log(`✅ Terhubung ke database PostgreSQL (${env.DB_NAME})`);
  } catch (error: any) {
    console.error('⚠️ Gagal terhubung ke PostgreSQL.');
    console.error('Pesan error:', error.message);
    console.log('💡 Pastikan PostgreSQL aktif dan isi password di file .env sudah sesuai.');
  }

  // Mendengarkan di 0.0.0.0 agar dapat diakses dari Flutter Android Emulator (10.0.2.2), HP fisik, maupun localhost
  const host = '0.0.0.0';
  app.listen(env.PORT, host, () => {
    console.log(` Server Pyro.co berjalan di http://localhost:${env.PORT}`);
    console.log(` Base API URL: http://localhost:${env.PORT}/api`);
    console.log(` Untuk Android Emulator gunakan: http://10.0.2.2:${env.PORT}/api`);
  });
}

start();

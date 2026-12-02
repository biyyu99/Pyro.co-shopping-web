# Pyro.co Frontend (Flutter Web)

Frontend e-commerce minimalis untuk **Pyro.co**, terhubung ke Express Backend di `http://localhost:5000/api`.

## Menjalankan Aplikasi

1. Pastikan Backend berjalan terlebih dahulu:
   ```powershell
   cd "d:\PROJEK SEMESTER\Pyro.co\Backend"
   npm run dev
   ```

2. Jalankan Frontend Flutter Web di port `3000`:
   ```powershell
   cd "d:\PROJEK SEMESTER\Pyro.co\Frontend"
   flutter run -d chrome --release --web-port 3000
   ```

> **Catatan**: Gunakan `--release` jika `flutter run -d chrome` (mode debug) mengalami `TimeoutException` pada `WebkitDebugger.enable` (masalah kompatibilitas `dwds` pada versi Chrome tertentu).

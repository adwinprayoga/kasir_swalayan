# Kasir Swalayan

Aplikasi kasir Flutter untuk alur katalog barang, keranjang belanja, pembayaran tunai, pembayaran online melalui Midtrans Snap, dan riwayat transaksi.

## Hierarki aplikasi

```text
lib/
  main.dart                     # tema, provider, dan halaman awal
  models/                       # model karyawan dan transaksi
  pages/
    login_page.dart             # autentikasi kasir
    main_page.dart              # navigasi Dashboard, Riwayat, dan Kasir
    dashboard_page.dart         # ringkasan penjualan
    pos_page.dart               # pencarian produk, keranjang, checkout
    history_page.dart           # daftar transaksi
    detail_page.dart            # rincian dan hapus transaksi
  providers/                    # state sesi dan transaksi
  services/
    database_helper.dart        # penyimpanan SQLite lokal
    payment_gateway_service.dart # komunikasi aplikasi ke backend pembayaran
server/
  src/index.js                  # API Snap, status transaksi, dan webhook
```

## Jalankan aplikasi

Prasyarat: Flutter/Dart sesuai batas SDK dalam `pubspec.yaml`, Node.js 20+, dan perangkat Android atau emulator.

1. Jalankan `flutter pub get` dari folder proyek.
2. Jalankan backend:

   ```powershell
   cd server
   Copy-Item .env.example .env
   # Isi kunci Sandbox Midtrans di .env
   npm install
   npm start
   ```

3. Jalankan aplikasi pada Android Emulator. Alamat backend bawaan adalah `http://10.0.2.2:8080`. Untuk perangkat fisik, gunakan backend dengan URL HTTPS yang dapat diakses dari perangkat:

   ```powershell
   flutter run --dart-define=API_BASE_URL=https://alamat-backend-anda
   ```

Untuk deployment, gunakan URL HTTPS publik dan atur `API_BASE_URL` ke alamat tersebut.

## Midtrans Sandbox

1. Buat akun merchant Midtrans dan ambil **Server Key** serta **Signature Key** Sandbox dari dashboard.
2. Masukkan nilainya ke `server/.env`. Jangan menaruh Server Key atau Signature Key di Flutter, repositori, atau aplikasi yang dibagikan.
3. Atur `MIDTRANS_IS_PRODUCTION=false` untuk Sandbox.
4. Publikasikan backend ke HTTPS agar Midtrans dapat mengirim notifikasi ke `/api/payments/notification`, lalu daftarkan URL tersebut sebagai Payment Notification URL di dashboard. Atur juga Finish, Unfinish, dan Error URL pada pengaturan Snap.
5. Gunakan transaksi uji Sandbox. Pembayaran online dicatat ke riwayat setelah status `settlement` atau `capture` diterima dari API status Midtrans.

API backend menyediakan:

- `POST /api/payments/snap` untuk membuat Snap token dan URL checkout.
- `GET /api/payments/:orderId` untuk mengambil status langsung dari Midtrans.
- `POST /api/payments/notification` untuk menerima notifikasi dan memverifikasi signature serta nominal.

## Dashboard dan laporan

- Omzet hari ini dibandingkan dengan kemarin.
- Omzet bulan berjalan (MTD) dibandingkan jumlah hari yang sama pada bulan lalu (LM).
- Omzet tahun berjalan (YTD) dibandingkan tanggal yang sama pada tahun lalu (LY).
- Jumlah transaksi, rata-rata nilai struk, bauran pembayaran tunai/QRIS, serta transaksi terbaru.
- Laba kotor estimasi dihitung dari harga jual dikurangi harga modal yang tersimpan pada transaksi.
- Riwayat bisa dicari dan difilter berdasarkan tanggal serta metode pembayaran.

Laporan saat ini mengikuti transaksi kasir yang sedang login. Harga modal produk di POS masih contoh untuk demo, jadi sesuaikan dengan modal pemasok sebelum memakai angka laba sebagai laporan usaha. Transaksi lama yang belum memiliki data modal tetap tercatat untuk omzet, tetapi tidak dimasukkan ke perhitungan laba.

## Akun demo

- `kasir1` / `123`
- `kasir2` / `123`

Akun tersebut hanya untuk demonstrasi kelas, bukan untuk penggunaan produksi.

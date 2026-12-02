double _toDouble(dynamic value, [double fallback = 0.0]) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

int _toInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

class UserModel {
  final int id;
  final String name;
  final String email;
  final String role; // 'ADMIN' or 'PEMBELI'
  final String? alamat;
  final String? noHp;
  final String? createdAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.alamat,
    this.noHp,
    this.createdAt,
  });

  bool get isAdmin => role.toUpperCase() == 'ADMIN';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? json['nama'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'PEMBELI').toString(),
      alamat: json['alamat']?.toString(),
      noHp: json['no_hp']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'alamat': alamat,
        'no_hp': noHp,
        'created_at': createdAt,
      };
}

class CategoryModel {
  final int id;
  final String namaKategori;
  final String? deskripsi;
  final int totalProduk;

  const CategoryModel({
    required this.id,
    required this.namaKategori,
    this.deskripsi,
    this.totalProduk = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: _toInt(json['id']),
      namaKategori: (json['nama_kategori'] ?? json['nama'] ?? '').toString(),
      deskripsi: json['deskripsi']?.toString(),
      totalProduk: _toInt(json['total_produk']),
    );
  }
}

class ProductVariantModel {
  final int variantId;
  final String ukuran;
  final String warna;
  final int stok;

  const ProductVariantModel({
    required this.variantId,
    required this.ukuran,
    required this.warna,
    required this.stok,
  });

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) {
    return ProductVariantModel(
      variantId: _toInt(json['variant_id'] ?? json['id']),
      ukuran: (json['ukuran'] ?? json['size'] ?? 'All').toString(),
      warna: (json['warna'] ?? json['color'] ?? 'Standard').toString(),
      stok: _toInt(json['stok'] ?? json['stock']),
    );
  }
}

class ProductModel {
  final int id;
  final String namaProduk;
  final String? deskripsi;
  final String? brand;
  final double harga;
  final int stok;
  final int? kategoriId;
  final String? namaKategori;
  final String? imageUrl;
  final String? createdAt;
  final List<ProductVariantModel> variants;

  const ProductModel({
    required this.id,
    required this.namaProduk,
    this.deskripsi,
    this.brand,
    required this.harga,
    required this.stok,
    this.kategoriId,
    this.namaKategori,
    this.imageUrl,
    this.createdAt,
    this.variants = const [],
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawVariants =
        json['variants'] ?? json['varian_ukuran'] ?? json['size_variants'];
    final List<ProductVariantModel> parsedVariants = rawVariants is List
        ? rawVariants
            .whereType<Map<String, dynamic>>()
            .map(ProductVariantModel.fromJson)
            .toList()
        : [];

    return ProductModel(
      id: _toInt(json['id']),
      namaProduk: (json['nama_produk'] ?? json['nama'] ?? '').toString(),
      deskripsi: json['deskripsi']?.toString(),
      brand: json['brand']?.toString(),
      harga: _toDouble(json['harga']),
      stok: _toInt(json['stok'] ?? json['total_stok']),
      kategoriId: (json['kategori_id'] ?? json['category_id']) != null
          ? _toInt(json['kategori_id'] ?? json['category_id'])
          : null,
      namaKategori: (json['nama_kategori'] ?? json['kategori'])?.toString(),
      imageUrl: (json['image_url'] ?? json['gambar_url'])?.toString(),
      createdAt: json['created_at']?.toString(),
      variants: parsedVariants,
    );
  }
}

class PaginationInfo {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const PaginationInfo({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      total: _toInt(json['total']),
      page: _toInt(json['page'], 1),
      limit: _toInt(json['limit'], 10),
      totalPages: _toInt(json['totalPages'], 1),
    );
  }
}

class CartItemModel {
  final int id;
  final int productId;
  final int? variantId;
  final String? ukuran;
  final String? warna;
  final int jumlah;
  final String namaProduk;
  final double harga;
  final int stok;
  final String? imageUrl;
  final double subtotal;

  const CartItemModel({
    required this.id,
    required this.productId,
    this.variantId,
    this.ukuran,
    this.warna,
    required this.jumlah,
    required this.namaProduk,
    required this.harga,
    required this.stok,
    this.imageUrl,
    required this.subtotal,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: _toInt(json['id'] ?? json['cart_item_id']),
      productId: _toInt(json['product_id']),
      variantId:
          json['variant_id'] != null ? _toInt(json['variant_id']) : null,
      ukuran: json['ukuran']?.toString(),
      warna: json['warna']?.toString(),
      jumlah: _toInt(json['jumlah'], 1),
      namaProduk: (json['nama_produk'] ?? '').toString(),
      harga: _toDouble(json['harga']),
      stok: _toInt(json['stok']),
      imageUrl: (json['image_url'] ?? json['gambar_url'])?.toString(),
      subtotal: _toDouble(json['subtotal']),
    );
  }
}

class OrderItemModel {
  final int? id;
  final int? variantId;
  final int? productId;
  final String namaProduk;
  final String? ukuran;
  final String? warna;
  final double harga;
  final int jumlah;
  final double subtotal;
  final String? imageUrl;

  const OrderItemModel({
    this.id,
    this.variantId,
    this.productId,
    required this.namaProduk,
    this.ukuran,
    this.warna,
    required this.harga,
    required this.jumlah,
    required this.subtotal,
    this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'] != null ? _toInt(json['id']) : null,
      variantId:
          json['variant_id'] != null ? _toInt(json['variant_id']) : null,
      productId: json['product_id'] != null ? _toInt(json['product_id']) : null,
      namaProduk: (json['nama_produk'] ?? '').toString(),
      ukuran: json['ukuran']?.toString(),
      warna: json['warna']?.toString(),
      harga: _toDouble(json['harga'] ?? json['harga_satuan']),
      jumlah: _toInt(json['jumlah'], 1),
      subtotal: _toDouble(json['subtotal']),
      imageUrl: (json['image_url'] ?? json['gambar_url'])?.toString(),
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final int userId;
  final double totalHarga;
  final String status;
  final String alamatPengiriman;
  final String metodePembayaran;
  final String? noResi;
  final String? catatan;
  final String? createdAt;
  final String? namaPembeli;
  final String? emailPembeli;
  final String? noHpPembeli;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.userId,
    required this.totalHarga,
    required this.status,
    required this.alamatPengiriman,
    required this.metodePembayaran,
    this.noResi,
    this.catatan,
    this.createdAt,
    this.namaPembeli,
    this.emailPembeli,
    this.noHpPembeli,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final List<OrderItemModel> parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(OrderItemModel.fromJson)
            .toList()
        : [];

    return OrderModel(
      id: _toInt(json['id']),
      orderNumber: (json['order_number'] ?? json['kode_order'] ?? '').toString(),
      userId: _toInt(json['user_id']),
      totalHarga: _toDouble(json['total_harga'] ?? json['total']),
      status: (json['status'] ?? 'Menunggu Pembayaran').toString(),
      alamatPengiriman:
          (json['alamat_pengiriman'] ?? json['alamat_kirim'] ?? '').toString(),
      metodePembayaran:
          (json['metode_pembayaran'] ?? 'Transfer Bank').toString(),
      noResi: json['no_resi']?.toString(),
      catatan: json['catatan']?.toString(),
      createdAt: json['created_at']?.toString(),
      namaPembeli: (json['nama_pembeli'] ?? json['pembeli'])?.toString(),
      emailPembeli: json['email_pembeli']?.toString(),
      noHpPembeli: json['no_hp_pembeli']?.toString(),
      items: parsedItems,
    );
  }
}

class AdminDashboardData {
  final double totalPendapatan;
  final int totalPesanan;
  final int totalProduk;
  final int totalPembeli;
  final Map<String, int> statusPesanan;
  final List<Map<String, dynamic>> pesananTerbaru;
  final List<Map<String, dynamic>> stokMenipis;
  final List<Map<String, dynamic>> produkTerlaris;

  const AdminDashboardData({
    required this.totalPendapatan,
    required this.totalPesanan,
    required this.totalProduk,
    required this.totalPembeli,
    required this.statusPesanan,
    required this.pesananTerbaru,
    required this.stokMenipis,
    required this.produkTerlaris,
  });

  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    final ringkasan = (json['ringkasan'] as Map<String, dynamic>?) ?? {};
    final statusRaw = (json['status_pesanan'] as Map<String, dynamic>?) ?? {};
    return AdminDashboardData(
      totalPendapatan: _toDouble(ringkasan['total_pendapatan']),
      totalPesanan: _toInt(ringkasan['total_pesanan']),
      totalProduk: _toInt(ringkasan['total_produk']),
      totalPembeli: _toInt(ringkasan['total_pembeli']),
      statusPesanan: {
        'Menunggu Pembayaran': _toInt(statusRaw['menunggu']),
        'Diproses': _toInt(statusRaw['diproses']),
        'Dikirim': _toInt(statusRaw['dikirim']),
        'Selesai': _toInt(statusRaw['selesai']),
        'Dibatalkan': _toInt(statusRaw['dibatalkan']),
      },
      pesananTerbaru: ((json['pesanan_terbaru'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      stokMenipis: ((json['stok_menipis'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      produkTerlaris: ((json['produk_terlaris'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
    );
  }
}

class BuyerDashboardData {
  final UserModel? profil;
  final double totalPengeluaran;
  final int totalPesanan;
  final int pesananAktif;
  final int pesananSelesai;
  final int totalItemKeranjang;
  final List<Map<String, dynamic>> pesananTerakhir;

  const BuyerDashboardData({
    this.profil,
    required this.totalPengeluaran,
    required this.totalPesanan,
    required this.pesananAktif,
    required this.pesananSelesai,
    required this.totalItemKeranjang,
    required this.pesananTerakhir,
  });

  factory BuyerDashboardData.fromJson(Map<String, dynamic> json) {
    final stats = (json['statistik'] as Map<String, dynamic>?) ?? {};
    return BuyerDashboardData(
      profil: json['profil'] is Map<String, dynamic>
          ? UserModel.fromJson(json['profil'] as Map<String, dynamic>)
          : null,
      totalPengeluaran: _toDouble(stats['total_pengeluaran']),
      totalPesanan: _toInt(stats['total_pesanan']),
      pesananAktif: _toInt(stats['pesanan_aktif']),
      pesananSelesai: _toInt(stats['pesanan_selesai']),
      totalItemKeranjang: _toInt(stats['total_item_keranjang']),
      pesananTerakhir: ((json['pesanan_terakhir'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
    );
  }
}

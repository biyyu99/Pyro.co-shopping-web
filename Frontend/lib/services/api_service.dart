import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ProductsResponse {
  final List<ProductModel> products;
  final PaginationInfo pagination;

  const ProductsResponse({
    required this.products,
    required this.pagination,
  });
}

class CartResponse {
  final List<CartItemModel> items;
  final int totalItem;
  final double totalBelanja;

  const CartResponse({
    required this.items,
    required this.totalItem,
    required this.totalBelanja,
  });
}

class AuthResponse {
  final String token;
  final UserModel user;
  final String message;

  const AuthResponse({
    required this.token,
    required this.user,
    required this.message,
  });
}

class ApiService {
  String? _token;
  AppLocale _locale = AppLocale.id;

  void setToken(String? token) {
    _token = token;
  }

  void setLocale(AppLocale locale) {
    _locale = locale;
  }

  String _translateMessage(String msg) {
    if (_locale != AppLocale.en) return msg;

    const exactMap = <String, String>{
      'Email atau password salah': 'Invalid email or password',
      'Email sudah terdaftar. Silakan login atau gunakan email lain':
          'Email is already registered. Please sign in or use another email',
      'Nama pengguna wajib diisi': 'Name is required',
      'Token tidak ditemukan. Silakan login terlebih dahulu':
          'Token not found. Please sign in first',
      'Token tidak valid atau sudah kedaluwarsa': 'Invalid or expired token',
      'Silakan login terlebih dahulu': 'Please sign in first',
      'Registrasi berhasil': 'Registration successful',
      'Profil berhasil diperbarui': 'Profile updated successfully',
      'Pengguna tidak ditemukan': 'User not found',
      'Pesanan tidak ditemukan': 'Order not found',
      'Pesanan berhasil dibuat!': 'Order placed successfully!',
      'Barang berhasil ditambahkan ke keranjang': 'Item added to cart',
      'Item keranjang tidak ditemukan': 'Cart item not found',
      'Varian produk tidak ditemukan': 'Product variant not found',
      'Format email tidak valid': 'Invalid email format',
      'Password minimal 6 karakter': 'Password must be at least 6 characters',
      'Password tidak boleh kosong': 'Password cannot be empty',
      'Nama minimal 2 karakter': 'Name must be at least 2 characters',
    };

    if (exactMap.containsKey(msg)) return exactMap[msg]!;
    if (msg.startsWith('Login berhasil! Selamat datang, ')) {
      final name = msg.replaceFirst('Login berhasil! Selamat datang, ', '');
      return 'Sign in successful! Welcome, $name';
    }
    if (msg.startsWith('Stok tidak mencukupi')) {
      return msg.replaceFirst('Stok tidak mencukupi', 'Insufficient stock');
    }
    if (msg.startsWith('Terjadi kesalahan pada server')) {
      return msg.replaceFirst(
          'Terjadi kesalahan pada server', 'Server error occurred');
    }
    return msg;
  }

  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};
    if (json) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  dynamic _decodeResponse(http.Response response) {
    Map<String, dynamic> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {
        // Non-JSON response
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final rawMessage = body['message']?.toString() ??
        body['error']?.toString() ??
        'Terjadi kesalahan pada server (${response.statusCode})';
    throw ApiException(response.statusCode, _translateMessage(rawMessage));
  }

  // ==================== AUTH ====================

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return AuthResponse(
      token: data['token'].toString(),
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      message: _translateMessage(
        (data['message'] ?? 'Login berhasil').toString(),
      ),
    );
  }

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    String role = 'PEMBELI',
    String? alamat,
    String? noHp,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register'),
      headers: _headers(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        if (alamat != null && alamat.trim().isNotEmpty) 'alamat': alamat.trim(),
        if (noHp != null && noHp.trim().isNotEmpty) 'no_hp': noHp.trim(),
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return AuthResponse(
      token: data['token'].toString(),
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      message: _translateMessage(
        (data['message'] ?? 'Registrasi berhasil').toString(),
      ),
    );
  }

  Future<void> logout() async {
    try {
      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
        headers: _headers(),
      );
    } catch (_) {
      // Stateless JWT logout
    }
  }

  Future<UserModel> getProfile() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/auth/me'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<UserModel> updateProfile({
    String? name,
    String? alamat,
    String? noHp,
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/auth/me'),
      headers: _headers(),
      body: jsonEncode({
        'name': ?name,
        'alamat': ?alamat,
        'no_hp': ?noHp,
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  // ==================== CATEGORIES ====================

  Future<List<CategoryModel>> getCategories() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/categories'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final list = (data['data'] as List?) ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();
  }

  Future<CategoryModel> createCategory({
    required String namaKategori,
    String? deskripsi,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/categories'),
      headers: _headers(),
      body: jsonEncode({
        'nama_kategori': namaKategori,
        if (deskripsi != null && deskripsi.trim().isNotEmpty)
          'deskripsi': deskripsi.trim(),
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return CategoryModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<CategoryModel> updateCategory({
    required int id,
    String? namaKategori,
    String? deskripsi,
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/categories/$id'),
      headers: _headers(),
      body: jsonEncode({
        'nama_kategori': ?namaKategori,
        'deskripsi': ?deskripsi,
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return CategoryModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCategory(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/categories/$id'),
      headers: _headers(),
    );
    _decodeResponse(res);
  }

  // ==================== PRODUCTS ====================

  Future<ProductsResponse> getProducts({
    int? kategoriId,
    String? kategori,
    String? search,
    double? minHarga,
    double? maxHarga,
    String? sort, // 'terbaru' | 'termurah' | 'termahal'
    int page = 1,
    int limit = 12,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (kategoriId != null) query['kategori_id'] = kategoriId.toString();
    if (kategori != null && kategori.isNotEmpty) query['kategori'] = kategori;
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (minHarga != null) query['min_harga'] = minHarga.toStringAsFixed(0);
    if (maxHarga != null) query['max_harga'] = maxHarga.toStringAsFixed(0);
    if (sort != null && sort.isNotEmpty) query['sort'] = sort;

    final uri = Uri.parse('${ApiConfig.baseUrl}/products')
        .replace(queryParameters: query);
    final res = await http.get(uri, headers: _headers());
    final data = _decodeResponse(res) as Map<String, dynamic>;

    final list = ((data['data'] as List?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ProductModel.fromJson)
        .toList();
    final pagination = PaginationInfo.fromJson(
      (data['pagination'] as Map<String, dynamic>?) ?? {},
    );
    return ProductsResponse(products: list, pagination: pagination);
  }

  Future<ProductModel> getProductById(int id) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/products/$id'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> createProduct({
    required String namaProduk,
    String? deskripsi,
    String? brand,
    required double harga,
    required int stok,
    int? kategoriId,
    String? ukuran,
    String? warna,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/products'),
    );
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.fields['nama_produk'] = namaProduk;
    if (deskripsi != null && deskripsi.trim().isNotEmpty) {
      req.fields['deskripsi'] = deskripsi.trim();
    }
    if (brand != null && brand.trim().isNotEmpty) {
      req.fields['brand'] = brand.trim();
    }
    req.fields['harga'] = harga.toStringAsFixed(0);
    req.fields['stok'] = stok.toString();
    if (kategoriId != null) {
      req.fields['kategori_id'] = kategoriId.toString();
    }
    if (ukuran != null && ukuran.trim().isNotEmpty) {
      req.fields['ukuran'] = ukuran.trim();
    }
    if (warna != null && warna.trim().isNotEmpty) {
      req.fields['warna'] = warna.trim();
    }
    if (imageBytes != null && imageBytes.isNotEmpty) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageFileName ?? 'product.jpg',
        ),
      );
    }

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> updateProduct({
    required int id,
    String? namaProduk,
    String? deskripsi,
    String? brand,
    double? harga,
    int? stok,
    int? kategoriId,
    String? ukuran,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    final req = http.MultipartRequest(
      'PUT',
      Uri.parse('${ApiConfig.baseUrl}/products/$id'),
    );
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    if (namaProduk != null) req.fields['nama_produk'] = namaProduk;
    if (deskripsi != null) req.fields['deskripsi'] = deskripsi;
    if (brand != null) req.fields['brand'] = brand;
    if (harga != null) req.fields['harga'] = harga.toStringAsFixed(0);
    if (stok != null) req.fields['stok'] = stok.toString();
    if (kategoriId != null) req.fields['kategori_id'] = kategoriId.toString();
    if (ukuran != null && ukuran.trim().isNotEmpty) {
      req.fields['ukuran'] = ukuran.trim();
    }

    if (imageBytes != null && imageBytes.isNotEmpty) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageFileName ?? 'product.jpg',
        ),
      );
    }

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProduct(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/products/$id'),
      headers: _headers(),
    );
    _decodeResponse(res);
  }

  // ==================== CART ====================

  Future<CartResponse> getCart() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/cart'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final items = ((data['data'] as List?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(CartItemModel.fromJson)
        .toList();
    return CartResponse(
      items: items,
      totalItem: (data['total_item'] as num?)?.toInt() ?? items.length,
      totalBelanja:
          double.tryParse((data['total_belanja'] ?? 0).toString()) ?? 0.0,
    );
  }

  Future<void> addToCart({
    required int productId,
    int? variantId,
    String? ukuran,
    int jumlah = 1,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/cart'),
      headers: _headers(),
      body: jsonEncode({
        'product_id': productId,
        'variant_id': ?variantId,
        'ukuran': ?ukuran,
        'jumlah': jumlah,
      }),
    );
    _decodeResponse(res);
  }

  Future<void> updateCartQuantity({
    required int cartItemId,
    required int jumlah,
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/cart/$cartItemId'),
      headers: _headers(),
      body: jsonEncode({'jumlah': jumlah}),
    );
    _decodeResponse(res);
  }

  Future<void> removeFromCart(int cartItemId) async {
    final res = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/cart/$cartItemId'),
      headers: _headers(),
    );
    _decodeResponse(res);
  }

  Future<void> clearCart() async {
    final res = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/cart'),
      headers: _headers(),
    );
    _decodeResponse(res);
  }

  // ==================== ORDERS ====================

  Future<OrderModel> createOrder({
    required String alamatPengiriman,
    String metodePembayaran = 'transfer_bank',
    String? catatan,
    String? namaPenerima,
    String? noHp,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/orders'),
      headers: _headers(),
      body: jsonEncode({
        'alamat_pengiriman': alamatPengiriman,
        'metode_pembayaran': metodePembayaran,
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
        if (namaPenerima != null && namaPenerima.trim().isNotEmpty)
          'nama_penerima': namaPenerima.trim(),
        if (noHp != null && noHp.trim().isNotEmpty) 'no_hp': noHp.trim(),
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return OrderModel.fromJson(data['order'] as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getMyOrders() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/orders/my'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final list = (data['data'] as List?) ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(OrderModel.fromJson)
        .toList();
  }

  Future<OrderModel> getOrderById(int id) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/orders/$id'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return OrderModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getAllOrders({
    String? status,
    String? search,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final uri = Uri.parse('${ApiConfig.baseUrl}/orders')
        .replace(queryParameters: query.isEmpty ? null : query);
    final res = await http.get(uri, headers: _headers());
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final list = (data['data'] as List?) ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(OrderModel.fromJson)
        .toList();
  }

  Future<OrderModel> updateOrderStatus({
    required int orderId,
    required String status,
    String? noResi,
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/status'),
      headers: _headers(),
      body: jsonEncode({
        'status': status,
        if (noResi != null && noResi.trim().isNotEmpty)
          'no_resi': noResi.trim(),
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return OrderModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> cancelOrder(int orderId) async {
    final res = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/cancel'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return OrderModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  // ==================== DASHBOARD ====================

  Future<AdminDashboardData> getAdminDashboard() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/dashboard/admin'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return AdminDashboardData.fromJson(data['data'] as Map<String, dynamic>);
  }

  Future<BuyerDashboardData> getBuyerDashboard() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/dashboard/pembeli'),
      headers: _headers(),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return BuyerDashboardData.fromJson(data['data'] as Map<String, dynamic>);
  }
}

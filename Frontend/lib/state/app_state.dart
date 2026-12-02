import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../services/api_service.dart';

enum AppSection { storefront, account, admin }

class AppState extends ChangeNotifier {
  static const _tokenKey = 'pyro_auth_token';
  static const _userKey = 'pyro_auth_user';
  static const _localeKey = 'pyro_locale';

  final ApiService api = ApiService();

  AppLocale locale = AppLocale.id;

  bool isInitialized = false;
  UserModel? currentUser;
  String? token;

  // Storefront data
  List<CategoryModel> categories = [];
  List<ProductModel> products = [];
  PaginationInfo pagination =
      const PaginationInfo(total: 0, page: 1, limit: 12, totalPages: 1);

  bool loadingProducts = false;
  String? productsError;

  // Filters
  int? selectedCategoryId;
  String searchQuery = '';
  String sortBy = 'terbaru'; // terbaru | termurah | termahal
  double? minHarga;
  double? maxHarga;
  int currentPage = 1;

  // Cart
  List<CartItemModel> cartItems = [];
  double cartTotal = 0.0;
  bool loadingCart = false;

  // Navigation
  AppSection activeSection = AppSection.storefront;

  bool get isAuthenticated => token != null && currentUser != null;
  bool get isAdmin => currentUser?.isAdmin ?? false;
  int get cartBadgeCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.jumlah);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLocale = prefs.getString(_localeKey);
    if (savedLocale == 'en') {
      locale = AppLocale.en;
    }
    api.setLocale(locale);
    final savedToken = prefs.getString(_tokenKey);
    final savedUserJson = prefs.getString(_userKey);

    if (savedToken != null && savedToken.isNotEmpty) {
      token = savedToken;
      api.setToken(savedToken);
      if (savedUserJson != null) {
        try {
          currentUser = UserModel.fromJson(
            jsonDecode(savedUserJson) as Map<String, dynamic>,
          );
        } catch (_) {}
      }
      // Refresh profile silently to validate token
      try {
        currentUser = await api.getProfile();
        await prefs.setString(_userKey, jsonEncode(currentUser!.toJson()));
      } catch (_) {
        await _clearSession();
      }
    }

    await Future.wait([
      fetchCategories(),
      fetchProducts(),
      if (isAuthenticated && !isAdmin) fetchCart(),
    ]);

    if (isAdmin) {
      activeSection = AppSection.admin;
    }

    isInitialized = true;
    notifyListeners();
  }

  void setSection(AppSection section) {
    activeSection = section;
    notifyListeners();
  }

  Future<void> setLocale(AppLocale newLocale) async {
    if (locale == newLocale) return;
    locale = newLocale;
    api.setLocale(newLocale);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, newLocale.code);
  }

  Future<void> _saveSession(String newToken, UserModel user) async {
    token = newToken;
    currentUser = user;
    api.setToken(newToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, newToken);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearSession() async {
    token = null;
    currentUser = null;
    cartItems = [];
    cartTotal = 0;
    api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Future<String> login(String email, String password) async {
    final res = await api.login(email: email, password: password);
    await _saveSession(res.token, res.user);
    if (!isAdmin) {
      await fetchCart();
    } else {
      cartItems = [];
      cartTotal = 0;
      activeSection = AppSection.admin;
    }
    notifyListeners();
    return res.message;
  }

  Future<String> register({
    required String name,
    required String email,
    required String password,
    String role = 'PEMBELI',
    String? alamat,
    String? noHp,
  }) async {
    final res = await api.register(
      name: name,
      email: email,
      password: password,
      role: role,
      alamat: alamat,
      noHp: noHp,
    );
    await _saveSession(res.token, res.user);
    await fetchCart();
    notifyListeners();
    return res.message;
  }

  Future<void> logout() async {
    await api.logout();
    await _clearSession();
    activeSection = AppSection.storefront;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    String? alamat,
    String? noHp,
  }) async {
    final updated = await api.updateProfile(
      name: name,
      alamat: alamat,
      noHp: noHp,
    );
    currentUser = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(updated.toJson()));
    notifyListeners();
  }

  Future<void> fetchCategories() async {
    try {
      categories = await api.getCategories();
    } catch (_) {
      // Keep existing categories if offline
    }
    notifyListeners();
  }

  Future<void> fetchProducts({int? page}) async {
    if (page != null) currentPage = page;
    loadingProducts = true;
    productsError = null;
    notifyListeners();

    try {
      final res = await api.getProducts(
        kategoriId: selectedCategoryId,
        search: searchQuery,
        minHarga: minHarga,
        maxHarga: maxHarga,
        sort: sortBy,
        page: currentPage,
        limit: 12,
      );
      products = res.products;
      pagination = res.pagination;
    } catch (e) {
      productsError = e.toString();
    } finally {
      loadingProducts = false;
      notifyListeners();
    }
  }

  void applyFilters({
    int? categoryId,
    bool clearCategory = false,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    bool clearPrice = false,
  }) {
    if (clearCategory) {
      selectedCategoryId = null;
    } else if (categoryId != null) {
      selectedCategoryId = categoryId;
    }
    if (search != null) searchQuery = search;
    if (sort != null) sortBy = sort;
    if (clearPrice) {
      minHarga = null;
      maxHarga = null;
    } else {
      if (minPrice != null) minHarga = minPrice;
      if (maxPrice != null) maxHarga = maxPrice;
    }
    fetchProducts(page: 1);
  }

  void resetFilters() {
    selectedCategoryId = null;
    searchQuery = '';
    sortBy = 'terbaru';
    minHarga = null;
    maxHarga = null;
    fetchProducts(page: 1);
  }

  Future<void> fetchCart() async {
    if (!isAuthenticated || isAdmin) {
      cartItems = [];
      cartTotal = 0;
      notifyListeners();
      return;
    }
    loadingCart = true;
    notifyListeners();
    try {
      final res = await api.getCart();
      cartItems = res.items;
      cartTotal = res.totalBelanja;
    } catch (_) {
      // ignore
    } finally {
      loadingCart = false;
      notifyListeners();
    }
  }

  Future<void> addToCart(
    int productId, {
    int? variantId,
    String? ukuran,
    int jumlah = 1,
  }) async {
    if (isAdmin) {
      throw Exception('Admin tidak dapat menambahkan barang ke keranjang');
    }
    await api.addToCart(
      productId: productId,
      variantId: variantId,
      ukuran: ukuran,
      jumlah: jumlah,
    );
    await fetchCart();
  }

  Future<void> updateCartQty(int cartItemId, int jumlah) async {
    await api.updateCartQuantity(cartItemId: cartItemId, jumlah: jumlah);
    await fetchCart();
  }

  Future<void> removeCartItem(int cartItemId) async {
    await api.removeFromCart(cartItemId);
    await fetchCart();
  }

  Future<void> clearCart() async {
    await api.clearCart();
    await fetchCart();
  }
}

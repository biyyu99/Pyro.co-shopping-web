import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/product_card.dart';
import '../widgets/product_detail_dialog.dart';

class StorefrontScreen extends StatefulWidget {
  final AppState appState;

  const StorefrontScreen({super.key, required this.appState});

  @override
  State<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends State<StorefrontScreen> {
  final _searchCtrl = TextEditingController();
  final _catalogKey = GlobalKey();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.appState.searchQuery;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      widget.appState.applyFilters(search: val);
    });
  }

  void _scrollToCatalog() {
    final ctx = _catalogKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _handleAddToCart(
    ProductModel product, {
    int? variantId,
    String? ukuran,
    int qty = 1,
  }) async {
    if (widget.appState.isAdmin) {
      showSnack(
        context,
        widget.appState.locale.tr(
          'Akun Admin tidak dapat membeli produk',
          'Admin accounts cannot purchase products',
        ),
        isError: true,
      );
      return;
    }
    if (!widget.appState.isAuthenticated) {
      final ok = await showAuthDialog(context, widget.appState);
      if (!ok || !mounted) return;
    }
    try {
      await widget.appState.addToCart(
        product.id,
        variantId: variantId,
        ukuran: ukuran,
        jumlah: qty,
      );
      if (mounted) {
        final sizeSuffix = ukuran != null ? ' ($ukuran)' : '';
        showSnack(
          context,
          '${product.namaProduk}$sizeSuffix ${widget.appState.locale.tr('ditambahkan ke keranjang', 'added to cart')}',
        );
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, e.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPad = width < 760 ? 16.0 : 32.0;

    return SingleChildScrollView(
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPad,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroBanner(
                      isCompact: width < 760,
                      locale: widget.appState.locale,
                      onExplore: _scrollToCatalog,
                    ),
                    const SizedBox(height: 32),
                    Container(key: _catalogKey),
                    _buildCatalogHeader(width),
                    const SizedBox(height: 14),
                    _buildCategoryBar(),
                    const SizedBox(height: 22),
                    _buildProductGrid(width),
                    const SizedBox(height: 24),
                    _buildPagination(),
                  ],
                ),
              ),
            ),
          ),
          _Footer(),
        ],
      ),
    );
  }

  Widget _buildCatalogHeader(double width) {
    final isCompact = width < 760;
    final l = widget.appState.locale;

    final controls = Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: isCompact ? double.infinity : 250,
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: l.tr('Cari produk...', 'Search products...'),
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 17),
                      onPressed: () {
                        _searchCtrl.clear();
                        widget.appState.applyFilters(search: '');
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          width: 165,
          child: DropdownButtonFormField<String>(
            initialValue: widget.appState.sortBy,
            isDense: true,
            decoration: const InputDecoration(
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            ),
            items: [
              DropdownMenuItem(
                value: 'terbaru',
                child: Text(l.tr('Terbaru', 'Newest')),
              ),
              DropdownMenuItem(
                value: 'termurah',
                child: Text(l.tr('Termurah', 'Lowest Price')),
              ),
              DropdownMenuItem(
                value: 'termahal',
                child: Text(l.tr('Termahal', 'Highest Price')),
              ),
            ],
            onChanged: (v) {
              if (v != null) widget.appState.applyFilters(sort: v);
            },
          ),
        ),
      ],
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.tr('Koleksi', 'Collection'),
            style: AppTheme.displayFont(fontSize: 26),
          ),
          const SizedBox(height: 12),
          controls,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                l.tr('Koleksi', 'Collection'),
                style: AppTheme.displayFont(fontSize: 28),
              ),
              const SizedBox(width: 12),
              Text(
                '${widget.appState.pagination.total} ${l.tr('item', 'items')}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
        controls,
      ],
    );
  }

  Widget _buildCategoryBar() {
    final cats = widget.appState.categories;
    final selectedId = widget.appState.selectedCategoryId;
    final l = widget.appState.locale;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _CategoryChip(
            label: l.tr('Semua', 'All'),
            selected: selectedId == null,
            onTap: () => widget.appState.applyFilters(clearCategory: true),
          ),
          const SizedBox(width: 8),
          ...cats.map(
            (cat) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _CategoryChip(
                label: cat.namaKategori,
                selected: selectedId == cat.id,
                onTap: () => widget.appState.applyFilters(categoryId: cat.id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid(double width) {
    if (widget.appState.loadingProducts) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 72),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (widget.appState.productsError != null) {
      final l = widget.appState.locale;
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 36,
              color: AppColors.primary,
            ),
            const SizedBox(height: 10),
            Text(
              l.tr(
                'Tidak dapat terhubung ke Backend',
                'Unable to connect to Backend',
              ),
              style: AppTheme.displayFont(fontSize: 20),
            ),
            const SizedBox(height: 6),
            Text(
              widget.appState.productsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => widget.appState.fetchProducts(),
              icon: const Icon(Icons.refresh, size: 17),
              label: Text(l.tr('Coba Lagi', 'Try Again')),
            ),
          ],
        ),
      );
    }

    final products = widget.appState.products;
    if (products.isEmpty) {
      final l = widget.appState.locale;
      return Container(
        padding: const EdgeInsets.all(42),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.search_off_outlined,
              size: 36,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              l.tr('Produk Tidak Ditemukan', 'No Products Found'),
              style: AppTheme.displayFont(fontSize: 20),
            ),
            const SizedBox(height: 6),
            Text(
              l.tr(
                'Coba ubah kata kunci atau pilih kategori lain.',
                'Try changing your search keyword or category.',
              ),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                _searchCtrl.clear();
                widget.appState.resetFilters();
              },
              child: Text(l.tr('Reset Filter', 'Reset Filters')),
            ),
          ],
        ),
      );
    }

    final crossAxisCount = width >= 1060
        ? 4
        : width >= 740
            ? 3
            : width >= 340
                ? 2
                : 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: width < 500 ? 12 : 18,
        mainAxisSpacing: width < 500 ? 14 : 20,
        childAspectRatio: crossAxisCount == 1
            ? 0.95
            : width < 500
                ? 0.64
                : 0.72,
      ),
      itemBuilder: (ctx, idx) {
        final product = products[idx];
        return ProductCard(
          product: product,
          onTap: () => _openProductDetail(product),
          onQuickAdd: widget.appState.isAdmin
              ? null
              : () {
                  if (product.variants.length > 1) {
                    _openProductDetail(product);
                  } else {
                    final firstVar = product.variants.isNotEmpty
                        ? product.variants.first
                        : null;
                    _handleAddToCart(
                      product,
                      variantId: firstVar?.variantId,
                      ukuran: firstVar?.ukuran,
                    );
                  }
                },
        );
      },
    );
  }

  void _openProductDetail(ProductModel product) {
    showDialog(
      context: context,
      builder: (ctx) => ProductDetailDialog(
        product: product,
        locale: widget.appState.locale,
        isAdmin: widget.appState.isAdmin,
        onAddToCart: (variant, qty) async {
          Navigator.of(ctx).pop();
          await _handleAddToCart(
            product,
            variantId: variant?.variantId,
            ukuran: variant?.ukuran,
            qty: qty,
          );
        },
      ),
    );
  }

  Widget _buildPagination() {
    final p = widget.appState.pagination;
    if (p.totalPages <= 1) return const SizedBox.shrink();
    final l = widget.appState.locale;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton(
          onPressed: p.page > 1
              ? () => widget.appState.fetchProducts(page: p.page - 1)
              : null,
          child: Text(l.tr('Sebelumnya', 'Previous')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            '${p.page} / ${p.totalPages}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        OutlinedButton(
          onPressed: p.page < p.totalPages
              ? () => widget.appState.fetchProducts(page: p.page + 1)
              : null,
          child: Text(l.tr('Berikutnya', 'Next')),
        ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final bool isCompact;
  final AppLocale locale;
  final VoidCallback onExplore;

  const _HeroBanner({
    required this.isCompact,
    required this.locale,
    required this.onExplore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 24 : 44,
        vertical: isCompact ? 28 : 38,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PYRO.CO COLLECTION',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Minimalist Essentials,\nCrafted in Crimson.',
                  style: AppTheme.displayFont(
                    fontSize: isCompact ? 28 : 38,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  locale.tr(
                    'Kurasi fashion modern dengan siluet bersih dan material pilihan.',
                    'Curated modern fashion with clean silhouettes and select materials.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                if (isCompact) ...[
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: onExplore,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 13,
                      ),
                    ),
                    child: Text(
                      locale.tr('Lihat Koleksi', 'Explore Collection'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!isCompact) ...[
            const SizedBox(width: 24),
            ElevatedButton(
              onPressed: onExplore,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 15,
                ),
              ),
              child: Text(locale.tr('Lihat Koleksi', 'Explore Collection')),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PyroLogo(fontSize: 15),
              Text(
                '© 2026 Pyro.co',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

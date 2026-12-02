import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';

class ProductDetailDialog extends StatefulWidget {
  final ProductModel product;
  final AppLocale locale;
  final bool isAdmin;
  final Future<void> Function(ProductVariantModel? variant, int qty) onAddToCart;

  const ProductDetailDialog({
    super.key,
    required this.product,
    required this.locale,
    this.isAdmin = false,
    required this.onAddToCart,
  });

  @override
  State<ProductDetailDialog> createState() => _ProductDetailDialogState();
}

class _ProductDetailDialogState extends State<ProductDetailDialog> {
  int _qty = 1;
  ProductVariantModel? _selectedVariant;

  @override
  void initState() {
    super.initState();
    if (widget.product.variants.isNotEmpty) {
      _selectedVariant = widget.product.variants.firstWhere(
        (v) => v.stok > 0,
        orElse: () => widget.product.variants.first,
      );
    }
  }

  int get _availableStok => _selectedVariant?.stok ?? widget.product.stok;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final wide = MediaQuery.of(context).size.width > 680;
    final outOfStock = _availableStok <= 0;

    final imageBox = ProductImage(
      url: p.imageUrl,
      height: wide ? 340 : 220,
      width: double.infinity,
      borderRadius: BorderRadius.circular(10),
    );

    final infoBox = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [
            (p.namaKategori ?? 'Pyro.co').toUpperCase(),
            if (p.brand != null && p.brand!.isNotEmpty) p.brand!.toUpperCase(),
          ].join(' • '),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(p.namaProduk, style: AppTheme.displayFont(fontSize: 24)),
        const SizedBox(height: 8),
        Text(
          Formatters.rupiah(p.harga),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          p.deskripsi?.isNotEmpty == true
              ? p.deskripsi!
              : 'Produk kurasi Pyro.co dengan material dan kualitas pilihan.',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.55,
          ),
        ),
        if (p.variants.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            widget.locale.tr(
              'Pilih Ukuran:',
              'Select Size:',
            ),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: p.variants.map((v) {
              final selected = _selectedVariant?.variantId == v.variantId;
              return ChoiceChip(
                label: Text('${v.ukuran} (${v.stok})'),
                selected: selected,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
                onSelected: v.stok > 0
                    ? (_) {
                        setState(() {
                          _selectedVariant = v;
                          if (_qty > v.stok) _qty = v.stok;
                        });
                      }
                    : null,
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 16),
        if (widget.isAdmin)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.roseTint,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.roseBorder),
            ),
            child: Text(
              widget.locale.tr(
                'Mode Pratinjau Admin — akun Admin tidak dapat membeli produk.',
                'Admin Preview Mode — Admin accounts cannot purchase items.',
              ),
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else ...[
          Row(
            children: [
              Text(
                widget.locale.tr('Jumlah:', 'Qty:'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove_circle_outline, size: 20),
              ),
              Text(
                '$_qty',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed:
                    _qty < _availableStok ? () => setState(() => _qty++) : null,
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
              const Spacer(),
              Text(
                '${widget.locale.tr('Stok', 'Stock')}: $_availableStok',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: outOfStock
                  ? null
                  : () => widget.onAddToCart(_selectedVariant, _qty),
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: Text(
                outOfStock
                    ? widget.locale.tr('Stok Habis', 'Out of Stock')
                    : widget.locale.tr('Tambah ke Keranjang', 'Add to Cart'),
              ),
            ),
          ),
        ],
      ],
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 740 : 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: imageBox),
                    const SizedBox(width: 24),
                    Expanded(child: infoBox),
                  ],
                )
              else ...[
                imageBox,
                const SizedBox(height: 18),
                infoBox,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

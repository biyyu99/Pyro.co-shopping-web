import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/app_strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class AdminProductsTab extends StatefulWidget {
  final AppState appState;
  final VoidCallback onRefresh;

  const AdminProductsTab({
    super.key,
    required this.appState,
    required this.onRefresh,
  });

  @override
  State<AdminProductsTab> createState() => _AdminProductsTabState();
}

class _AdminProductsTabState extends State<AdminProductsTab> {
  String _query = '';

  Future<void> _adjustStock(ProductModel product, int newStock) async {
    if (newStock < 0) return;
    try {
      await widget.appState.api.updateProduct(
        id: product.id,
        stok: newStock,
      );
      if (!mounted) return;
      showSnack(
        context,
        widget.appState.locale.tr(
          'Stok "${product.namaProduk}" diubah menjadi $newStock',
          'Stock for "${product.namaProduk}" updated to $newStock',
        ),
      );
      widget.onRefresh();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  void _openStockDialog(ProductModel product) {
    final l = widget.appState.locale;
    final ctrl = TextEditingController(text: product.stok.toString());
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.tr('Atur Stok Barang', 'Update Stock'),
                  style: AppTheme.displayFont(fontSize: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  product.namaProduk,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l.tr('Jumlah Stok Baru', 'New Stock Quantity'),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(l.tr('Batal', 'Cancel')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final val = int.tryParse(ctrl.text.trim());
                          if (val == null || val < 0) return;
                          Navigator.of(ctx).pop();
                          _adjustStock(product, val);
                        },
                        child: Text(l.tr('Simpan', 'Save')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.appState.locale;
    final allProducts = widget.appState.products;
    final products = _query.trim().isEmpty
        ? allProducts
        : allProducts
            .where((p) =>
                p.namaProduk.toLowerCase().contains(_query.toLowerCase()) ||
                (p.namaKategori ?? '')
                    .toLowerCase()
                    .contains(_query.toLowerCase()))
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${l.tr('Barang & Stok', 'Products & Stock')} (${products.length})',
              style: AppTheme.displayFont(fontSize: 20),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l.tr('Cari barang...', 'Search product...'),
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openProductForm(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l.tr('Tambah Barang', 'Add Product')),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: products.isEmpty
                ? Center(
                    child: Text(
                      l.tr('Belum ada barang.', 'No products yet.'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const Divider(height: 20),
                    itemBuilder: (_, i) {
                      final p = products[i];
                      final lowStock = p.stok <= 5;
                      final isCompact = MediaQuery.of(context).size.width < 680;

                      final infoRow = Row(
                        children: [
                          ProductImage(url: p.imageUrl, width: 56, height: 56),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.namaProduk,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    p.namaKategori ??
                                        l.tr('Tanpa Kategori', 'Uncategorized'),
                                    if (p.brand != null && p.brand!.isNotEmpty)
                                      p.brand!,
                                    Formatters.rupiah(p.harga),
                                  ].join(' • '),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );

                      final actionsRow = Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: lowStock
                                  ? AppColors.errorBg
                                  : AppColors.roseTint,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: lowStock
                                    ? AppColors.error.withValues(alpha: 0.25)
                                    : AppColors.roseBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  icon: const Icon(Icons.remove, size: 15),
                                  onPressed: p.stok > 0
                                      ? () => _adjustStock(p, p.stok - 1)
                                      : null,
                                ),
                                InkWell(
                                  onTap: () => _openStockDialog(p),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      '${l.tr('Stok', 'Stock')}: ${p.stok}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: lowStock
                                            ? AppColors.error
                                            : AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  icon: const Icon(Icons.add, size: 15),
                                  onPressed: () => _adjustStock(p, p.stok + 1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: l.tr('Edit Barang', 'Edit Product'),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _openProductForm(context, existing: p),
                          ),
                          IconButton(
                            tooltip: l.tr('Hapus Barang', 'Delete Product'),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: AppColors.error,
                            ),
                            onPressed: () async {
                              try {
                                await widget.appState.api.deleteProduct(p.id);
                                if (!context.mounted) return;
                                showSnack(
                                  context,
                                  l.tr('Barang dihapus', 'Product deleted'),
                                );
                                widget.onRefresh();
                              } catch (e) {
                                if (context.mounted) {
                                  showSnack(
                                    context,
                                    e.toString(),
                                    isError: true,
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            infoRow,
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: actionsRow,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: infoRow),
                          const SizedBox(width: 12),
                          actionsRow,
                        ],
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  void _openProductForm(BuildContext context, {ProductModel? existing}) {
    final l = widget.appState.locale;
    final namaCtrl = TextEditingController(text: existing?.namaProduk ?? '');
    final descCtrl = TextEditingController(text: existing?.deskripsi ?? '');
    final hargaCtrl = TextEditingController(
      text: existing != null ? existing.harga.toStringAsFixed(0) : '',
    );
    final stokCtrl = TextEditingController(
      text: existing != null ? existing.stok.toString() : '10',
    );
    final customSizeCtrl = TextEditingController();
    const baseSizeOptions = ['S', 'M', 'L', 'XL', 'XXL', 'All'];
    final existingSizes = existing?.variants
            .map((v) => v.ukuran.trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        <String>[];
    final sizeOptions = <String>{...baseSizeOptions, ...existingSizes}.toList();
    final selectedSizes = existingSizes.isNotEmpty
        ? existingSizes.toSet()
        : <String>{'M'};
    int? selectedCatId = existing?.kategoriId ??
        (widget.appState.categories.isNotEmpty
            ? widget.appState.categories.first.id
            : null);
    Uint8List? pickedBytes;
    String? pickedName;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null
                        ? l.tr('Tambah Barang', 'Add Product')
                        : l.tr('Edit Barang', 'Edit Product'),
                    style: AppTheme.displayFont(fontSize: 22),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: namaCtrl,
                    decoration: InputDecoration(
                      labelText: l.tr('Nama Barang', 'Product Name'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedCatId,
                    decoration: InputDecoration(
                      labelText: l.tr('Kategori', 'Category'),
                    ),
                    items: widget.appState.categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.namaKategori),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => selectedCatId = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hargaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l.tr('Harga (Rp)', 'Price (Rp)'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: stokCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l.tr('Stok', 'Stock'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.tr('Pilih Ukuran', 'Select Sizes'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: sizeOptions.map((size) {
                      final isSelected = selectedSizes.contains(size);
                      return FilterChip(
                        label: Text(size),
                        selected: isSelected,
                        onSelected: (checked) {
                          setModalState(() {
                            if (checked) {
                              selectedSizes.add(size);
                            } else if (selectedSizes.length > 1) {
                              selectedSizes.remove(size);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customSizeCtrl,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: l.tr(
                              'Tambah ukuran lain (mis. 42, 60 cm)',
                              'Add other size (e.g. 42, 60 cm)',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          final custom = customSizeCtrl.text.trim();
                          if (custom.isEmpty) return;
                          setModalState(() {
                            if (!sizeOptions.contains(custom)) {
                              sizeOptions.add(custom);
                            }
                            selectedSizes.add(custom);
                            customSizeCtrl.clear();
                          });
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: Text(l.tr('Tambah', 'Add')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: l.tr('Deskripsi', 'Description'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picker = ImagePicker();
                      final file = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1200,
                      );
                      if (file != null) {
                        final bytes = await file.readAsBytes();
                        setModalState(() {
                          pickedBytes = bytes;
                          pickedName = file.name;
                        });
                      }
                    },
                    icon: const Icon(Icons.upload_file, size: 18),
                    label: Text(
                      pickedName != null
                          ? '${l.tr('Gambar', 'Image')}: $pickedName'
                          : l.tr(
                              'Pilih Foto Barang (Opsional)',
                              'Choose Product Image (Optional)',
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final cleanHarga = hargaCtrl.text
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            final cleanStok = stokCtrl.text
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            final harga = double.tryParse(cleanHarga);
                            final stok = int.tryParse(cleanStok);
                            if (namaCtrl.text.trim().length < 2 ||
                                harga == null ||
                                stok == null) {
                              showSnack(
                                context,
                                l.tr(
                                  'Lengkapi nama, harga, dan stok dengan benar',
                                  'Please enter valid name, price, and stock',
                                ),
                                isError: true,
                              );
                              return;
                            }
                            setModalState(() => saving = true);
                            final ukuranValue = selectedSizes.isEmpty
                                ? 'All'
                                : selectedSizes.join(',');
                            try {
                              if (existing == null) {
                                await widget.appState.api.createProduct(
                                  namaProduk: namaCtrl.text.trim(),
                                  deskripsi: descCtrl.text.trim(),
                                  harga: harga,
                                  stok: stok,
                                  kategoriId: selectedCatId,
                                  ukuran: ukuranValue,
                                  imageBytes: pickedBytes,
                                  imageFileName: pickedName,
                                );
                              } else {
                                await widget.appState.api.updateProduct(
                                  id: existing.id,
                                  namaProduk: namaCtrl.text.trim(),
                                  deskripsi: descCtrl.text.trim(),
                                  harga: harga,
                                  stok: stok,
                                  kategoriId: selectedCatId,
                                  ukuran: ukuranValue,
                                  imageBytes: pickedBytes,
                                  imageFileName: pickedName,
                                );
                              }
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              if (!context.mounted) return;
                              showSnack(
                                context,
                                existing == null
                                    ? l.tr('Barang ditambahkan', 'Product added')
                                    : l.tr('Barang diperbarui', 'Product updated'),
                              );
                              widget.onRefresh();
                            } catch (e) {
                              setModalState(() => saving = false);
                              if (context.mounted) {
                                showSnack(context, e.toString(), isError: true);
                              }
                            }
                          },
                    child: Text(
                      saving
                          ? l.tr('Menyimpan...', 'Saving...')
                          : l.tr('Simpan Barang', 'Save Product'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

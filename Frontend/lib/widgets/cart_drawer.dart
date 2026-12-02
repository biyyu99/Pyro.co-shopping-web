import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';

Future<void> showCartDrawer(BuildContext context, AppState appState) async {
  if (appState.isAdmin) {
    showSnack(
      context,
      appState.locale.tr(
        'Akun Admin tidak dapat menggunakan keranjang belanja',
        'Admin accounts cannot use the shopping cart',
      ),
      isError: true,
    );
    return;
  }
  if (!appState.isAuthenticated) {
    final loggedIn = await showAuthDialog(context, appState);
    if (!loggedIn || !context.mounted) return;
  }

  await appState.fetchCart();
  if (!context.mounted) return;

  await showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Keranjang',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: AppColors.surface,
          child: SizedBox(
            width: MediaQuery.of(ctx).size.width > 460
                ? 440
                : MediaQuery.of(ctx).size.width,
            height: double.infinity,
            child: _CartDrawerContent(appState: appState),
          ),
        ),
      );
    },
    transitionBuilder: (_, anim, _, child) {
      final offset = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class _CartDrawerContent extends StatelessWidget {
  final AppState appState;

  const _CartDrawerContent({required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final items = appState.cartItems;
        final l = appState.locale;
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                child: Row(
                  children: [
                    Text(
                      l.tr('Keranjang', 'Cart'),
                      style: AppTheme.displayFont(fontSize: 24),
                    ),
                    const SizedBox(width: 8),
                    if (appState.cartBadgeCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.roseTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${appState.cartBadgeCount} ${l.tr('item', 'items')}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (items.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          await appState.clearCart();
                          if (context.mounted) {
                            showSnack(
                              context,
                              l.tr('Keranjang dikosongkan', 'Cart cleared'),
                            );
                          }
                        },
                        child: Text(l.tr('Kosongkan', 'Clear')),
                      ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: appState.loadingCart
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: const BoxDecoration(
                                      color: AppColors.roseTint,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 36,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    l.tr(
                                      'Keranjang Anda Kosong',
                                      'Your Cart is Empty',
                                    ),
                                    style: AppTheme.displayFont(fontSize: 20),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l.tr(
                                      'Jelajahi koleksi Pyro.co dan temukan produk favorit Anda.',
                                      'Explore Pyro.co collection and find your favorites.',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 24),
                            itemBuilder: (_, i) => _CartItemTile(
                              item: items[i],
                              appState: appState,
                            ),
                          ),
              ),
              if (items.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.tr('Total Belanja', 'Subtotal'),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            Formatters.rupiah(appState.cartTotal),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await showCheckoutDialog(context, appState);
                        },
                        child: Text(
                          l.tr('Lanjut ke Checkout', 'Proceed to Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItemModel item;
  final AppState appState;

  const _CartItemTile({required this.item, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductImage(url: item.imageUrl, width: 72, height: 72),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.namaProduk,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (item.ukuran != null || item.warna != null) ...[
                const SizedBox(height: 2),
                Text(
                  [
                    if (item.ukuran != null) 'Ukuran: ${item.ukuran}',
                    if (item.warna != null && item.warna != 'Standar')
                      item.warna!,
                  ].join(' • '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                Formatters.rupiah(item.harga),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _QtyButton(
                    icon: Icons.remove,
                    onTap: item.jumlah > 1
                        ? () => appState.updateCartQty(item.id, item.jumlah - 1)
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${item.jumlah}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  _QtyButton(
                    icon: Icons.add,
                    onTap: item.jumlah < item.stok
                        ? () => appState.updateCartQty(item.id, item.jumlah + 1)
                        : null,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 19,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () => appState.removeCartItem(item.id),
                    tooltip: 'Hapus',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(6),
          color: onTap == null ? AppColors.surfaceAlt : AppColors.surface,
        ),
        child: Icon(
          icon,
          size: 15,
          color: onTap == null ? AppColors.textMuted : AppColors.textPrimary,
        ),
      ),
    );
  }
}

Future<void> showCheckoutDialog(
  BuildContext context,
  AppState appState,
) async {
  if (appState.isAdmin) {
    showSnack(
      context,
      appState.locale.tr(
        'Akun Admin tidak dapat melakukan checkout',
        'Admin accounts cannot place orders',
      ),
      isError: true,
    );
    return;
  }
  if (!appState.isAuthenticated) {
    final ok = await showAuthDialog(context, appState);
    if (!ok || !context.mounted) return;
  }

  await showDialog(
    context: context,
    builder: (ctx) => _CheckoutDialog(appState: appState),
  );
}

class _CheckoutDialog extends StatefulWidget {
  final AppState appState;

  const _CheckoutDialog({required this.appState});

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _alamatCtrl;
  final _catatanCtrl = TextEditingController();
  String _metode = 'Transfer Bank';
  bool _submitting = false;
  String? _error;

  static const _methods = [
    'Transfer Bank',
    'E-Wallet (QRIS / GoPay / OVO)',
    'COD (Bayar di Tempat)',
    'Kartu Kredit',
  ];

  @override
  void initState() {
    super.initState();
    _alamatCtrl = TextEditingController(
      text: widget.appState.currentUser?.alamat ?? '',
    );
  }

  @override
  void dispose() {
    _alamatCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  double get _total => widget.appState.cartTotal;

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final order = await widget.appState.api.createOrder(
        alamatPengiriman: _alamatCtrl.text.trim(),
        metodePembayaran: _metode,
        catatan: _catatanCtrl.text.trim(),
      );

      await Future.wait([
        widget.appState.fetchCart(),
        widget.appState.fetchProducts(),
      ]);

      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(
        context,
        'Pesanan #${order.orderNumber} berhasil dibuat!',
      );
      widget.appState.setSection(AppSection.account);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.appState.locale;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l.tr('Checkout Pesanan', 'Order Checkout'),
                      style: AppTheme.displayFont(fontSize: 24),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.roseTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.roseBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.appState.cartBadgeCount} ${l.tr('Item di Keranjang', 'Items in Cart')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        Formatters.rupiah(_total),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TextFormField(
                  controller: _alamatCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l.tr(
                      'Alamat Pengiriman Lengkap',
                      'Full Shipping Address',
                    ),
                    hintText: l.tr(
                      'Contoh: Jl. Sudirman No. 10, Jakarta Selatan',
                      'e.g. Jl. Sudirman No. 10, South Jakarta',
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().length < 5)
                      ? l.tr(
                          'Alamat pengiriman minimal 5 karakter',
                          'Shipping address must be at least 5 characters',
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _metode,
                  decoration: InputDecoration(
                    labelText: l.tr('Metode Pembayaran', 'Payment Method'),
                  ),
                  items: _methods
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _metode = v);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _catatanCtrl,
                  decoration: InputDecoration(
                    labelText: l.tr(
                      'Catatan untuk Penjual (Opsional)',
                      'Note for Seller (Optional)',
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: _submitting ? null : _placeOrder,
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          '${l.tr('Buat Pesanan', 'Place Order')} • ${Formatters.rupiah(_total)}',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

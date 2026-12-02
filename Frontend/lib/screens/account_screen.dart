import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class AccountScreen extends StatefulWidget {
  final AppState appState;

  const AccountScreen({super.key, required this.appState});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _loading = true;
  String? _error;
  BuyerDashboardData? _dashboard;
  List<OrderModel> _orders = [];

  final _nameCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  bool _savingProfile = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.appState.api.getBuyerDashboard(),
        widget.appState.api.getMyOrders(),
      ]);
      if (!mounted) return;
      final dash = results[0] as BuyerDashboardData;
      final orders = results[1] as List<OrderModel>;

      final user = dash.profil ?? widget.appState.currentUser;
      _nameCtrl.text = user?.name ?? '';
      _hpCtrl.text = user?.noHp ?? '';
      _alamatCtrl.text = user?.alamat ?? '';

      setState(() {
        _dashboard = dash;
        _orders = orders;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _savingProfile = true);
    try {
      await widget.appState.updateProfile(
        name: _nameCtrl.text.trim(),
        noHp: _hpCtrl.text.trim(),
        alamat: _alamatCtrl.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, 'Profil berhasil diperbarui');
      _loadData();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _cancelOrder(OrderModel order) async {
    try {
      await widget.appState.api.cancelOrder(order.id);
      if (!mounted) return;
      showSnack(context, 'Pesanan #${order.orderNumber} dibatalkan');
      await Future.wait([
        _loadData(),
        widget.appState.fetchProducts(),
      ]);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 920;
    final l = widget.appState.locale;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: width < 760 ? 16 : 32,
        vertical: 28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              : _error != null
                  ? Center(
                      child: Column(
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadData,
                            child: Text(l.tr('Muat Ulang', 'Reload')),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.tr(
                                      'Akun & Pesanan Saya',
                                      'My Account & Orders',
                                    ),
                                    style: AppTheme.displayFont(
                                      fontSize: width < 500 ? 24 : 30,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l.tr(
                                      'Kelola profil pengiriman dan pantau status transaksi Anda.',
                                      'Manage your shipping profile and track your orders.',
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _loadData,
                              icon: const Icon(Icons.refresh, size: 17),
                              label: Text(l.tr('Segarkan', 'Refresh')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (_dashboard != null) _buildStatsRow(width),
                        const SizedBox(height: 28),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 2, child: _buildProfileCard()),
                              const SizedBox(width: 24),
                              Expanded(flex: 3, child: _buildOrdersList()),
                            ],
                          )
                        else ...[
                          _buildProfileCard(),
                          const SizedBox(height: 24),
                          _buildOrdersList(),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(double width) {
    final d = _dashboard!;
    final l = widget.appState.locale;
    final cols = width >= 920 ? 4 : 2;
    final items = [
      (
        l.tr('Total Belanja Selesai', 'Completed Spending'),
        Formatters.rupiah(d.totalPengeluaran),
        Icons.payments_outlined
      ),
      (
        l.tr('Pesanan Aktif', 'Active Orders'),
        '${d.pesananAktif}',
        Icons.local_shipping_outlined
      ),
      (
        l.tr('Pesanan Selesai', 'Completed Orders'),
        '${d.pesananSelesai}',
        Icons.check_circle_outline
      ),
      (
        l.tr('Item di Keranjang', 'Items in Cart'),
        '${d.totalItemKeranjang}',
        Icons.shopping_bag_outlined
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 108,
      ),
      itemBuilder: (_, i) {
        final (label, value, icon) = items[i];
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(icon, size: 18, color: AppColors.primary),
                ],
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileCard() {
    final l = widget.appState.locale;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.tr('Profil Pembeli', 'Buyer Profile'),
            style: AppTheme.displayFont(fontSize: 22),
          ),
          const SizedBox(height: 4),
          Text(
            widget.appState.currentUser?.email ?? '',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: l.tr('Nama Lengkap', 'Full Name'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hpCtrl,
            decoration: InputDecoration(
              labelText: l.tr('No. HP', 'Phone Number'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _alamatCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: l.tr('Alamat Default', 'Default Address'),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _savingProfile ? null : _saveProfile,
            child: _savingProfile
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(l.tr('Simpan Perubahan', 'Save Changes')),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList() {
    final l = widget.appState.locale;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.tr('Riwayat Pesanan', 'Order History'),
            style: AppTheme.displayFont(fontSize: 22),
          ),
          const SizedBox(height: 16),
          if (_orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  l.tr('Belum ada riwayat pesanan.', 'No orders yet.'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _orders.length,
              separatorBuilder: (_, _) => const Divider(height: 24),
              itemBuilder: (_, i) {
                final o = _orders[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '#${o.orderNumber}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  Formatters.dateShort(o.createdAt),
                                  o.metodePembayaran,
                                  if (o.noResi != null && o.noResi!.isNotEmpty)
                                    'Resi: ${o.noResi}',
                                ].join(' • '),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(status: o.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...o.items.map(
                      (it) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            ProductImage(url: it.imageUrl, width: 40, height: 40),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                [
                                  '${it.namaProduk} (${it.jumlah}x)',
                                  if (it.ukuran != null) it.ukuran!,
                                ].join(' • '),
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                            Text(
                              Formatters.rupiah(it.subtotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Total: ${Formatters.rupiah(o.totalHarga)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (o.status == 'Menunggu Pembayaran')
                          TextButton(
                            onPressed: () => _cancelOrder(o),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                            ),
                            child: Text(
                              widget.appState.locale.tr(
                                'Batalkan Pesanan',
                                'Cancel Order',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

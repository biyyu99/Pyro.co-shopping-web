import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class AdminOverviewTab extends StatelessWidget {
  final AdminDashboardData? dashboard;
  final AppLocale locale;

  const AdminOverviewTab({
    super.key,
    required this.dashboard,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final d = dashboard;
    if (d == null) return const SizedBox.shrink();

    final l = locale;
    final width = MediaQuery.of(context).size.width;
    final cols = width >= 920 ? 4 : 2;
    final kpis = [
      (
        l.tr('Total Pendapatan', 'Total Revenue'),
        Formatters.rupiah(d.totalPendapatan),
        Icons.payments
      ),
      (
        l.tr('Total Pesanan', 'Total Orders'),
        '${d.totalPesanan}',
        Icons.receipt_long
      ),
      (
        l.tr('Total Produk', 'Total Products'),
        '${d.totalProduk}',
        Icons.inventory_2_outlined
      ),
      (
        l.tr('Pembeli Terdaftar', 'Registered Buyers'),
        '${d.totalPembeli}',
        Icons.people_outline
      ),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kpis.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              mainAxisExtent: 110,
            ),
            itemBuilder: (_, i) {
              final (label, val, icon) = kpis[i];
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: i == 0 ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: i == 0 ? AppColors.primary : AppColors.border,
                  ),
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
                          style: TextStyle(
                            color: i == 0
                                ? Colors.white.withValues(alpha: 0.85)
                                : AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        Icon(
                          icon,
                          size: 18,
                          color: i == 0 ? Colors.white : AppColors.primary,
                        ),
                      ],
                    ),
                    Text(
                      val,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: i == 0 ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 860;
              final cardWidth = twoCol
                  ? (constraints.maxWidth - 20) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _SectionCard(
                      title: l.tr('Pesanan Terbaru', 'Recent Orders'),
                      child: d.pesananTerbaru.isEmpty
                          ? Text(
                              l.tr('Belum ada pesanan.', 'No orders yet.'),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            )
                          : Column(
                              children: d.pesananTerbaru.map((o) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '#${o['order_number']} — ${o['nama_pembeli']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    Formatters.rupiah(
                                      double.tryParse(
                                              o['total_harga'].toString()) ??
                                          0,
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: StatusBadge(
                                    status: (o['status'] ?? '').toString(),
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SectionCard(
                      title: l.tr(
                        'Peringatan Stok Menipis (<= 5)',
                        'Low Stock Alert (<= 5)',
                      ),
                      child: d.stokMenipis.isEmpty
                          ? Text(
                              l.tr(
                                'Semua stok produk dalam kondisi aman.',
                                'All product stocks are in good condition.',
                              ),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            )
                          : Column(
                              children: d.stokMenipis.map((p) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: ProductImage(
                                    url: p['image_url']?.toString(),
                                    width: 42,
                                    height: 42,
                                  ),
                                  title: Text(
                                    (p['nama_produk'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.errorBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${l.tr('Sisa', 'Left')} ${p['stok']}',
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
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

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.displayFont(fontSize: 20)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

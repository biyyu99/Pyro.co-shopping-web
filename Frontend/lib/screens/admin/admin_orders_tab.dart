import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class AdminOrdersTab extends StatefulWidget {
  final AppState appState;
  final List<OrderModel> orders;
  final String statusFilter;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onRefresh;

  const AdminOrdersTab({
    super.key,
    required this.appState,
    required this.orders,
    required this.statusFilter,
    required this.onFilterChanged,
    required this.onRefresh,
  });

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab> {
  String _search = '';

  static const _orderStatuses = [
    'Menunggu Pembayaran',
    'Diproses',
    'Dikirim',
    'Selesai',
    'Dibatalkan',
  ];

  Future<void> _updateOrder(
    OrderModel order,
    String newStatus, {
    String? noResi,
  }) async {
    try {
      await widget.appState.api.updateOrderStatus(
        orderId: order.id,
        status: newStatus,
        noResi: noResi,
      );
      if (!mounted) return;
      showSnack(
        context,
        widget.appState.locale.tr(
          'Pesanan #${order.orderNumber} diperbarui ke $newStatus',
          'Order #${order.orderNumber} updated to $newStatus',
        ),
      );
      widget.onRefresh();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  void _openManageOrderDialog(OrderModel order, {String? initialStatus}) {
    final l = widget.appState.locale;
    String selectedStatus = initialStatus ??
        (_orderStatuses.contains(order.status)
            ? order.status
            : _orderStatuses.first);
    final resiCtrl = TextEditingController(text: order.noResi ?? '');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.tr('Tentukan Status Pesanan', 'Update Order Decision'),
                    style: AppTheme.displayFont(fontSize: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '#${order.orderNumber} • ${order.namaPembeli ?? 'Pembeli'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: selectedStatus,
                    decoration: InputDecoration(
                      labelText: l.tr('Status Pesanan', 'Order Status'),
                    ),
                    items: _orderStatuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedStatus = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: resiCtrl,
                    decoration: InputDecoration(
                      labelText: l.tr(
                        'Nomor Resi Pengiriman (Opsional)',
                        'Tracking Number (Optional)',
                      ),
                      hintText: 'Contoh: JNE-123456789',
                    ),
                  ),
                  const SizedBox(height: 20),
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
                            Navigator.of(ctx).pop();
                            _updateOrder(
                              order,
                              selectedStatus,
                              noResi: resiCtrl.text.trim(),
                            );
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.appState.locale;
    final filtered = _search.trim().isEmpty
        ? widget.orders
        : widget.orders
            .where((o) =>
                o.orderNumber.toLowerCase().contains(_search.toLowerCase()) ||
                (o.namaPembeli ?? '')
                    .toLowerCase()
                    .contains(_search.toLowerCase()))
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
              '${l.tr('Kelola Pesanan', 'Manage Orders')} (${filtered.length})',
              style: AppTheme.displayFont(fontSize: 20),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 210,
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText:
                          l.tr('Cari order / pembeli...', 'Search order...'),
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    initialValue: widget.statusFilter,
                    isExpanded: true,
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: l.tr('Filter Status', 'Status Filter'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(
                          l.tr('Semua Status', 'All Statuses'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ..._orderStatuses.map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) widget.onFilterChanged(v);
                    },
                  ),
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
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      l.tr('Tidak ada pesanan.', 'No orders found.'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 22),
                    itemBuilder: (_, i) {
                      final o = filtered[i];
                      final isCompact = MediaQuery.of(context).size.width < 640;

                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '#${o.orderNumber} • ${o.namaPembeli ?? 'Pembeli'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              StatusBadge(status: o.status),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            [
                              Formatters.rupiah(o.totalHarga),
                              o.metodePembayaran,
                              Formatters.dateShort(o.createdAt),
                              if (o.noResi != null && o.noResi!.isNotEmpty)
                                'Resi: ${o.noResi}',
                            ].join(' • '),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                          if (o.alamatPengiriman.isNotEmpty)
                            Text(
                              '${l.tr('Alamat', 'Address')}: ${o.alamatPengiriman}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      );

                      final manageBtn = OutlinedButton.icon(
                        onPressed: () => _openManageOrderDialog(o),
                        icon: const Icon(Icons.edit_note, size: 18),
                        label: Text(l.tr('Tentukan', 'Manage')),
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            details,
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: manageBtn,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: details),
                          const SizedBox(width: 12),
                          manageBtn,
                        ],
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

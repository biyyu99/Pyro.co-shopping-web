import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'admin/admin_orders_tab.dart';
import 'admin/admin_overview_tab.dart';
import 'admin/admin_products_tab.dart';

class AdminScreen extends StatefulWidget {
  final AppState appState;

  const AdminScreen({super.key, required this.appState});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  AdminDashboardData? _dashboard;
  List<OrderModel> _orders = [];
  String _orderStatusFilter = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait([
        widget.appState.api.getAdminDashboard(),
        widget.appState.api.getAllOrders(
          status: _orderStatusFilter.isEmpty ? null : _orderStatusFilter,
        ),
        widget.appState.fetchCategories(),
        widget.appState.fetchProducts(),
      ]);
      if (!mounted) return;
      setState(() {
        _dashboard = res[0] as AdminDashboardData;
        _orders = res[1] as List<OrderModel>;
      });
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final pad = width < 760 ? 16.0 : 32.0;
    final l = widget.appState.locale;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          'Admin Studio',
                          style: AppTheme.displayFont(
                            fontSize: width < 500 ? 24 : 30,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.tr(
                            'Kelola barang, tambah stok, dan tentukan status pesanan.',
                            'Manage products, stock, and order decisions.',
                          ),
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _loadAll,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: Text(l.tr('Segarkan', 'Refresh')),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  isScrollable: width < 680,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: l.tr('Ringkasan', 'Overview')),
                    Tab(text: l.tr('Barang & Stok', 'Products & Stock')),
                    Tab(text: l.tr('Pesanan', 'Orders')),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : TabBarView(
                        controller: _tabCtrl,
                        children: [
                          AdminOverviewTab(
                            dashboard: _dashboard,
                            locale: l,
                          ),
                          AdminProductsTab(
                            appState: widget.appState,
                            onRefresh: _loadAll,
                          ),
                          AdminOrdersTab(
                            appState: widget.appState,
                            orders: _orders,
                            statusFilter: _orderStatusFilter,
                            onFilterChanged: (v) {
                              _orderStatusFilter = v;
                              _loadAll();
                            },
                            onRefresh: _loadAll,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

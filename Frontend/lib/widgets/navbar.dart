import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

class PyroNavbar extends StatelessWidget {
  final AppState appState;
  final VoidCallback onOpenCart;

  const PyroNavbar({
    super.key,
    required this.appState,
    required this.onOpenCart,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isCompact = width < 760;
    final isPhone = width < 480;
    final l = appState.locale;

    return Container(
      height: isPhone ? 64 : 72,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isPhone ? 12 : (isCompact ? 16 : 32),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => appState.setSection(
                    appState.isAdmin ? AppSection.admin : AppSection.storefront,
                  ),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: PyroLogo(fontSize: isPhone ? 16 : 20),
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 40),
                  if (!appState.isAdmin)
                    _NavLink(
                      label: l.tr('Koleksi', 'Collection'),
                      active: appState.activeSection == AppSection.storefront,
                      onTap: () => appState.setSection(AppSection.storefront),
                    ),
                  if (appState.isAuthenticated && !appState.isAdmin) ...[
                    const SizedBox(width: 24),
                    _NavLink(
                      label: l.tr('Pesanan & Profil', 'Orders & Profile'),
                      active: appState.activeSection == AppSection.account,
                      onTap: () => appState.setSection(AppSection.account),
                    ),
                  ],
                  if (appState.isAdmin)
                    _NavLink(
                      label: 'Admin Studio',
                      active: true,
                      onTap: () => appState.setSection(AppSection.admin),
                    ),
                ],
                const Spacer(),
                _LocaleToggle(
                  locale: l,
                  onChanged: appState.setLocale,
                ),
                const SizedBox(width: 10),
                if (isCompact && appState.isAuthenticated && !appState.isAdmin)
                  PopupMenuButton<AppSection>(
                    icon: const Icon(Icons.menu, color: AppColors.textPrimary),
                    onSelected: appState.setSection,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: AppSection.storefront,
                        child: Text(l.tr('Koleksi', 'Collection')),
                      ),
                      PopupMenuItem(
                        value: AppSection.account,
                        child: Text(l.tr('Pesanan & Profil', 'Orders & Profile')),
                      ),
                    ],
                  ),
                if (!appState.isAdmin)
                  // Cart Button
                  InkWell(
                  onTap: onOpenCart,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.roseTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.roseBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shopping_bag_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                        if (!isCompact) ...[
                          const SizedBox(width: 6),
                          Text(
                            l.tr('Keranjang', 'Cart'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                        if (appState.cartBadgeCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${appState.cartBadgeCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (appState.isAuthenticated)
                  PopupMenuButton<String>(
                    offset: const Offset(0, 44),
                    onSelected: (val) async {
                      if (val == 'account') {
                        appState.setSection(AppSection.account);
                      } else if (val == 'admin') {
                        appState.setSection(AppSection.admin);
                      } else if (val == 'logout') {
                        await appState.logout();
                        if (context.mounted) {
                          showSnack(
                            context,
                            l.tr('Anda telah keluar.', 'You have signed out.'),
                          );
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: AppColors.primary,
                            child: Text(
                              appState.currentUser!.name
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!isCompact) ...[
                            const SizedBox(width: 8),
                            Text(
                              appState.currentUser!.name.split(' ').first,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        enabled: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appState.currentUser!.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              appState.currentUser!.role,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      if (!appState.isAdmin)
                        PopupMenuItem(
                          value: 'account',
                          child: Text(
                            l.tr('Akun & Riwayat Pesanan', 'Account & Orders'),
                          ),
                        ),
                      if (appState.isAdmin)
                        const PopupMenuItem(
                          value: 'admin',
                          child: Text('Admin Studio'),
                        ),
                      PopupMenuItem(
                        value: 'logout',
                        child: Text(
                          l.tr('Keluar', 'Sign Out'),
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  )
                else
                  OutlinedButton(
                    onPressed: () => showAuthDialog(context, appState),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                    ),
                    child: Text(l.tr('Masuk', 'Sign In')),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 2,
              width: active ? 20 : 0,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocaleToggle extends StatelessWidget {
  final AppLocale locale;
  final ValueChanged<AppLocale> onChanged;

  const _LocaleToggle({required this.locale, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn('ID', AppLocale.id),
          _btn('EN', AppLocale.en),
        ],
      ),
    );
  }

  Widget _btn(String label, AppLocale target) {
    final active = locale == target;
    return InkWell(
      onTap: () => onChanged(target),
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

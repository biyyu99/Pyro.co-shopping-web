import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AdminCategoriesTab extends StatelessWidget {
  final AppState appState;
  final VoidCallback onRefresh;

  const AdminCategoriesTab({
    super.key,
    required this.appState,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final cats = appState.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Daftar Kategori (${cats.length})',
              style: AppTheme.displayFont(fontSize: 20),
            ),
            ElevatedButton.icon(
              onPressed: () => _openCategoryForm(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Kategori'),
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
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cats.length,
              separatorBuilder: (_, _) => const Divider(height: 20),
              itemBuilder: (_, i) {
                final c = cats[i];
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.namaKategori,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          if (c.deskripsi != null && c.deskripsi!.isNotEmpty)
                            Text(
                              c.deskripsi!,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${c.totalProduk} produk',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _openCategoryForm(context, existing: c),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: AppColors.error,
                      ),
                      onPressed: () async {
                        try {
                          await appState.api.deleteCategory(c.id);
                          if (!context.mounted) return;
                          showSnack(context, 'Kategori dihapus');
                          onRefresh();
                        } catch (e) {
                          if (context.mounted) {
                            showSnack(context, e.toString(), isError: true);
                          }
                        }
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _openCategoryForm(BuildContext context, {CategoryModel? existing}) {
    final namaCtrl = TextEditingController(text: existing?.namaKategori ?? '');
    final descCtrl = TextEditingController(text: existing?.deskripsi ?? '');

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Tambah Kategori' : 'Edit Kategori',
                  style: AppTheme.displayFont(fontSize: 22),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Kategori'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (namaCtrl.text.trim().length < 2) return;
                    try {
                      if (existing == null) {
                        await appState.api.createCategory(
                          namaKategori: namaCtrl.text.trim(),
                          deskripsi: descCtrl.text.trim(),
                        );
                      } else {
                        await appState.api.updateCategory(
                          id: existing.id,
                          namaKategori: namaCtrl.text.trim(),
                          deskripsi: descCtrl.text.trim(),
                        );
                      }
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!context.mounted) return;
                      showSnack(context, 'Kategori disimpan');
                      onRefresh();
                    } catch (e) {
                      if (context.mounted) {
                        showSnack(context, e.toString(), isError: true);
                      }
                    }
                  },
                  child: const Text('Simpan Kategori'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

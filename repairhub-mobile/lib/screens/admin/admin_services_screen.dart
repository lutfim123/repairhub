import 'package:flutter/material.dart';

import '../../core/motion/app_haptics.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/app_sheet.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/app_segmented_bar.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../core/widgets/offline_banner.dart';
import '../../models/category_model.dart';
import '../../models/service_item_model.dart';
import '../../state/repairhub_store.dart';
import 'admin_service_form_screen.dart';
import 'category_form_sheet.dart';

enum _ActiveFilter { all, active, inactive }

class AdminServicesScreen extends StatefulWidget {
  const AdminServicesScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<AdminServicesScreen> createState() => _AdminServicesScreenState();
}

class _AdminServicesScreenState extends State<AdminServicesScreen> {
  int _segmentIndex = 0; // 0 = Layanan, 1 = Kategori
  int? _selectedCategoryId; // null = Semua
  _ActiveFilter _activeFilter = _ActiveFilter.all;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openServiceForm({RepairServiceItem? existing}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminServiceFormScreen(
          store: widget.store,
          existingItem: existing,
        ),
      ),
    );
  }

  Future<void> _openCategorySheet({ServiceCategory? existing}) async {
    await showAppSheet<void>(
      context: context,
      title: existing == null ? 'Tambah kategori' : 'Edit kategori',
      builder: (BuildContext sheetContext) {
        return CategoryFormSheetContent(
          store: widget.store,
          existingCategory: existing,
        );
      },
    );
  }

  Future<void> _attemptDeleteCategory(ServiceCategory category) async {
    final error = await widget.store.deleteCategory(category.id);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final categories = widget.store.categories;
        final q = _searchController.text.trim().toLowerCase();
        final filteredItems = widget.store.allItems.where((item) {
          if (_selectedCategoryId != null &&
              item.categoryId != _selectedCategoryId) {
            return false;
          }
          if (_activeFilter == _ActiveFilter.active && !item.isActive) {
            return false;
          }
          if (_activeFilter == _ActiveFilter.inactive && item.isActive) {
            return false;
          }
          if (q.isNotEmpty) {
            final catName =
                widget.store.categoryById(item.categoryId)?.name.toLowerCase() ??
                    '';
            final hay = '${item.name} $catName'.toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList(growable: false);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Text('Kelola Layanan', style: AppTypography.display()),
              ),

              Padding(
                padding: AppSpacing.screenPadding,
                child: AppSegmentedBar(
                  labels: const ['Layanan', 'Kategori'],
                  selectedIndex: _segmentIndex,
                  onChanged: (idx) => setState(() => _segmentIndex = idx),
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              OfflineConnectionBanner(
                store: widget.store,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    await widget.store.refreshAll();
                  },
                  child: SwapSwitcher(
                    alignment: Alignment.topCenter,
                    child: _segmentIndex == 0
                        ? _buildServicesPanel(
                            context,
                            categories,
                            filteredItems,
                          )
                        : _buildCategoriesPanel(context, categories),
                  ),
                ),
              ),

              // Extended CTA button at bottom right
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AppPrimaryButton(
                    label: _segmentIndex == 0
                        ? 'Tambah layanan'
                        : 'Tambah kategori',
                    icon: Icons.add_rounded,
                    fullWidth: false,
                    onPressed: () {
                      if (_segmentIndex == 0) {
                        _openServiceForm();
                      } else {
                        _openCategorySheet();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildServicesPanel(
    BuildContext context,
    List<ServiceCategory> categories,
    List<RepairServiceItem> filteredItems,
  ) {
    final motion = AppMotion.of(context);

    return ListView(
      key: const ValueKey<String>('panel_layanan'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      children: [
        AppSearchField(
          controller: _searchController,
          hintText: 'Cari layanan atau kategori',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.base),

        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              AppFilterChip(
                label: 'Semua',
                selected: _selectedCategoryId == null,
                onTap: () => setState(() => _selectedCategoryId = null),
              ),
              ...categories.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: AppFilterChip(
                    label: cat.name,
                    selected: _selectedCategoryId == cat.id,
                    onTap: () => setState(() => _selectedCategoryId = cat.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Active status toggle: Semua | Aktif | Nonaktif
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.buttonAll,
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: _ActiveFilter.values.map((filter) {
                final bool sel = _activeFilter == filter;
                final String title = switch (filter) {
                  _ActiveFilter.all => 'SEMUA',
                  _ActiveFilter.active => 'AKTIF',
                  _ActiveFilter.inactive => 'NONAKTIF',
                };
                return AppPressable(
                  minHeight: 40,
                  minWidth: 48,
                  borderRadius: AppRadius.mdAll,
                  onTap: () {
                    AppHaptics.selectionClick();
                    setState(() => _activeFilter = filter);
                  },
                  child: AnimatedContainer(
                    duration: motion.stateChange,
                    curve: motion.stateChangeCurve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.tintTeal : AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Text(
                      title,
                      style: AppTypography.label(
                        color: sel ? AppColors.primary : AppColors.mutedInk,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.base),

        // Hairline-divided service rows
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.hairline),
              bottom: BorderSide(color: AppColors.hairline),
            ),
          ),
          child: filteredItems.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Text(
                    'Tidak ada layanan yang sesuai filter.',
                    style: AppTypography.body(color: AppColors.mutedInk),
                  ),
                )
              : Column(
                  children: List.generate(filteredItems.length, (idx) {
                    final item = filteredItems[idx];
                    final catName =
                        widget.store.categoryById(item.categoryId)?.name ??
                            'Elektronik';

                    return Column(
                      children: [
                        if (idx > 0) const Divider(height: 1),
                        AnimatedOpacity(
                          opacity: item.isActive ? 1.0 : 0.5,
                          duration: motion.stateChange,
                          curve: motion.stateChangeCurve,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                CategoryIconTile(
                                  icon: item.iconKey.iconData,
                                  size: 56,
                                  active: item.isActive,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              item.name,
                                              style: AppTypography.bodySemibold(
                                                color: item.isActive
                                                    ? AppColors.ink
                                                    : AppColors.mutedInk,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          SwapSwitcher(
                                            child: item.isActive
                                                ? const SizedBox.shrink(
                                                    key: ValueKey<bool>(true),
                                                  )
                                                : Container(
                                                    key: const ValueKey<bool>(
                                                        false),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: AppSpacing.sm,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .statusDibatalkanBg,
                                                      borderRadius:
                                                          AppRadius.fullAll,
                                                    ),
                                                    child: Text(
                                                      'NONAKTIF',
                                                      style:
                                                          AppTypography.label(
                                                        color: AppColors
                                                            .statusDibatalkanText,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        catName.toUpperCase(),
                                        style: AppTypography.label(
                                          color: AppColors.mutedInk,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: AppSpacing.xs,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          RupiahText(
                                            amount: item.estimatedPrice,
                                            prefix: 'Est. ',
                                            style: AppTypography.monoSm(
                                              color: item.isActive
                                                  ? AppColors.ink
                                                  : AppColors.mutedInk,
                                            ),
                                          ),
                                          Text(
                                            item.estimatedDuration ?? '1–2 Hari',
                                            style: AppTypography.body(
                                              color: AppColors.mutedInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                AppPressable(
                                  minWidth: 48,
                                  minHeight: 48,
                                  borderRadius: AppRadius.mdAll,
                                  onTap: () => _openServiceForm(existing: item),
                                  child: const Center(
                                    child: Icon(
                                      Icons.edit_rounded,
                                      size: 20,
                                      color: AppColors.mutedInk,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: item.isActive,
                                  onChanged: (_) async {
                                    AppHaptics.selectionClick();
                                    final err = await widget.store
                                        .toggleServiceActive(item.id);
                                    if (err != null && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(err),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
        ),
      ],
    );
  }

  Widget _buildCategoriesPanel(
    BuildContext context,
    List<ServiceCategory> categories,
  ) {
    return ListView(
      key: const ValueKey<String>('panel_kategori'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.hairline),
              bottom: BorderSide(color: AppColors.hairline),
            ),
          ),
          child: Column(
            children: List.generate(categories.length, (idx) {
              final cat = categories[idx];
              final bool canDelete = cat.itemsCount == 0;

              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Row(
                      children: [
                        CategoryIconTile(
                          icon: cat.iconKey.iconData,
                          size: 48,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cat.name,
                                style: AppTypography.bodySemibold(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (cat.description != null &&
                                  cat.description!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  cat.description!,
                                  style: AppTypography.body(
                                    color: AppColors.mutedInk,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                '${cat.itemsCount} layanan',
                                style: AppTypography.monoSm(),
                              ),
                            ],
                          ),
                        ),
                        AppPressable(
                          minWidth: 48,
                          minHeight: 48,
                          borderRadius: AppRadius.mdAll,
                          onTap: () => _openCategorySheet(existing: cat),
                          child: const Center(
                            child: Icon(
                              Icons.edit_rounded,
                              size: 20,
                              color: AppColors.mutedInk,
                            ),
                          ),
                        ),
                        AppPressable(
                          minWidth: 48,
                          minHeight: 48,
                          borderRadius: AppRadius.mdAll,
                          onTap: () => _attemptDeleteCategory(cat),
                          child: Center(
                            child: Icon(
                              Icons.delete_rounded,
                              size: 20,
                              color: canDelete
                                  ? AppColors.statusDitolakText
                                  : AppColors.mutedInk.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

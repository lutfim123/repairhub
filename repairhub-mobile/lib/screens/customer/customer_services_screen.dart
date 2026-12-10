import 'package:flutter/material.dart';

import '../../core/motion/app_haptics.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/app_sheet.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/slip_visibility.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../core/widgets/offline_banner.dart';
import '../../models/service_item_model.dart';
import '../../state/repairhub_store.dart';
import 'submit_service_screen.dart';

enum _ServiceSortMode { latest, nameAsc, cheapest, expensive }

class CustomerServicesScreen extends StatefulWidget {
  const CustomerServicesScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<CustomerServicesScreen> createState() => _CustomerServicesScreenState();
}

class _CustomerServicesScreenState extends State<CustomerServicesScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedCategoryId; // null = Semua
  double? _minPrice;
  double? _maxPrice;
  _ServiceSortMode _sortMode = _ServiceSortMode.latest;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_consumePendingCategoryFilter);
  }

  void _consumePendingCategoryFilter() {
    final pending = widget.store.pendingCatalogCategoryFilter;
    if (pending != null && mounted) {
      widget.store.clearPendingCatalogCategoryFilter();
      setState(() => _selectedCategoryId = pending);
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_consumePendingCategoryFilter);
    _searchController.dispose();
    super.dispose();
  }

  List<RepairServiceItem> _filteredItems() {
    final q = _searchController.text.trim().toLowerCase();
    final list = widget.store.activeItems.where((item) {
      if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_minPrice != null && item.estimatedPrice < _minPrice!) return false;
      if (_maxPrice != null && item.estimatedPrice > _maxPrice!) return false;
      if (q.isNotEmpty) {
        final catName =
            widget.store.categoryById(item.categoryId)?.name.toLowerCase() ??
                '';
        final hay =
            '${item.name} ${item.description ?? ''} $catName'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (_sortMode) {
      case _ServiceSortMode.latest:
        list.sort((a, b) => b.id.compareTo(a.id));
      case _ServiceSortMode.nameAsc:
        list.sort((a, b) => a.name.compareTo(b.name));
      case _ServiceSortMode.cheapest:
        list.sort((a, b) => a.estimatedPrice.compareTo(b.estimatedPrice));
      case _ServiceSortMode.expensive:
        list.sort((a, b) => b.estimatedPrice.compareTo(a.estimatedPrice));
    }
    return list;
  }

  Future<void> _openFilterSheet() async {
    final minCtrl = TextEditingController(
      text: _minPrice?.round().toString() ?? '',
    );
    final maxCtrl = TextEditingController(
      text: _maxPrice?.round().toString() ?? '',
    );
    _ServiceSortMode tempSort = _sortMode;

    await showAppSheet<void>(
      context: context,
      title: 'Filter & Urutkan',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Harga minimum',
                        controller: minCtrl,
                        hintText: 'Rp 100.000',
                        mono: true,
                        fillColor: AppColors.paper,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: 'Harga maksimum',
                        controller: maxCtrl,
                        hintText: 'Rp 500.000',
                        mono: true,
                        fillColor: AppColors.paper,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'URUTKAN',
                  style: AppTypography.label(color: AppColors.mutedInk),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppFilterChip(
                      label: 'Terbaru',
                      selected: tempSort == _ServiceSortMode.latest,
                      onTap: () => setSheetState(
                          () => tempSort = _ServiceSortMode.latest),
                    ),
                    AppFilterChip(
                      label: 'Nama A–Z',
                      selected: tempSort == _ServiceSortMode.nameAsc,
                      onTap: () => setSheetState(
                          () => tempSort = _ServiceSortMode.nameAsc),
                    ),
                    AppFilterChip(
                      label: 'Termurah',
                      selected: tempSort == _ServiceSortMode.cheapest,
                      onTap: () => setSheetState(
                          () => tempSort = _ServiceSortMode.cheapest),
                    ),
                    AppFilterChip(
                      label: 'Termahal',
                      selected: tempSort == _ServiceSortMode.expensive,
                      onTap: () => setSheetState(
                          () => tempSort = _ServiceSortMode.expensive),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.base),
                AppPrimaryButton(
                  label: 'Terapkan',
                  onPressed: () {
                    setState(() {
                      _minPrice = double.tryParse(minCtrl.text.trim());
                      _maxPrice = double.tryParse(maxCtrl.text.trim());
                      _sortMode = tempSort;
                    });
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );

    minCtrl.dispose();
    maxCtrl.dispose();
  }

  Future<void> _openServiceDetailSheet(RepairServiceItem item) async {
    final categoryName =
        widget.store.categoryById(item.categoryId)?.name ?? 'Elektronik';

    await showAppSheet<void>(
      context: context,
      title: item.name,
      builder: (BuildContext sheetContext) {
        return AnimatedBuilder(
          animation: widget.store,
          builder: (BuildContext ctx, _) {
            final bool isSelected = widget.store.isInDraftCart(item.id);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CategoryIconTile(
                      icon: item.iconKey.iconData,
                      size: 56,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tintTeal,
                        borderRadius: AppRadius.fullAll,
                      ),
                      child: Text(
                        categoryName.toUpperCase(),
                        style: AppTypography.label(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  item.description ?? 'Layanan perbaikan perangkat elektronik.',
                  style: AppTypography.body(color: AppColors.mutedInk),
                ),
                const SizedBox(height: AppSpacing.base),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.base),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ESTIMASI HARGA',
                            style:
                                AppTypography.label(color: AppColors.mutedInk),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          RupiahText(
                            amount: item.estimatedPrice,
                            prefix: 'Est. ',
                            style: AppTypography.mono(),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'DURASI',
                            style:
                                AppTypography.label(color: AppColors.mutedInk),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 18,
                                color: AppColors.mutedInk,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                item.estimatedDuration ?? '1–2 Hari',
                                style: AppTypography.body(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.base),
                AppPrimaryButton(
                  label: isSelected
                      ? 'Hapus dari pengajuan'
                      : 'Tambah ke pengajuan',
                  onPressed: () {
                    AppHaptics.selectionClick();
                    widget.store.toggleDraftItem(item);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final categories = widget.store.categories;
        final items = _filteredItems();
        final selectedCount = widget.store.draftCartCount;
        final selectedTotal = widget.store.draftCartTotal;
        final motion = AppMotion.of(context);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AppBar title
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Text('Layanan', style: AppTypography.display()),
              ),

              // Search Row + 52px Filter/Sort Button
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchController,
                        hintText: 'Cari layanan, mis. LCD, baterai',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppSquareIconButton(
                      icon: Icons.tune_rounded,
                      size: 52,
                      semanticLabel: 'Filter dan urutkan layanan',
                      onTap: _openFilterSheet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              // Scrollable Category Filter Chips
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: AppSpacing.screenPadding,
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
                          onTap: () =>
                              setState(() => _selectedCategoryId = cat.id),
                        ),
                      ),
                    ),
                  ],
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

              // Filtered service rows (cross-fade 120ms, no stagger)
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    await widget.store.refreshAll();
                  },
                  child: SwapSwitcher(
                    alignment: Alignment.topCenter,
                    child: items.isEmpty
                        ? ListView(
                            key: const ValueKey<String>('empty'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: AppSpacing.screenPadding,
                            children: [
                              Text(
                                'Tidak ada layanan yang cocok dengan pencarian atau filter.',
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            key: ValueKey<String>(
                              'list_${_selectedCategoryId}_${_sortMode.name}_${_searchController.text}_${_minPrice}_$_maxPrice',
                            ),
                            physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screen,
                            0,
                            AppSpacing.screen,
                            AppSpacing.lg,
                          ),
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (BuildContext ctx, int idx) {
                            final item = items[idx];
                            final bool isSelected =
                                widget.store.isInDraftCart(item.id);
                            return AppPressable(
                              onTap: () => _openServiceDetailSheet(item),
                              backgroundColor: AppColors.surface,
                              pressedBackgroundColor: AppColors.paper,
                              border: Border.all(color: AppColors.hairline),
                              borderRadius: AppRadius.cardAll,
                              padding: const EdgeInsets.all(AppSpacing.base),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CategoryIconTile(
                                    icon: item.iconKey.iconData,
                                    size: 72,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: AppTypography.bodySemibold(),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          item.description ?? '',
                                          style: AppTypography.body(
                                            color: AppColors.mutedInk,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Wrap(
                                          spacing: AppSpacing.sm,
                                          runSpacing: AppSpacing.xs,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            RupiahText(
                                              amount: item.estimatedPrice,
                                              prefix: 'Est. ',
                                              style: AppTypography.mono(),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.schedule_rounded,
                                                  size: 18,
                                                  color: AppColors.mutedInk,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.xs,
                                                ),
                                                Flexible(
                                                  child: Text(
                                                    item.estimatedDuration ??
                                                        '1–2 Hari',
                                                    style: AppTypography.body(
                                                      color: AppColors.mutedInk,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Semantics(
                                    button: true,
                                    toggled: isSelected,
                                    label: isSelected
                                        ? 'Hapus ${item.name}'
                                        : 'Tambah ${item.name}',
                                    child: AppPressable(
                                      minWidth: 48,
                                      minHeight: 48,
                                      borderRadius: AppRadius.fullAll,
                                      onTap: () {
                                        AppHaptics.selectionClick();
                                        widget.store.toggleDraftItem(item);
                                      },
                                      child: AnimatedContainer(
                                        duration: motion.stateChange,
                                        curve: motion.stateChangeCurve,
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.paper,
                                          shape: BoxShape.circle,
                                          border: isSelected
                                              ? null
                                              : Border.all(
                                                  color: AppColors.hairline,
                                                ),
                                        ),
                                        alignment: Alignment.center,
                                        child: SwapSwitcher(
                                          child: Icon(
                                            isSelected
                                                ? Icons.check_rounded
                                                : Icons.add_rounded,
                                            key: ValueKey<bool>(isSelected),
                                            size: 24,
                                            color: isSelected
                                                ? AppColors.onPrimary
                                                : AppColors.ink,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  ),
                ),
              ),

              // Sticky Selection Bar: rises 160ms on 0->1, drops 160ms on 1->0
              SlipVisibility(
                visible: selectedCount > 0,
                axisAlignment: 1.0,
                child: RepaintBoundary(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                      vertical: AppSpacing.md,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        top: BorderSide(color: AppColors.hairline, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            runSpacing: 2,
                            children: [
                              SwapSwitcher(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '$selectedCount layanan dipilih · ',
                                  key: ValueKey<int>(selectedCount),
                                  style: AppTypography.mono(),
                                ),
                              ),
                              RupiahText(
                                amount: selectedTotal,
                                style: AppTypography.mono(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        AppPrimaryButton(
                          label: 'Lanjut ajukan',
                          fullWidth: false,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    SubmitServiceScreen(store: widget.store),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

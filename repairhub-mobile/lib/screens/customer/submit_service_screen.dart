import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
import '../../core/utils/photo_picker_helper.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/device_photo_box.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../state/repairhub_store.dart';
import 'service_detail_screen.dart';

class SubmitServiceScreen extends StatefulWidget {
  const SubmitServiceScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<SubmitServiceScreen> createState() => _SubmitServiceScreenState();
}

class _SubmitServiceScreenState extends State<SubmitServiceScreen> {
  final TextEditingController _brandController =
      TextEditingController(text: 'Samsung');
  final TextEditingController _modelController =
      TextEditingController(text: 'Galaxy A54');
  final TextEditingController _complaintController = TextEditingController();
  final Map<int, TextEditingController> _noteControllers = {};

  final GlobalKey _brandFieldKey = GlobalKey();
  final GlobalKey _modelFieldKey = GlobalKey();
  final GlobalKey _servicesKey = GlobalKey();
  final GlobalKey _complaintKey = GlobalKey();
  final GlobalKey _photoKey = GlobalKey();

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late List<SelectedBookingItem> _displayedItems;

  String? _selectedPhotoPreset = 'phone_cracked';
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoName;
  String? _brandError;
  String? _modelError;
  String? _servicesError;
  String? _complaintError;
  String? _photoError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _displayedItems = List<SelectedBookingItem>.from(
      widget.store.draftCartItems,
    );
    for (final entry in _displayedItems) {
      _noteControllers[entry.item.id] =
          TextEditingController(text: entry.notes);
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _complaintController.dispose();
    for (final c in _noteControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerForItem(SelectedBookingItem entry) {
    return _noteControllers.putIfAbsent(
      entry.item.id,
      () => TextEditingController(text: entry.notes),
    );
  }

  void _syncAdditionsFromStore() {
    final storeItems = widget.store.draftCartItems;
    for (final entry in storeItems) {
      final exists = _displayedItems.any((e) => e.item.id == entry.item.id);
      if (!exists) {
        final insertIdx = _displayedItems.length;
        _displayedItems.add(entry);
        _controllerForItem(entry);
        _listKey.currentState?.insertItem(
          insertIdx,
          duration: AppMotion.of(context).expand,
        );
      }
    }
    setState(() => _servicesError = null);
  }

  void _removeItem(int index) {
    if (index < 0 || index >= _displayedItems.length) return;
    final removed = _displayedItems.removeAt(index);
    widget.store.removeDraftItem(removed.item.id);

    final motion = AppMotion.of(context);
    _listKey.currentState?.removeItem(
      index,
      (BuildContext ctx, Animation<double> animation) {
        return buildSlipListTransition(
          animation: animation,
          motion: motion,
          child: _buildServiceRow(removed, index, interactive: false),
        );
      },
      duration: motion.expand,
    );
    setState(() {});
  }

  Future<void> _openServicePicker() async {
    final searchCtrl = TextEditingController();
    int? pickerCatId;

    await showAppSheet<void>(
      context: context,
      title: 'Pilih layanan',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final q = searchCtrl.text.trim().toLowerCase();
            final categories = widget.store.categories;
            final available = widget.store.activeItems.where((item) {
              if (pickerCatId != null && item.categoryId != pickerCatId) {
                return false;
              }
              if (q.isNotEmpty && !item.name.toLowerCase().contains(q)) {
                return false;
              }
              return true;
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSearchField(
                  controller: searchCtrl,
                  hintText: 'Cari layanan...',
                  fillColor: AppColors.paper,
                  onChanged: (_) => setSheetState(() {}),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      AppFilterChip(
                        label: 'Semua',
                        selected: pickerCatId == null,
                        unselectedColor: AppColors.paper,
                        minHeight: 40,
                        onTap: () => setSheetState(() => pickerCatId = null),
                      ),
                      ...categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.sm),
                          child: AppFilterChip(
                            label: cat.name,
                            selected: pickerCatId == cat.id,
                            unselectedColor: AppColors.paper,
                            minHeight: 40,
                            onTap: () =>
                                setSheetState(() => pickerCatId = cat.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...available.map((item) {
                  final alreadyAdded = widget.store.isInDraftCart(item.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: AppRadius.cardAll,
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: AppTypography.bodySemibold(),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                RupiahText(
                                  amount: item.estimatedPrice,
                                  style: AppTypography.monoSm(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppFilterChip(
                            label: alreadyAdded ? 'Dipilih' : 'Tambah',
                            selected: !alreadyAdded,
                            minHeight: 40,
                            onTap: () {
                              if (!alreadyAdded) {
                                widget.store.addDraftItem(item);
                                _syncAdditionsFromStore();
                                Navigator.of(sheetContext).pop();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    );

    searchCtrl.dispose();
  }

  Future<void> _pickPhotoFromDevice(ImageSource source) async {
    if (!widget.store.useApi) {
      setState(() {
        _selectedPhotoPreset = 'phone_cracked';
        _photoError = null;
      });
      return;
    }
    try {
      final picked = await PhotoPickerHelper.pickFromSource(source);
      if (picked == null || !mounted) return;
      setState(() {
        _selectedPhotoPreset = 'phone_cracked';
        _selectedPhotoBytes = picked.bytes;
        _selectedPhotoName = picked.filename;
        _photoError = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat mengakses kamera atau galeri perangkat.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _scrollToErrorKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: AppMotion.of(context).expand,
        curve: AppMotion.of(context).expandCurve,
        alignment: 0.15,
      );
    }
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;

    final brand = _brandController.text.trim();
    final model = _modelController.text.trim();
    final complaint = _complaintController.text.trim();

    final String? brandErr =
        brand.isEmpty ? 'Merek perangkat wajib diisi.' : null;
    final String? modelErr =
        model.isEmpty ? 'Model / tipe perangkat wajib diisi.' : null;
    final String? servicesErr = widget.store.draftCartItems.isEmpty
        ? 'Pilih minimal satu layanan perbaikan.'
        : null;
    final String? complaintErr =
        complaint.isEmpty ? 'Keluhan kerusakan wajib diisi.' : null;
    final String? photoErr = _selectedPhotoPreset == null
        ? 'Foto kerusakan perangkat wajib diunggah.'
        : null;

    if (brandErr != null ||
        modelErr != null ||
        servicesErr != null ||
        complaintErr != null ||
        photoErr != null) {
      setState(() {
        _brandError = brandErr;
        _modelError = modelErr;
        _servicesError = servicesErr;
        _complaintError = complaintErr;
        _photoError = photoErr;
      });
      if (brandErr != null) {
        _scrollToErrorKey(_brandFieldKey);
      } else if (modelErr != null) {
        _scrollToErrorKey(_modelFieldKey);
      } else if (servicesErr != null) {
        _scrollToErrorKey(_servicesKey);
      } else if (complaintErr != null) {
        _scrollToErrorKey(_complaintKey);
      } else {
        _scrollToErrorKey(_photoKey);
      }
      return;
    }

    setState(() => _submitting = true);

    final (created, err) = await widget.store.submitServiceRequest(
      deviceBrand: brand,
      deviceModel: model,
      problemDescription: complaint,
      photoPreset: _selectedPhotoPreset!,
      photoBytes: _selectedPhotoBytes,
      photoFilename: _selectedPhotoName,
    );

    if (!mounted) return;
    if (err != null || created == null) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Gagal mengirim pengajuan servis.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ServiceDetailScreen(
          store: widget.store,
          transactionId: created.id,
        ),
      ),
    );
  }

  Widget _buildServiceRow(
    SelectedBookingItem entry,
    int index, {
    bool interactive = true,
  }) {
    final storeEntry = widget.store.draftCartItems
            .where((e) => e.item.id == entry.item.id)
            .firstOrNull ??
        entry;
    final noteCtrl = _controllerForItem(storeEntry);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          storeEntry.item.name,
                          style: AppTypography.bodySemibold(),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        RupiahText(
                          amount: storeEntry.item.estimatedPrice,
                          style: AppTypography.mono(color: AppColors.mutedInk),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppPressable(
                    minWidth: 48,
                    minHeight: 48,
                    borderRadius: AppRadius.mdAll,
                    enabled: interactive,
                    onTap: () => _removeItem(index),
                    child: const Center(
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.mutedInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: AppRadius.fullAll,
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppPressable(
                          minWidth: 48,
                          minHeight: 48,
                          borderRadius: AppRadius.fullAll,
                          enabled: interactive && storeEntry.quantity > 1,
                          onTap: () {
                            AppHaptics.selectionClick();
                            widget.store.updateDraftQuantity(
                              storeEntry.item.id,
                              storeEntry.quantity - 1,
                            );
                          },
                          child: const Center(
                            child: Icon(Icons.remove_rounded, size: 18),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          child: SwapSwitcher(
                            child: Text(
                              '${storeEntry.quantity}',
                              key: ValueKey<int>(storeEntry.quantity),
                              style: AppTypography.mono(),
                            ),
                          ),
                        ),
                        AppPressable(
                          minWidth: 48,
                          minHeight: 48,
                          borderRadius: AppRadius.fullAll,
                          enabled: interactive && storeEntry.quantity < 50,
                          onTap: () {
                            AppHaptics.selectionClick();
                            widget.store.updateDraftQuantity(
                              storeEntry.item.id,
                              storeEntry.quantity + 1,
                            );
                          },
                          child: const Center(
                            child: Icon(Icons.add_rounded, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: RupiahText(
                      amount: storeEntry.subtotal,
                      style: AppTypography.mono(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: AppColors.hairline),
                ),
                child: TextField(
                  controller: noteCtrl,
                  enabled: interactive,
                  style: AppTypography.caption(color: AppColors.ink),
                  onChanged: (v) => widget.store.updateDraftNotes(
                    storeEntry.item.id,
                    v,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Catatan layanan (opsional)',
                    hintStyle: AppTypography.caption(color: AppColors.mutedInk),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final totalEstimate = widget.store.draftCartTotal;

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // AppBar with back arrow
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.base,
                    AppSpacing.screen,
                    AppSpacing.base,
                  ),
                  child: Row(
                    children: [
                      AppSquareIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Kembali',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text('Ajukan servis', style: AppTypography.title()),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Section: Perangkat (two separate required fields)
                        Text(
                          'PERANGKAT',
                          style: AppTypography.label(color: AppColors.mutedInk),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          key: _brandFieldKey,
                          label: 'Merek perangkat',
                          controller: _brandController,
                          hintText: 'Contoh: Samsung, ASUS, LG',
                          errorText: _brandError,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_brandError != null) {
                              setState(() => _brandError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          key: _modelFieldKey,
                          label: 'Model / tipe perangkat',
                          controller: _modelController,
                          hintText: 'Contoh: Galaxy A54, VivoBook 14',
                          errorText: _modelError,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_modelError != null) {
                              setState(() => _modelError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Section: Layanan dipilih
                        Row(
                          key: _servicesKey,
                          children: [
                            Expanded(
                              child: Text(
                                'LAYANAN DIPILIH',
                                style: AppTypography.label(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppPressable(
                              minHeight: 48,
                              borderRadius: AppRadius.buttonAll,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                              onTap: _openServicePicker,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Tambah layanan',
                                    style: AppTypography.bodySemibold(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.cardAll,
                            border: Border.all(
                              color: _servicesError != null
                                  ? AppColors.statusDitolakText
                                  : AppColors.hairline,
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_displayedItems.isEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.all(AppSpacing.base),
                                  child: Text(
                                    'Belum ada layanan dipilih. Ketuk "Tambah layanan" di atas.',
                                    style: AppTypography.body(
                                      color: AppColors.mutedInk,
                                    ),
                                  ),
                                )
                              else
                                AnimatedList(
                                  key: _listKey,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  initialItemCount: _displayedItems.length,
                                  itemBuilder: (BuildContext ctx, int idx,
                                      Animation<double> animation) {
                                    final item = _displayedItems[idx];
                                    return buildSlipListTransition(
                                      animation: animation,
                                      motion: AppMotion.of(ctx),
                                      child: _buildServiceRow(item, idx),
                                    );
                                  },
                                ),
                              Container(
                                color: AppColors.paper,
                                padding: const EdgeInsets.all(AppSpacing.base),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const DashedHairlineDivider(),
                                    const SizedBox(height: AppSpacing.sm),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Perkiraan total',
                                            style: AppTypography.bodySemibold(),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        RupiahText(
                                          amount: totalEstimate,
                                          emphasized: true,
                                          style: AppTypography.mono(),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Biaya akhir ditentukan teknisi setelah pengecekan',
                                      style: AppTypography.body(
                                        color: AppColors.mutedInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SlipVisibility(
                          visible: _servicesError != null,
                          maintainState: false,
                          child: Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(
                              _servicesError ?? '',
                              style: AppTypography.caption(
                                color: AppColors.statusDitolakText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Section: Keluhan
                        AppTextField(
                          key: _complaintKey,
                          label: 'Keluhan',
                          controller: _complaintController,
                          hintText:
                              'Layar retak setelah jatuh kemarin sore, sentuhan di bagian bawah kadang tidak merespons.',
                          helperText:
                              'Jelaskan kerusakan dan kapan mulai terjadi',
                          errorText: _complaintError,
                          maxLines: 3,
                          onChanged: (_) {
                            if (_complaintError != null) {
                              setState(() => _complaintError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Section: Foto kerusakan (wajib)
                        Column(
                          key: _photoKey,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FOTO KERUSAKAN (WAJIB)',
                              style: AppTypography.label(
                                color: AppColors.mutedInk,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Format JPG, PNG, atau WEBP, maks. 4 MB',
                              style: AppTypography.body(
                                color: AppColors.mutedInk,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: AppPressable(
                                    minHeight: 112,
                                    onTap: () => _pickPhotoFromDevice(
                                      ImageSource.gallery,
                                    ),
                                    backgroundColor: AppColors.surface,
                                    pressedBackgroundColor: AppColors.paper,
                                    border: Border.all(
                                      color: _photoError != null
                                          ? AppColors.statusDitolakText
                                          : AppColors.hairline,
                                    ),
                                    borderRadius: AppRadius.cardAll,
                                    padding:
                                        const EdgeInsets.all(AppSpacing.sm),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AppPressable(
                                              minWidth: 48,
                                              minHeight: 48,
                                              borderRadius: AppRadius.mdAll,
                                              onTap: () => _pickPhotoFromDevice(
                                                ImageSource.camera,
                                              ),
                                              child: const Center(
                                                child: Icon(
                                                  Icons.photo_camera_rounded,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.xs),
                                            AppPressable(
                                              minWidth: 48,
                                              minHeight: 48,
                                              borderRadius: AppRadius.mdAll,
                                              onTap: () => _pickPhotoFromDevice(
                                                ImageSource.gallery,
                                              ),
                                              child: const Center(
                                                child: Icon(
                                                  Icons.photo_library_rounded,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          'Tambah foto',
                                          style: AppTypography.bodyMedium(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: SwapSwitcher(
                                    child: _selectedPhotoPreset != null
                                        ? Stack(
                                            key: ValueKey<String>(
                                              '${_selectedPhotoPreset!}_${_selectedPhotoName ?? 'preset'}',
                                            ),
                                            children: [
                                              SizedBox(
                                                height: 112,
                                                width: double.infinity,
                                                child: DevicePhotoBox(
                                                  presetId:
                                                      _selectedPhotoPreset!,
                                                  imageBytes:
                                                      _selectedPhotoBytes,
                                                  size: null,
                                                ),
                                              ),
                                              Positioned(
                                                top: 0,
                                                right: 0,
                                                child: Semantics(
                                                  button: true,
                                                  label:
                                                      'Hapus foto kerusakan',
                                                  child: AppPressable(
                                                    minWidth: 48,
                                                    minHeight: 48,
                                                    borderRadius:
                                                        AppRadius.fullAll,
                                                    onTap: () => setState(() {
                                                      _selectedPhotoPreset =
                                                          null;
                                                      _selectedPhotoBytes =
                                                          null;
                                                      _selectedPhotoName = null;
                                                    }),
                                                    child: Center(
                                                      child: Container(
                                                        width: 30,
                                                        height: 30,
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: AppColors.ink,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                        alignment:
                                                            Alignment.center,
                                                        child: const Icon(
                                                          Icons.close_rounded,
                                                          size: 16,
                                                          color: AppColors
                                                              .onPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : const SizedBox(
                                            key: ValueKey<String>('no_photo'),
                                            height: 112,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                            SlipVisibility(
                              visible: _photoError != null,
                              maintainState: false,
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(top: AppSpacing.xs),
                                child: Text(
                                  _photoError ?? '',
                                  style: AppTypography.caption(
                                    color: AppColors.statusDitolakText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Bottom CTA
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screen,
                    vertical: AppSpacing.md,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.paper,
                    border: Border(
                      top: BorderSide(color: AppColors.hairline, width: 1),
                    ),
                  ),
                  child: AppPrimaryButton(
                    label: 'Kirim pengajuan',
                    loading: _submitting,
                    onPressed: _handleSubmit,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

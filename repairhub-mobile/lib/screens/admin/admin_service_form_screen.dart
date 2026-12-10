import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/motion/app_haptics.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/photo_picker_helper.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/device_photo_box.dart';
import '../../models/service_item_model.dart';
import '../../state/repairhub_store.dart';

class AdminServiceFormScreen extends StatefulWidget {
  const AdminServiceFormScreen({
    super.key,
    required this.store,
    this.existingItem,
  });

  final RepairHubStore store;
  final RepairServiceItem? existingItem;

  @override
  State<AdminServiceFormScreen> createState() => _AdminServiceFormScreenState();
}

class _AdminServiceFormScreenState extends State<AdminServiceFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;

  late int _selectedCategoryId;
  late bool _isActive;
  String? _imagePreset;
  String? _existingImageUrl;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _saving = false;

  String? _nameError;
  String? _priceError;

  bool get _isEdit => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    final cats = widget.store.categories;
    _nameController = TextEditingController(text: item?.name ?? '');
    _descController = TextEditingController(text: item?.description ?? '');
    _priceController = TextEditingController(
      text: item != null ? item.estimatedPrice.round().toString() : '',
    );
    _durationController =
        TextEditingController(text: item?.estimatedDuration ?? '');
    _selectedCategoryId =
        item?.categoryId ?? (cats.isNotEmpty ? cats.first.id : 1);
    _isActive = item?.isActive ?? true;
    _imagePreset = item?.localImagePreset;
    _existingImageUrl = item?.imageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickServiceImage() async {
    if (!widget.store.useApi) {
      setState(() => _imagePreset = 'phone_cracked');
      return;
    }
    try {
      final picked = await PhotoPickerHelper.pickFromSource(
        ImageSource.gallery,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _imagePreset = 'phone_cracked';
        _pickedImageBytes = picked.bytes;
        _pickedImageName = picked.filename;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka galeri perangkat.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final price = double.tryParse(
      _priceController.text.replaceAll('.', '').trim(),
    );

    if (name.isEmpty || price == null || price < 0) {
      setState(() {
        _nameError = name.isEmpty ? 'Nama layanan wajib diisi.' : null;
        _priceError = (price == null || price < 0)
            ? 'Masukkan estimasi harga yang valid.'
            : null;
      });
      return;
    }

    setState(() => _saving = true);
    final err = await widget.store.saveServiceItem(
      existingId: widget.existingItem?.id,
      categoryId: _selectedCategoryId,
      name: name,
      description: _descController.text,
      estimatedPrice: price,
      estimatedDuration: _durationController.text,
      localImagePreset: _imagePreset,
      imageBytes: _pickedImageBytes,
      imageFilename: _pickedImageName,
      isActive: _isActive,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _handleDelete() async {
    if (!_isEdit || _saving) return;
    setState(() => _saving = true);
    final err = await widget.store.deleteServiceItem(widget.existingItem!.id);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.store.categories;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // AppBar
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
                  Expanded(
                    child: Text(
                      _isEdit ? 'Edit layanan' : 'Tambah layanan',
                      style: AppTypography.title(),
                    ),
                  ),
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
                    AppTextField(
                      label: 'Nama layanan *',
                      controller: _nameController,
                      hintText: 'Contoh: Ganti LCD / Touchscreen',
                      errorText: _nameError,
                      onChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // Category dropdown keyed by integer category.id
                    Text(
                      'KATEGORI',
                      style: AppTypography.label(color: AppColors.mutedInk),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<int>(
                      initialValue: categories.any((c) => c.id == _selectedCategoryId)
                          ? _selectedCategoryId
                          : (categories.isNotEmpty ? categories.first.id : null),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.buttonAll,
                          borderSide:
                              const BorderSide(color: AppColors.hairline),
                        ),
                      ),
                      items: categories
                          .map(
                            (cat) => DropdownMenuItem<int>(
                              value: cat.id,
                              child: Text(cat.name, style: AppTypography.body()),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategoryId = val);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),

                    AppTextField(
                      label: 'Deskripsi layanan',
                      controller: _descController,
                      hintText:
                          'Jelaskan cakupan perbaikan, suku cadang, atau garansi',
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppSpacing.base),

                    AppTextField(
                      label: 'Estimasi harga (Rp)',
                      controller: _priceController,
                      hintText: '450000',
                      mono: true,
                      keyboardType: TextInputType.number,
                      errorText: _priceError,
                      onChanged: (_) {
                        if (_priceError != null) {
                          setState(() => _priceError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),

                    AppTextField(
                      label: 'Estimasi durasi',
                      controller: _durationController,
                      hintText: '1–2 Hari',
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // Upload Gambar Layanan with Tukar cross-fade preview
                    Text(
                      'GAMBAR LAYANAN',
                      style: AppTypography.label(color: AppColors.mutedInk),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Format JPG, PNG, atau WEBP, maks. 2 MB',
                      style: AppTypography.monoSm(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwapSwitcher(
                      alignment: Alignment.centerLeft,
                      child: (_imagePreset == null &&
                              _pickedImageBytes == null &&
                              _existingImageUrl == null)
                          ? AppPressable(
                              key: const ValueKey<String>('upload_tile'),
                              minHeight: 96,
                              onTap: _pickServiceImage,
                              backgroundColor: AppColors.surface,
                              pressedBackgroundColor: AppColors.paper,
                              border: Border.all(color: AppColors.hairline),
                              borderRadius: AppRadius.cardAll,
                              padding: const EdgeInsets.all(AppSpacing.base),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.add_photo_alternate_rounded,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Unggah gambar layanan',
                                      style: AppTypography.bodyMedium(),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Stack(
                              key: ValueKey<String>(
                                'preview_${_pickedImageName ?? _existingImageUrl ?? _imagePreset}',
                              ),
                              children: [
                                DevicePhotoBox(
                                  presetId: _imagePreset ?? 'phone_cracked',
                                  imageBytes: _pickedImageBytes,
                                  imageUrl: _existingImageUrl,
                                  size: 96,
                                ),
                                Positioned(
                                  top: -6,
                                  right: -6,
                                  child: AppPressable(
                                    minWidth: 48,
                                    minHeight: 48,
                                    borderRadius: AppRadius.fullAll,
                                    onTap: () => setState(() {
                                      _imagePreset = null;
                                      _pickedImageBytes = null;
                                      _pickedImageName = null;
                                      _existingImageUrl = null;
                                    }),
                                    child: Center(
                                      child: Container(
                                        width: 28,
                                        height: 28,
                                        decoration: const BoxDecoration(
                                          color: AppColors.ink,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // SwitchListTile "Aktif"
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.hairline),
                          bottom: BorderSide(color: AppColors.hairline),
                        ),
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Aktif',
                          style: AppTypography.bodySemibold(),
                        ),
                        subtitle: Text(
                          'Tampilkan layanan di katalog pelanggan',
                          style: AppTypography.body(color: AppColors.mutedInk),
                        ),
                        value: _isActive,
                        onChanged: (v) {
                          AppHaptics.selectionClick();
                          setState(() => _isActive = v);
                        },
                      ),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppPrimaryButton(
                    label: 'Simpan',
                    loading: _saving,
                    onPressed: _handleSave,
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppOutlinedButton(
                      label: 'Hapus layanan',
                      foregroundColor: AppColors.statusDitolakText,
                      borderColor: AppColors.statusDitolakText,
                      pressedBackgroundColor: AppColors.statusDitolakBg,
                      minHeight: 48,
                      onPressed: _saving ? null : _handleDelete,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

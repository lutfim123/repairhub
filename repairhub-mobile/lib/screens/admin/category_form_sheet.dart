import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/motion/pressable.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/photo_picker_helper.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../models/category_model.dart';
import '../../state/repairhub_store.dart';

class CategoryFormSheetContent extends StatefulWidget {
  const CategoryFormSheetContent({
    super.key,
    required this.store,
    this.existingCategory,
  });

  final RepairHubStore store;
  final ServiceCategory? existingCategory;

  @override
  State<CategoryFormSheetContent> createState() =>
      _CategoryFormSheetContentState();
}

class _CategoryFormSheetContentState extends State<CategoryFormSheetContent> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  bool _hasIconPreview = false;
  Uint8List? _pickedIconBytes;
  String? _pickedIconName;
  bool _saving = false;
  String? _apiError;
  late CategoryIconKey _selectedIconKey;
  String? _nameError;

  bool get _isEdit => widget.existingCategory != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existingCategory?.name ?? '');
    _descController = TextEditingController(
      text: widget.existingCategory?.description ?? '',
    );
    _selectedIconKey =
        widget.existingCategory?.iconKey ?? CategoryIconKey.audio;
    _hasIconPreview = widget.existingCategory != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickCategoryIcon() async {
    if (!widget.store.useApi) {
      setState(() => _hasIconPreview = true);
      return;
    }
    try {
      final picked = await PhotoPickerHelper.pickFromSource(
        ImageSource.gallery,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _hasIconPreview = true;
        _pickedIconBytes = picked.bytes;
        _pickedIconName = picked.filename;
        _apiError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _apiError = 'Tidak dapat membuka galeri perangkat.');
    }
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Nama kategori wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _apiError = null;
    });
    final err = await widget.store.saveCategory(
      existingId: widget.existingCategory?.id,
      name: name,
      description: _descController.text,
      iconKey: _selectedIconKey,
      iconBytes: _pickedIconBytes,
      iconFilename: _pickedIconName,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _apiError = err;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _handleDelete() async {
    if (!_isEdit || _saving) return;
    setState(() {
      _saving = true;
      _apiError = null;
    });
    final err = await widget.store.deleteCategory(widget.existingCategory!.id);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _apiError = err;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Nama kategori *',
          controller: _nameController,
          hintText: 'Contoh: Audio & Speaker',
          fillColor: AppColors.paper,
          errorText: _nameError,
          onChanged: (_) {
            if (_nameError != null) {
              setState(() => _nameError = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Deskripsi (opsional)',
          controller: _descController,
          hintText: 'Contoh: Perbaikan speaker aktif, ampli, dan headset',
          fillColor: AppColors.paper,
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'IKON KATEGORI',
          style: AppTypography.label(color: AppColors.mutedInk),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'JPG, PNG, WEBP, atau SVG · maks. 2 MB',
          style: AppTypography.monoSm(),
        ),
        const SizedBox(height: AppSpacing.sm),
        SwapSwitcher(
          alignment: Alignment.centerLeft,
          child: !_hasIconPreview
              ? AppPressable(
                  key: const ValueKey<String>('upload_icon'),
                  minHeight: 80,
                  onTap: _pickCategoryIcon,
                  backgroundColor: AppColors.paper,
                  pressedBackgroundColor: AppColors.surface,
                  border: Border.all(color: AppColors.hairline),
                  borderRadius: AppRadius.cardAll,
                  padding: const EdgeInsets.all(AppSpacing.base),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.upload_file_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Pilih ikon kategori',
                          style: AppTypography.bodyMedium(),
                        ),
                      ),
                    ],
                  ),
                )
              : Row(
                  key: const ValueKey<String>('preview_icon'),
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CategoryIconTile(
                          icon: _selectedIconKey.iconData,
                          size: 56,
                        ),
                        Positioned(
                          top: -12,
                          right: -12,
                          child: AppPressable(
                            minWidth: 48,
                            minHeight: 48,
                            borderRadius: AppRadius.fullAll,
                            onTap: () => setState(() => _hasIconPreview = false),
                            child: Center(
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: const BoxDecoration(
                                  color: AppColors.ink,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Flexible(
                      child: Text(
                        _pickedIconName ?? 'ikon-kategori.png',
                        style: AppTypography.monoSm(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
        ),
        if (_apiError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _apiError!,
            style: AppTypography.caption(color: AppColors.statusDitolakText),
          ),
        ],
        const SizedBox(height: AppSpacing.base),
        AppPrimaryButton(
          label: 'Simpan kategori',
          loading: _saving,
          onPressed: _handleSave,
        ),
        if (_isEdit) ...[
          const SizedBox(height: AppSpacing.sm),
          AppOutlinedButton(
            label: 'Hapus kategori',
            foregroundColor: AppColors.statusDitolakText,
            borderColor: AppColors.statusDitolakText,
            pressedBackgroundColor: AppColors.statusDitolakBg,
            minHeight: 48,
            onPressed: _saving ? null : _handleDelete,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kategori tidak dapat dihapus jika masih memiliki layanan aktif.',
            textAlign: TextAlign.center,
            style: AppTypography.monoSm(),
          ),
        ],
      ],
    );
  }
}

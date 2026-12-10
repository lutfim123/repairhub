import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/motion/app_sheet.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/photo_picker_helper.dart';
import '../../core/widgets/api_server_sheet.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/customer_avatar.dart';
import '../../core/widgets/offline_banner.dart';
import '../../state/repairhub_store.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  Future<void> _openEditProfileSheet(BuildContext context) async {
    final user = store.currentUser;
    final nameCtrl = TextEditingController(text: user.name);
    final emailCtrl = TextEditingController(text: user.email);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final addressCtrl = TextEditingController(text: user.address ?? '');

    String? nameErr;
    String? emailErr;
    String? apiErr;
    bool saving = false;
    bool hasNewAvatarPreview = false;
    PickedPhotoData? pickedAvatar;

    await showAppSheet<void>(
      context: context,
      title: 'Ubah profil',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPressable(
                  minHeight: 48,
                  borderRadius: AppRadius.buttonAll,
                  onTap: () async {
                    if (!store.useApi) {
                      setSheetState(
                        () => hasNewAvatarPreview = !hasNewAvatarPreview,
                      );
                      return;
                    }
                    try {
                      final picked = await PhotoPickerHelper.pickFromSource(
                        ImageSource.gallery,
                      );
                      if (picked == null || !ctx.mounted) return;
                      setSheetState(() {
                        pickedAvatar = picked;
                        hasNewAvatarPreview = true;
                      });
                    } catch (_) {
                      setSheetState(
                        () => apiErr = 'Tidak dapat membuka galeri perangkat.',
                      );
                    }
                  },
                  child: Row(
                    children: [
                      SwapSwitcher(
                        child: Container(
                          key: ValueKey<bool>(hasNewAvatarPreview),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: hasNewAvatarPreview
                                ? AppColors.accent
                                : AppColors.tintTeal,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            hasNewAvatarPreview
                                ? Icons.check_rounded
                                : Icons.photo_camera_rounded,
                            size: 20,
                            color: hasNewAvatarPreview
                                ? AppColors.onAccent
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        hasNewAvatarPreview
                            ? 'Foto baru siap diunggah'
                            : 'Ganti foto profil',
                        style:
                            AppTypography.bodySemibold(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Nama lengkap',
                  controller: nameCtrl,
                  fillColor: AppColors.paper,
                  errorText: nameErr,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Email',
                  controller: emailCtrl,
                  fillColor: AppColors.paper,
                  keyboardType: TextInputType.emailAddress,
                  errorText: emailErr,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'No. HP',
                  controller: phoneCtrl,
                  fillColor: AppColors.paper,
                  mono: true,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Alamat',
                  controller: addressCtrl,
                  fillColor: AppColors.paper,
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                ),
                if (apiErr != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    apiErr!,
                    style: AppTypography.caption(
                      color: AppColors.statusDitolakText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.base),
                AppPrimaryButton(
                  label: 'Simpan perubahan',
                  loading: saving,
                  onPressed: () async {
                    final n = nameCtrl.text.trim();
                    final e = emailCtrl.text.trim();
                    if (n.isEmpty || e.isEmpty || !e.contains('@')) {
                      setSheetState(() {
                        nameErr = n.isEmpty ? 'Nama lengkap wajib diisi.' : null;
                        emailErr = (e.isEmpty || !e.contains('@'))
                            ? 'Masukkan alamat email yang valid.'
                            : null;
                      });
                      return;
                    }
                    setSheetState(() {
                      saving = true;
                      apiErr = null;
                    });
                    final err = await store.updateProfile(
                      name: n,
                      email: e,
                      phone: phoneCtrl.text,
                      address: addressCtrl.text,
                      avatarBytes: pickedAvatar?.bytes,
                      avatarFilename: pickedAvatar?.filename,
                    );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() {
                        saving = false;
                        apiErr = err;
                      });
                      return;
                    }
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    addressCtrl.dispose();
  }

  Future<void> _openChangePasswordSheet(BuildContext context) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    String? currentErr;
    String? newErr;
    String? confirmErr;
    String? apiErr;
    bool saving = false;

    final bool? updated = await showAppSheet<bool>(
      context: context,
      title: 'Ubah kata sandi',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Kata sandi saat ini',
                  controller: currentCtrl,
                  hintText: 'Masukkan kata sandi saat ini',
                  isPassword: true,
                  fillColor: AppColors.paper,
                  errorText: currentErr,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Kata sandi baru',
                  controller: newCtrl,
                  hintText: 'Masukkan kata sandi baru',
                  helperText: 'Minimal 8 karakter',
                  isPassword: true,
                  fillColor: AppColors.paper,
                  errorText: newErr,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Konfirmasi kata sandi baru',
                  controller: confirmCtrl,
                  hintText: 'Ulangi kata sandi baru',
                  isPassword: true,
                  fillColor: AppColors.paper,
                  errorText: confirmErr,
                  textInputAction: TextInputAction.done,
                ),
                if (apiErr != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    apiErr!,
                    style: AppTypography.caption(
                      color: AppColors.statusDitolakText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.base),
                AppPrimaryButton(
                  label: 'Simpan kata sandi',
                  loading: saving,
                  onPressed: () async {
                    final cur = currentCtrl.text;
                    final nw = newCtrl.text;
                    final cf = confirmCtrl.text;
                    if (cur.isEmpty || nw.length < 8 || cf != nw) {
                      setSheetState(() {
                        currentErr = cur.isEmpty
                            ? 'Kata sandi saat ini wajib diisi.'
                            : null;
                        newErr = nw.length < 8
                            ? 'Kata sandi baru minimal 8 karakter.'
                            : null;
                        confirmErr = cf != nw
                            ? 'Konfirmasi kata sandi tidak cocok.'
                            : null;
                      });
                      return;
                    }
                    setSheetState(() {
                      saving = true;
                      apiErr = null;
                    });
                    final err = await store.changePassword(
                      currentPassword: cur,
                      newPassword: nw,
                      confirmPassword: cf,
                    );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() {
                        saving = false;
                        apiErr = err;
                      });
                      return;
                    }
                    Navigator.of(sheetContext).pop(true);
                  },
                ),
              ],
            );
          },
        );
      },
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();

    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata sandi berhasil diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        final user = store.currentUser;
        final String phoneText =
            (user.phone == null || user.phone!.trim().isEmpty)
                ? 'Belum diisi'
                : user.phone!;
        final String addressText =
            (user.address == null || user.address!.trim().isEmpty)
                ? 'Belum diisi'
                : user.address!;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Profil', style: AppTypography.display()),
                const SizedBox(height: AppSpacing.md),
                OfflineConnectionBanner(store: store),
                const SizedBox(height: AppSpacing.sm),

                // Avatar + Name + Role Pill + Email
                Row(
                  children: [
                    SizedBox(
                      width: 88,
                      height: 88,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CustomerAvatar(
                            initials: user.initials,
                            avatarUrl: user.avatarUrl,
                            size: 88,
                            useAccent: true,
                          ),
                          Positioned(
                            right: -6,
                            bottom: -6,
                            child: Semantics(
                              button: true,
                              label: 'Ganti foto profil',
                              child: AppPressable(
                                minWidth: 48,
                                minHeight: 48,
                                borderRadius: AppRadius.fullAll,
                                onTap: () => _openEditProfileSheet(context),
                                child: Center(
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.paper,
                                        width: 2,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.photo_camera_rounded,
                                      size: 16,
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.base),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: AppTypography.title()),
                          const SizedBox(height: AppSpacing.xs),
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
                              user.role.label.toUpperCase(),
                              style: AppTypography.label(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            user.email,
                            style:
                                AppTypography.body(color: AppColors.mutedInk),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Info as ListTile rows (hairline top/bottom + divider)
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.hairline, width: 1),
                      bottom: BorderSide(color: AppColors.hairline, width: 1),
                    ),
                  ),
                  child: Column(
                    children: [
                      _ProfileInfoRow(
                        label: 'NO. HP',
                        value: phoneText,
                        mono: user.phone != null && user.phone!.isNotEmpty,
                        onTap: () => _openEditProfileSheet(context),
                      ),
                      const Divider(height: 1),
                      _ProfileInfoRow(
                        label: 'ALAMAT',
                        value: addressText,
                        onTap: () => _openEditProfileSheet(context),
                      ),
                      const Divider(height: 1),
                      _ProfileInfoRow(
                        label: 'SERVER REST API',
                        value: store.apiBaseUrl,
                        mono: true,
                        onTap: () => showApiServerSheet(context, store),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                AppPrimaryButton(
                  label: 'Ubah profil',
                  onPressed: () => _openEditProfileSheet(context),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppOutlinedButton(
                  label: 'Ubah kata sandi',
                  onPressed: () => _openChangePasswordSheet(context),
                ),
                const SizedBox(height: AppSpacing.lg),

                Align(
                  alignment: Alignment.centerLeft,
                  child: AppPressable(
                    minHeight: 48,
                    borderRadius: AppRadius.buttonAll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    onTap: store.logout,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          size: 22,
                          color: AppColors.statusDitolakText,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Keluar',
                          style: AppTypography.bodySemibold(
                            color: AppColors.statusDitolakText,
                          ),
                        ),
                      ],
                    ),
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

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.mono = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      minHeight: 56,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.base),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.label(color: AppColors.mutedInk),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: mono
                      ? AppTypography.mono(color: AppColors.ink)
                      : AppTypography.body(color: AppColors.ink),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const Icon(
            Icons.edit_rounded,
            size: 20,
            color: AppColors.mutedInk,
          ),
        ],
      ),
    );
  }
}

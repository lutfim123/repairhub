import 'package:flutter/material.dart';

import '../../core/motion/app_motion.dart';
import '../../core/motion/slip_visibility.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/api_server_sheet.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_segmented_bar.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../core/widgets/repairhub_wordmark.dart';
import '../../state/repairhub_store.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _modeIndex = 0; // 0 = Masuk, 1 = Daftar
  bool _submitting = false;

  // Controllers and focus nodes live in State and are never recreated on mode switch.
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _addressFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  final ScrollController _scrollController = ScrollController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _submitError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    _nameError = null;
    _emailError = null;
    _passwordError = null;
    _confirmError = null;
    _submitError = null;
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    final bool isRegister = _modeIndex == 1;
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final String confirm = _confirmPasswordController.text;

    String? nameErr;
    String? emailErr;
    String? passErr;
    String? confirmErr;

    if (isRegister && name.isEmpty) {
      nameErr = 'Nama lengkap wajib diisi.';
    }
    if (email.isEmpty || !email.contains('@')) {
      emailErr = 'Masukkan alamat email yang valid.';
    }
    if (isRegister) {
      if (password.length < 8) {
        passErr = 'Kata sandi minimal 8 karakter.';
      }
      if (confirm != password) {
        confirmErr = 'Konfirmasi kata sandi tidak cocok.';
      }
    } else if (password.isEmpty) {
      passErr = 'Kata sandi wajib diisi.';
    }

    if (nameErr != null ||
        emailErr != null ||
        passErr != null ||
        confirmErr != null) {
      setState(() {
        _nameError = nameErr;
        _emailError = emailErr;
        _passwordError = passErr;
        _confirmError = confirmErr;
        _submitError = null;
      });
      if (nameErr != null) {
        _nameFocus.requestFocus();
      } else if (emailErr != null) {
        _emailFocus.requestFocus();
      } else if (passErr != null) {
        _passwordFocus.requestFocus();
      } else {
        _confirmFocus.requestFocus();
      }
      return;
    }

    setState(() {
      _clearErrors();
      _submitting = true;
    });

    final String? err;
    if (isRegister) {
      err = await widget.store.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: confirm,
        phone: _phoneController.text,
        address: _addressController.text,
      );
    } else {
      err = await widget.store.login(
        email: email,
        password: password,
      );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _submitError = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRegister = _modeIndex == 1;
    final motion = AppMotion.of(context);

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.lg * 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Upper half: Wordmark, Headline, Subline, and static 4-icon motif
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const RepairHubWordmark(),
                            AppSquareIconButton(
                              icon: Icons.dns_rounded,
                              semanticLabel: 'Atur Server API',
                              onTap: () =>
                                  showApiServerSheet(context, widget.store),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Text(
                              'Servis elektronik, ',
                              style: AppTypography.display(),
                            ),
                            const LimeHighlightSpan(text: 'progresnya kelihatan.'),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Pesan servis, pantau tiap tahapnya dari HP.',
                          style: AppTypography.body(color: AppColors.mutedInk),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Semantics(
                          label:
                              'Kategori perangkat yang dilayani: Smartphone, Laptop, Televisi, AC',
                          child: const Row(
                            children: [
                              CategoryIconTile(
                                icon: Icons.smartphone_rounded,
                                showBorder: true,
                              ),
                              SizedBox(width: AppSpacing.md),
                              CategoryIconTile(
                                icon: Icons.laptop_mac_rounded,
                                showBorder: true,
                              ),
                              SizedBox(width: AppSpacing.md),
                              CategoryIconTile(
                                icon: Icons.tv_rounded,
                                showBorder: true,
                              ),
                              SizedBox(width: AppSpacing.md),
                              CategoryIconTile(
                                icon: Icons.ac_unit_rounded,
                                showBorder: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    // Lower half (thumb zone): SegmentedButton + Outlined Fields + Primary CTA
                    AnimatedPadding(
                      duration: motion.stateChange,
                      curve: motion.stateChangeCurve,
                      padding: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSegmentedBar(
                            labels: const ['Masuk', 'Daftar'],
                            selectedIndex: _modeIndex,
                            onChanged: (idx) {
                              setState(() {
                                _modeIndex = idx;
                                _clearErrors();
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.base),
                          SlipVisibility(
                            visible: isRegister,
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.md),
                              child: AppTextField(
                                label: 'Nama lengkap',
                                controller: _nameController,
                                focusNode: _nameFocus,
                                hintText: 'Rina Kartika',
                                errorText: _nameError,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) {
                                  if (_nameError != null) {
                                    setState(() => _nameError = null);
                                  }
                                },
                              ),
                            ),
                          ),
                          AppTextField(
                            label: 'Email',
                            controller: _emailController,
                            focusNode: _emailFocus,
                            hintText: isRegister
                                ? 'rina.kartika@email.id'
                                : 'rina.kartika@email.id / admin@repairhub.id',
                            errorText: _emailError,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              if (_emailError != null) {
                                setState(() => _emailError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SlipVisibility(
                            visible: isRegister,
                            child: Column(
                              children: [
                                AppTextField(
                                  label: 'No. HP (opsional)',
                                  controller: _phoneController,
                                  focusNode: _phoneFocus,
                                  hintText: '0812-3456-7890',
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                AppTextField(
                                  label: 'Alamat (opsional)',
                                  controller: _addressController,
                                  focusNode: _addressFocus,
                                  hintText: 'Jl. Merdeka No. 12, Bandung',
                                  maxLines: 2,
                                  textInputAction: TextInputAction.next,
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                            ),
                          ),
                          AppTextField(
                            label: 'Kata sandi',
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            hintText: 'Masukkan kata sandi',
                            helperText:
                                isRegister ? 'Minimal 8 karakter' : null,
                            errorText: _passwordError,
                            isPassword: true,
                            textInputAction: isRegister
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onSubmitted: (_) {
                              if (!isRegister) _handleSubmit();
                            },
                            onChanged: (_) {
                              if (_passwordError != null) {
                                setState(() => _passwordError = null);
                              }
                            },
                          ),
                          SlipVisibility(
                            visible: isRegister,
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(top: AppSpacing.md),
                              child: AppTextField(
                                label: 'Konfirmasi kata sandi',
                                controller: _confirmPasswordController,
                                focusNode: _confirmFocus,
                                hintText: 'Ulangi kata sandi',
                                errorText: _confirmError,
                                isPassword: true,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _handleSubmit(),
                                onChanged: (_) {
                                  if (_confirmError != null) {
                                    setState(() => _confirmError = null);
                                  }
                                },
                              ),
                            ),
                          ),
                          SlipVisibility(
                            visible: _submitError != null,
                            maintainState: false,
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(top: AppSpacing.md),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.statusDitolakBg,
                                  borderRadius: AppRadius.buttonAll,
                                  border: Border.all(
                                    color: AppColors.statusDitolakText,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      size: 20,
                                      color: AppColors.statusDitolakText,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _submitError ?? '',
                                        style: AppTypography.caption(
                                          color: AppColors.statusDitolakText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                          AppPrimaryButton(
                            label: isRegister ? 'Daftar' : 'Masuk',
                            loading: _submitting,
                            onPressed: _handleSubmit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

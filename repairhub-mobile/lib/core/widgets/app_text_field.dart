import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import '../motion/pressable.dart';
import '../motion/slip_visibility.dart';
import '../motion/swap_switcher.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Outlined text field following RepairHub rules:
/// - Uppercase 12px label above field
/// - 1px hairline border transitioning to red on error (120 ms, no shake)
/// - Error message opens below field via `SlipVisibility` (160 ms)
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.helperText,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLines = 1,
    this.isPassword = false,
    this.prefixIcon,
    this.fillColor = AppColors.surface,
    this.mono = false,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final bool isPassword;
  final IconData? prefixIcon;
  final Color fillColor;
  final bool mono;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscure = true;
  late FocusNode _internalFocusNode;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode != null) {
      _internalFocusNode = widget.focusNode!;
    } else {
      _internalFocusNode = FocusNode();
      _ownsFocusNode = true;
    }
    _internalFocusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _internalFocusNode.removeListener(_onFocusChanged);
      if (_ownsFocusNode) {
        _internalFocusNode.dispose();
      }
      if (widget.focusNode != null) {
        _internalFocusNode = widget.focusNode!;
        _ownsFocusNode = false;
      } else {
        _internalFocusNode = FocusNode();
        _ownsFocusNode = true;
      }
      _internalFocusNode.addListener(_onFocusChanged);
    }
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _internalFocusNode.removeListener(_onFocusChanged);
    if (_ownsFocusNode) {
      _internalFocusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final bool hasError =
        widget.errorText != null && widget.errorText!.trim().isNotEmpty;
    final Color borderColor = hasError
        ? AppColors.statusDitolakText
        : (_internalFocusNode.hasFocus ? AppColors.primary : AppColors.hairline);
    final double borderWidth =
        (hasError || _internalFocusNode.hasFocus) ? 1.5 : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(
            widget.label.toUpperCase(),
            style: AppTypography.label(color: AppColors.mutedInk),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        AnimatedContainer(
          duration: motion.stateChange,
          curve: motion.stateChangeCurve,
          decoration: BoxDecoration(
            color: widget.fillColor,
            borderRadius: AppRadius.buttonAll,
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: Row(
            crossAxisAlignment: widget.maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.prefixIcon != null)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.base),
                  child: Icon(
                    widget.prefixIcon,
                    size: 22,
                    color: AppColors.mutedInk,
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _internalFocusNode,
                  obscureText: widget.isPassword && _obscure,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  inputFormatters: widget.inputFormatters,
                  maxLines: widget.isPassword ? 1 : widget.maxLines,
                  style: widget.mono
                      ? AppTypography.mono(color: AppColors.ink)
                      : AppTypography.body(color: AppColors.ink),
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: AppTypography.body(color: AppColors.mutedInk),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isDense: false,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: widget.prefixIcon != null
                          ? AppSpacing.sm
                          : AppSpacing.base,
                      vertical: AppSpacing.base,
                    ),
                  ),
                ),
              ),
              if (widget.isPassword)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: Semantics(
                    button: true,
                    label: _obscure
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    child: AppPressable(
                      minWidth: 48,
                      minHeight: 48,
                      borderRadius: AppRadius.mdAll,
                      onTap: () => setState(() => _obscure = !_obscure),
                      child: Center(
                        child: SwapSwitcher(
                          child: Icon(
                            _obscure
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            key: ValueKey<bool>(_obscure),
                            size: 22,
                            color: AppColors.mutedInk,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.helperText != null && !hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.helperText!,
            style: AppTypography.caption(color: AppColors.mutedInk),
          ),
        ],
        SlipVisibility(
          visible: hasError,
          maintainState: false,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              widget.errorText ?? '',
              style: AppTypography.caption(color: AppColors.statusDitolakText),
            ),
          ),
        ),
      ],
    );
  }
}

/// Outlined search field (52px high) used on Layanan, Servis Saya, and Admin Servis.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.fillColor = AppColors.surface,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: AppRadius.buttonAll,
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: AppSpacing.base),
            child: Icon(
              Icons.search_rounded,
              size: 24,
              color: AppColors.mutedInk,
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppTypography.body(color: AppColors.ink),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: AppTypography.body(color: AppColors.mutedInk),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.base,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

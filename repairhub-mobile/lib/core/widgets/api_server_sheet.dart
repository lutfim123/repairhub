import 'package:flutter/material.dart';

import '../../state/repairhub_store.dart';
import '../motion/app_sheet.dart';
import '../network/api_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_buttons.dart';
import 'app_text_field.dart';

Future<void> showApiServerSheet(
  BuildContext context,
  RepairHubStore store,
) async {
  final urlCtrl = TextEditingController(text: store.apiBaseUrl);
  String? errorMsg;
  String? successMsg;
  bool testing = false;

  await showAppSheet<void>(
    context: context,
    title: 'Atur Server API',
    builder: (BuildContext sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Base URL REST API',
                controller: urlCtrl,
                hintText: 'https://nama-app.koyeb.app/api',
                helperText:
                    'Cloud: https://...koyeb.app/api · Wi-Fi: http://192.168.x.x:8000/api',
                mono: true,
                fillColor: AppColors.paper,
                errorText: errorMsg,
                keyboardType: TextInputType.url,
                onChanged: (_) {
                  if (errorMsg != null || successMsg != null) {
                    setSheetState(() {
                      errorMsg = null;
                      successMsg = null;
                    });
                  }
                },
              ),
              if (successMsg != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.tintTeal,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Text(
                    successMsg!,
                    style: AppTypography.caption(color: AppColors.primary),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.base),
              Row(
                children: [
                  Expanded(
                    child: AppOutlinedButton(
                      label: 'Reset default',
                      onPressed: testing
                          ? null
                          : () {
                              urlCtrl.text = ApiConfig.defaultBaseUrl;
                              setSheetState(() {
                                errorMsg = null;
                                successMsg = null;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppPrimaryButton(
                      label: 'Simpan & uji',
                      loading: testing,
                      onPressed: () async {
                        final raw = urlCtrl.text.trim();
                        if (raw.isEmpty) {
                          setSheetState(
                            () => errorMsg = 'Masukkan alamat Base URL API.',
                          );
                          return;
                        }
                        setSheetState(() {
                          testing = true;
                          errorMsg = null;
                          successMsg = null;
                        });
                        final err = await store.updateApiBaseUrl(raw);
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setSheetState(() {
                            testing = false;
                            errorMsg = err;
                          });
                        } else {
                          setSheetState(() {
                            testing = false;
                            urlCtrl.text = store.apiBaseUrl;
                            successMsg =
                                'Terhubung ke ${store.apiBaseUrl}';
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );

  urlCtrl.dispose();
}

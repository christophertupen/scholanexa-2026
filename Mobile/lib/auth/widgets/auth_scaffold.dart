import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Kerangka halaman autentikasi bergaya mockup coral pastel.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.showBack = true,
    this.header,
    this.centerHeader = false,
    this.inlineTitle = false,
    this.topSpacing = 0,
    this.footer,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final bool showBack;
  final Widget? header;
  final bool centerHeader;
  final bool inlineTitle;
  final double topSpacing;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final textAlign = centerHeader ? TextAlign.center : TextAlign.start;
    final crossAxisAlignment =
        centerHeader ? CrossAxisAlignment.center : CrossAxisAlignment.stretch;

    final base = Theme.of(context);
    final authTheme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.authCoral,
        primaryContainer: AppColors.authCoralSoft,
        onPrimaryContainer: AppColors.authCoralDark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: (base.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.authCoral.withOpacity(0.4);
            }
            return AppColors.authCoral;
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: (base.textButtonTheme.style ?? const ButtonStyle()).copyWith(
          foregroundColor: const WidgetStatePropertyAll(AppColors.authCoral),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.authCoral, width: 1.6),
        ),
      ),
      textSelectionTheme: base.textSelectionTheme.copyWith(
        cursorColor: AppColors.authCoral,
        selectionColor: AppColors.authCoralSoft,
        selectionHandleColor: AppColors.authCoral,
      ),
    );

    return Theme(
      data: authTheme,
      child: Scaffold(
        backgroundColor: AppColors.authBackground,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: crossAxisAlignment,
                  children: [
                    if (topSpacing > 0) SizedBox(height: topSpacing),
                    if (inlineTitle)
                      Row(
                        children: [
                          if (showBack) _BackButton(onBack: onBack),
                          if (showBack) const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(fontSize: 27),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      if (showBack)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _BackButton(onBack: onBack),
                        ),
                      if (showBack) const SizedBox(height: AppSpacing.xl),
                      if (header != null) ...[
                        if (centerHeader) Center(child: header!) else header!,
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      Text(
                        title,
                        textAlign: textAlign,
                        style: Theme.of(context)
                            .textTheme
                            .displaySmall
                            ?.copyWith(fontSize: 28),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          subtitle!,
                          textAlign: textAlign,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 15,
                                    height: 1.55,
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                      ],
                    ],
                    SizedBox(
                        height: inlineTitle ? AppSpacing.xl : AppSpacing.xxl),
                    child,
                    if (footer != null) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      footer!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onBack ??
            () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/login');
              }
            },
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withOpacity(0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 17,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}

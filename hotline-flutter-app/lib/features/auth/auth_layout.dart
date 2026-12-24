import 'package:flutter/material.dart';

import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../splash/hotline_mark.dart';

/// White auth canvas. A branded panel appears only on wide screens.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    required this.child,
    this.showBrandPanel = false,
    super.key,
  });

  final Widget child;
  final bool showBrandPanel;

  @override
  Widget build(BuildContext context) {
    return HotlineStatusBar(
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  showBrandPanel &&
                  constraints.maxWidth >= AppBreakpoints.desktop;
              final form = Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: child,
                ),
              );
              if (!wide) return form;
              return Row(
                children: [
                  const Expanded(child: _BrandPanel()),
                  Expanded(child: form),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColors.primarySoft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/images/gigkaro_logo.png',
              height: 48,
              fit: BoxFit.contain,
              semanticLabel: 'GigKaro',
            ),
            const SizedBox(height: 28),
            Text(
              'Every call moves hiring forward.',
              style: text.headlineMedium?.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            Text(
              'A focused workspace for recruiter calls, callbacks, and follow-ups.',
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthScroll extends StatelessWidget {
  const AuthScroll({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
            child: child,
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import 'demo_session.dart';
import 'hotline_mark.dart';
import 'splash_destination.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  AnimationController? _fade;
  var _configured = false;
  var _left = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final fade = AnimationController(
      vsync: this,
      duration: reduced ? Duration.zero : const Duration(milliseconds: 320),
    );
    _fade = fade;
    fade.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _boot(fade);
    });
  }

  @override
  void dispose() {
    _fade?.dispose();
    super.dispose();
  }

  Future<void> _boot(AnimationController fade) async {
    await ref.read(demoSessionProvider.notifier).initialize();
    if (!mounted) return;
    if (!fade.isCompleted) await fade.forward();
    _leave();
  }

  Future<void> _retry() async {
    final fade = _fade;
    if (fade == null) return;
    await ref.read(demoSessionProvider.notifier).initialize();
    if (!mounted) return;
    _leave();
  }

  void _leave() {
    if (!mounted || _left) return;
    final router = GoRouter.maybeOf(context);
    if (router == null || router.state.uri.path != AppRoutes.splash) return;
    final destination = splashDestinationFor(ref.read(demoSessionProvider));
    if (destination == null) return;
    _left = true;
    context.go(destination.location);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(demoSessionProvider);
    final text = Theme.of(context).textTheme;
    final failed = session.phase == DemoSessionPhase.failed;
    final fade = _fade;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: hotlineOverlay.copyWith(
        systemNavigationBarColor: AppColors.primarySoft,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primarySoft,
        body: Stack(
          children: [
            const _SplashWash(),
            SafeArea(
              child: FadeTransition(
                opacity: fade ?? const AlwaysStoppedAnimation(1),
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(32, 24, 32, 20),
                        child: Column(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const _SplashLogo(),
                                  const SizedBox(height: 28),
                                  Text(
                                    'GigKaro Recruit',
                                    textAlign: TextAlign.center,
                                    style: text.headlineMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Recruiter Calling & Productivity',
                                    textAlign: TextAlign.center,
                                    style: text.bodyLarge?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (failed)
                              _SplashError(
                                message:
                                    session.errorMessage ??
                                    'The sample workspace did not finish loading.',
                                onRetry: _retry,
                              )
                            else
                              const Padding(
                                padding: EdgeInsets.only(bottom: 28),
                                child: _SplashProgress(),
                              ),
                            Text('By GigKaro', style: text.bodySmall),
                          ],
                        ),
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
  }
}

class _SplashWash extends StatelessWidget {
  const _SplashWash();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _SplashBlob(size: 240, color: Color(0x33EC6E51)),
          ),
          Positioned(
            bottom: -120,
            left: -80,
            child: _SplashBlob(size: 280, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _SplashBlob extends StatelessWidget {
  const _SplashBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24EC6E51),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: 22),
        child: Image(
          image: AssetImage('assets/images/gigkaro_logo.png'),
          width: 220,
          fit: BoxFit.contain,
          semanticLabel: 'GigKaro',
        ),
      ),
    );
  }
}

class _SplashProgress extends StatelessWidget {
  const _SplashProgress();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading GigKaro Recruit',
      child: SizedBox(
        width: 28,
        height: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _SplashError extends StatelessWidget {
  const _SplashError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('splash-retry'),
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

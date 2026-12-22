import '../../core/navigation/app_destination.dart';
import 'demo_session.dart';

enum SplashTarget { home, login }

/// Where the splash screen goes once local demo state is ready.
class SplashDestination {
  const SplashDestination({required this.target, required this.offline});

  final SplashTarget target;
  final bool offline;

  String get location =>
      target == SplashTarget.home ? AppRoutes.home : AppRoutes.login;

  bool get explainsOffline => target == SplashTarget.login && offline;
}

/// Session ready and signed in opens Home, including an offline sample
/// workspace. No session opens Login, with an offline note when needed.
SplashDestination? splashDestinationFor(DemoSession session) {
  if (session.phase != DemoSessionPhase.ready) return null;
  if (session.signedIn) {
    return SplashDestination(
      target: SplashTarget.home,
      offline: session.offline,
    );
  }
  return SplashDestination(
    target: SplashTarget.login,
    offline: session.offline,
  );
}

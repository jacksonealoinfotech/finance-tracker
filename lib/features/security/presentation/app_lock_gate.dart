import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/lock_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Covers the whole app with the lock screen while it is locked. The pages
/// below stay as they were, including a half-filled form.
class AppLockGate extends StatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  late final AppLockCubit _lock = context.read<AppLockCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Not `inactive`: that is also an incoming call or the fingerprint prompt.
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _lock.onHidden();
      case AppLifecycleState.resumed:
        _lock.onResumed();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  /// Going back leaves a locked app. It must not close the page below. The
  /// router is asked after this, because it starts listening later.
  @override
  Future<bool> didPopRoute() async {
    if (!_lock.state.isLocked) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = context.select(
      (AppLockCubit cubit) => cubit.state.isLocked,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: isLocked,
          child: ExcludeFocus(excluding: isLocked, child: widget.child),
        ),
        if (isLocked) const _LockLayer(),
      ],
    );
  }
}

/// Its own navigator and messages, because it is above those of the app.
class _LockLayer extends StatelessWidget {
  const _LockLayer();

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      // Going back is still decided by the pages below.
      onNotification: (_) => true,
      child: HeroControllerScope.none(
        child: ScaffoldMessenger(
          child: Navigator(
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => const LockScreen()),
          ),
        ),
      ),
    );
  }
}

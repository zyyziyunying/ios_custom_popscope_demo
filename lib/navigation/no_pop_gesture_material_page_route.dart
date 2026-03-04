import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";

const double _kPreviousPageParallaxFactor = 0.08;
const double _kPreviousPageDimOpacity = 0.08;

/// A route for custom Flutter back-swipe experiments on iOS.
///
/// Key choices:
/// - `popGestureEnabled` is always false to disable the native iOS swipe-back.
/// - `opaque` is false so dragging the current page can reveal the previous one.
/// - iOS transition uses coordinated primary/secondary route animations.
class NoPopGestureMaterialPageRoute<T> extends PageRoute<T> {
  NoPopGestureMaterialPageRoute({
    required this.builder,
    super.settings,
    this.transitionDurationValue = const Duration(milliseconds: 300),
  });

  final WidgetBuilder builder;
  final Duration transitionDurationValue;

  bool _isUserDragGestureInProgress = false;

  double get backSwipeProgress {
    final animationController = controller;
    if (animationController == null) {
      return 0;
    }

    return (1.0 - animationController.value).clamp(0.0, 1.0);
  }

  bool startUserDragBackGesture() {
    final animationController = controller;
    if (animationController == null || !isCurrent || !isActive) {
      return false;
    }

    animationController.stop();

    if (_isUserDragGestureInProgress) {
      return true;
    }

    _isUserDragGestureInProgress = true;
    changedInternalState();
    return true;
  }

  void updateUserDragBackGesture(double deltaProgress) {
    final animationController = controller;
    if (!_isUserDragGestureInProgress || animationController == null) {
      return;
    }

    final nextValue = (animationController.value - deltaProgress).clamp(
      0.0,
      1.0,
    );
    animationController.value = nextValue;
  }

  Future<void> cancelUserDragBackGesture({
    Duration duration = const Duration(milliseconds: 220),
    Curve curve = Curves.easeOutCubic,
  }) async {
    final animationController = controller;
    if (animationController == null) {
      _endUserDragGestureState();
      return;
    }

    try {
      await animationController.animateTo(
        1.0,
        duration: duration,
        curve: curve,
      );
    } finally {
      _endUserDragGestureState();
    }
  }

  void finishUserDragBackGesture() {
    _endUserDragGestureState();
  }

  void _endUserDragGestureState() {
    if (!_isUserDragGestureInProgress) {
      return;
    }

    _isUserDragGestureInProgress = false;
    if (isActive) {
      changedInternalState();
    }
  }

  @override
  Duration get transitionDuration => transitionDurationValue;

  @override
  Duration get reverseTransitionDuration => transitionDurationValue;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get popGestureEnabled => false;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _buildPreviousRouteTransition;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return CupertinoPageTransition(
        primaryRouteAnimation: animation,
        secondaryRouteAnimation: secondaryAnimation,
        linearTransition: _isUserDragGestureInProgress,
        child: child,
      );
    }

    return FadeTransition(opacity: animation, child: child);
  }

  static Widget? _buildPreviousRouteTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) {
    if (child == null) {
      return null;
    }

    final platform = Theme.of(context).platform;
    final isApplePlatform =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    if (!isApplePlatform) {
      return child;
    }

    return AnimatedBuilder(
      animation: secondaryAnimation,
      child: child,
      builder: (context, transitionChild) {
        final rawValue = secondaryAnimation.value.clamp(0.0, 1.0);
        final progress = Curves.linearToEaseOut.transform(rawValue);

        return FractionalTranslation(
          translation: Offset(-_kPreviousPageParallaxFactor * progress, 0),
          child: Stack(
            fit: StackFit.expand,
            children: [
              transitionChild ?? const SizedBox.shrink(),
              IgnorePointer(
                child: Opacity(
                  opacity: _kPreviousPageDimOpacity * progress,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

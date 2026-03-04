import "dart:async";

import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

import "../navigation/no_pop_gesture_material_page_route.dart";

@visibleForTesting
const ValueKey<String> iosEdgeSwipeHotZoneKey = ValueKey<String>(
  "ios_edge_swipe_hot_zone",
);

@visibleForTesting
const ValueKey<String> iosEdgeSwipeBlockerKey = ValueKey<String>(
  "ios_edge_swipe_blocker",
);

/// Intercepts back actions and adds a Flutter-driven left-edge swipe on iOS.
class IosEdgeSwipeBackScope extends StatefulWidget {
  const IosEdgeSwipeBackScope({
    super.key,
    required this.child,
    required this.canPop,
    required this.onPopRequested,
    this.edgeWidth = 24,
    this.distanceThreshold = 80,
    this.velocityThreshold = 900,
    this.completeProgressThreshold = 0.35,
  });

  final Widget child;
  final bool canPop;
  final VoidCallback onPopRequested;

  /// Width of the edge hit area in logical pixels.
  final double edgeWidth;

  /// Drag distance threshold in logical pixels.
  final double distanceThreshold;

  /// Horizontal velocity threshold in pixels/second.
  final double velocityThreshold;

  /// Pop completion threshold in [0, 1], based on dragged page progress.
  final double completeProgressThreshold;

  @override
  State<IosEdgeSwipeBackScope> createState() => _IosEdgeSwipeBackScopeState();
}

class _IosEdgeSwipeBackScopeState extends State<IosEdgeSwipeBackScope> {
  double _dragDistance = 0;
  double _pageWidth = 1;
  bool _isGestureSessionActive = false;
  bool _isRouteDrivenGesture = false;
  bool _isSettling = false;

  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  double get _progress => (_dragDistance / _pageWidth).clamp(0.0, 1.0);

  NoPopGestureMaterialPageRoute<dynamic>? get _currentRoute {
    final route = ModalRoute.of(context);
    if (route is NoPopGestureMaterialPageRoute<dynamic>) {
      return route;
    }

    return null;
  }

  Duration _resolveReboundDuration(double velocity) {
    final velocityFactor = (velocity.abs() / widget.velocityThreshold).clamp(
      0.0,
      2.0,
    );
    final progressFactor = _progress.clamp(0.0, 1.0);

    final milliseconds = (220 - (40 * progressFactor) - (45 * velocityFactor))
        .round()
        .clamp(120, 220);

    return Duration(milliseconds: milliseconds);
  }

  void _onDragStart(DragStartDetails details) {
    if (_isSettling) {
      return;
    }

    final route = _currentRoute;
    final canUseRouteDriver = route?.startUserDragBackGesture() ?? false;

    if (route != null && !canUseRouteDriver) {
      return;
    }

    setState(() {
      _isGestureSessionActive = true;
      _isRouteDrivenGesture = canUseRouteDriver;
      if (_isRouteDrivenGesture && route != null) {
        _dragDistance = route.backSwipeProgress * _pageWidth;
      }
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_isGestureSessionActive || _isSettling) {
      return;
    }

    final delta = details.delta.dx;
    if (delta <= 0) {
      return;
    }

    if (_isRouteDrivenGesture) {
      _currentRoute?.updateUserDragBackGesture(delta / _pageWidth);
    }

    final nextDistance = (_dragDistance + delta).clamp(0.0, _pageWidth);
    setState(() {
      _dragDistance = nextDistance;
    });
  }

  Future<void> _reboundAfterSwipe(double velocity) async {
    if (_isRouteDrivenGesture) {
      await _currentRoute?.cancelUserDragBackGesture(
        duration: _resolveReboundDuration(velocity),
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _dragDistance = 0;
      _isGestureSessionActive = false;
      _isRouteDrivenGesture = false;
    });
  }

  Future<void> _onDragEnd(DragEndDetails details) async {
    if (!_isGestureSessionActive || _isSettling) {
      return;
    }

    _isSettling = true;

    final velocity = details.primaryVelocity ?? 0;
    final shouldCompleteByDistance = _dragDistance >= widget.distanceThreshold;
    final shouldCompleteByVelocity = velocity >= widget.velocityThreshold;
    final shouldCompleteByProgress =
        _progress >= widget.completeProgressThreshold;

    final shouldComplete =
        shouldCompleteByDistance ||
        shouldCompleteByVelocity ||
        shouldCompleteByProgress;

    try {
      if (!shouldComplete) {
        await _reboundAfterSwipe(velocity);
        return;
      }

      if (!widget.canPop) {
        await _reboundAfterSwipe(velocity);
        widget.onPopRequested();
        return;
      }

      if (_isRouteDrivenGesture) {
        _currentRoute?.finishUserDragBackGesture();
      }

      final didPop = await Navigator.of(context).maybePop();
      if (!didPop && mounted) {
        await _reboundAfterSwipe(velocity);
      }
    } finally {
      _isSettling = false;
    }
  }

  void _onDragCancel() {
    if (_isSettling || !_isGestureSessionActive) {
      return;
    }

    _isSettling = true;
    unawaited(
      _reboundAfterSwipe(0).whenComplete(() {
        _isSettling = false;
      }),
    );
  }

  Widget _buildPageEdgeShadow(bool hasOffset) {
    if (!hasOffset) {
      return const SizedBox.shrink();
    }

    final shadowOpacity = (0.45 * _progress).clamp(0.0, 0.45);

    return Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: shadowOpacity,
          child: Transform.translate(
            offset: Offset(_dragDistance - 18, 0),
            child: const Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 18,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0x00000000), Color(0x44000000)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDragBlocker(bool hasOffset) {
    if (!hasOffset) {
      return const SizedBox.shrink();
    }

    return const Positioned.fill(
      child: AbsorbPointer(
        key: iosEdgeSwipeBlockerKey,
        absorbing: true,
        child: ColoredBox(color: Colors.transparent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _pageWidth = constraints.maxWidth <= 0 ? 1 : constraints.maxWidth;

        final baseContent = PopScope(
          canPop: widget.canPop,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              widget.onPopRequested();
            }
          },
          child: widget.child,
        );

        final hasOffset = _dragDistance > 0.1;
        final useRouteDrivenAnimation = _isRouteDrivenGesture;
        final translatedContent = Transform.translate(
          offset: Offset(_dragDistance, 0),
          child: baseContent,
        );

        if (!_isIos) {
          return hasOffset ? translatedContent : baseContent;
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            useRouteDrivenAnimation
                ? baseContent
                : (hasOffset ? translatedContent : baseContent),
            if (!useRouteDrivenAnimation) _buildPageEdgeShadow(hasOffset),
            _buildDragBlocker(hasOffset),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: widget.edgeWidth,
              child: GestureDetector(
                key: iosEdgeSwipeHotZoneKey,
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onHorizontalDragCancel: _onDragCancel,
              ),
            ),
          ],
        );
      },
    );
  }
}

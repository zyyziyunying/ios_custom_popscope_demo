import "dart:async";
import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

@visibleForTesting
const ValueKey<String> iosEdgeSwipeHotZoneKey = ValueKey<String>(
  "ios_edge_swipe_hot_zone",
);

@visibleForTesting
const ValueKey<String> iosEdgeSwipeBlockerKey = ValueKey<String>(
  "ios_edge_swipe_blocker",
);

@visibleForTesting
const ValueKey<String> iosEdgeSwipeHintKey = ValueKey<String>(
  "ios_edge_swipe_hint",
);

/// Intercepts back actions and adds a blocked-state edge hint on iOS.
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

  /// Reserved for future blocked-state tuning to keep the API stable for now.
  final double completeProgressThreshold;

  @override
  State<IosEdgeSwipeBackScope> createState() => _IosEdgeSwipeBackScopeState();
}

class _IosEdgeSwipeBackScopeState extends State<IosEdgeSwipeBackScope> {
  static const double _kMaxHintExtent = 8;
  static const double _kHintExtentFactor = 0.12;

  double _dragDistance = 0;
  double _hintExtent = 0;
  bool _isGestureSessionActive = false;
  bool _isSettling = false;
  Duration _hintAnimationDuration = Duration.zero;

  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  bool get _useBlockedEdgeHint => _isIos && !widget.canPop;

  Duration _resolveReboundDuration(double velocity) {
    final safeVelocityThreshold = widget.velocityThreshold <= 0
        ? 1.0
        : widget.velocityThreshold;
    final velocityFactor = (velocity.abs() / safeVelocityThreshold).clamp(
      0.0,
      2.0,
    );
    final progressFactor = (_hintExtent / _kMaxHintExtent).clamp(0.0, 1.0);

    final milliseconds = (220 - (40 * progressFactor) - (45 * velocityFactor))
        .round()
        .clamp(120, 220);

    return Duration(milliseconds: milliseconds);
  }

  @override
  void didUpdateWidget(covariant IosEdgeSwipeBackScope oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.canPop != widget.canPop) {
      _resetHintState();
    }
  }

  void _resetHintState({Duration duration = Duration.zero}) {
    if (!mounted) {
      return;
    }

    setState(() {
      _dragDistance = 0;
      _hintExtent = 0;
      _isGestureSessionActive = false;
      _hintAnimationDuration = duration;
    });
  }

  void _onDragStart(DragStartDetails details) {
    if (_isSettling || !_useBlockedEdgeHint) {
      return;
    }

    setState(() {
      _isGestureSessionActive = true;
      _hintAnimationDuration = Duration.zero;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_isGestureSessionActive || _isSettling || !_useBlockedEdgeHint) {
      return;
    }

    final nextDistance = math.max(0.0, _dragDistance + details.delta.dx);
    final nextHintExtent = math.min(
      nextDistance * _kHintExtentFactor,
      _kMaxHintExtent,
    );

    setState(() {
      _dragDistance = nextDistance;
      _hintExtent = nextHintExtent;
    });
  }

  Future<void> _reboundAfterSwipe(double velocity) async {
    final duration = _resolveReboundDuration(velocity);
    _resetHintState(duration: duration);

    await Future<void>.delayed(duration);

    if (!mounted) {
      return;
    }

    setState(() {
      _hintAnimationDuration = Duration.zero;
    });
  }

  Future<void> _onDragEnd(DragEndDetails details) async {
    if (!_isGestureSessionActive || _isSettling || !_useBlockedEdgeHint) {
      return;
    }

    _isSettling = true;

    final velocity = details.primaryVelocity ?? 0;
    final shouldCompleteByDistance = _dragDistance >= widget.distanceThreshold;
    final shouldCompleteByVelocity = velocity >= widget.velocityThreshold;
    final shouldComplete = shouldCompleteByDistance || shouldCompleteByVelocity;

    try {
      await _reboundAfterSwipe(velocity);
      if (shouldComplete) {
        widget.onPopRequested();
      }
    } finally {
      _isSettling = false;
    }
  }

  void _onDragCancel() {
    if (_isSettling || !_isGestureSessionActive || !_useBlockedEdgeHint) {
      return;
    }

    _isSettling = true;
    unawaited(
      _reboundAfterSwipe(0).whenComplete(() {
        _isSettling = false;
      }),
    );
  }

  Widget _buildEdgeHint() {
    final hintOpacity = (_hintExtent / _kMaxHintExtent).clamp(0.0, 1.0);

    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: _hintAnimationDuration,
          curve: Curves.easeOutCubic,
          opacity: hintOpacity,
          child: AnimatedContainer(
            key: iosEdgeSwipeHintKey,
            duration: _hintAnimationDuration,
            curve: Curves.easeOutCubic,
            width: _hintExtent,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0x334A90E2), Color(0x004A90E2)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDragBlocker() {
    final shouldBlock = _isGestureSessionActive || _hintExtent > 0.1;
    if (!shouldBlock) {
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
    final baseContent = PopScope(
      canPop: widget.canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          widget.onPopRequested();
        }
      },
      child: widget.child,
    );

    if (!_useBlockedEdgeHint) {
      return baseContent;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        baseContent,
        _buildEdgeHint(),
        _buildDragBlocker(),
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
  }
}

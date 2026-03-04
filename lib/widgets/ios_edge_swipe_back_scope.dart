import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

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

class _IosEdgeSwipeBackScopeState extends State<IosEdgeSwipeBackScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settleController;

  Animation<double>? _settleAnimation;
  double _dragDistance = 0;
  double _pageWidth = 1;

  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  double get _progress => (_dragDistance / _pageWidth).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _settleController = AnimationController(vsync: this);
    _settleController.addListener(() {
      final animation = _settleAnimation;
      if (animation == null || !mounted) {
        return;
      }
      setState(() {
        _dragDistance = animation.value;
      });
    });
  }

  @override
  void dispose() {
    _settleController.dispose();
    super.dispose();
  }

  void _stopSettleAnimation() {
    if (_settleController.isAnimating) {
      _settleController.stop();
    }
    _settleAnimation = null;
  }

  Future<void> _animateDragDistanceTo(
    double target, {
    Duration duration = const Duration(milliseconds: 220),
    Curve curve = Curves.easeOutCubic,
  }) async {
    final begin = _dragDistance;
    final end = target.clamp(0.0, _pageWidth);

    if ((begin - end).abs() < 0.1 || !mounted) {
      if (mounted) {
        setState(() {
          _dragDistance = end;
        });
      }
      return;
    }

    _settleController.duration = duration;
    _settleAnimation = Tween<double>(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(parent: _settleController, curve: curve));

    await _settleController.forward(from: 0);

    if (!mounted) {
      return;
    }

    setState(() {
      _dragDistance = end;
      _settleAnimation = null;
    });
  }

  void _onDragStart(DragStartDetails details) {
    _stopSettleAnimation();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final delta = details.delta.dx;
    if (delta <= 0) {
      return;
    }

    final nextDistance = (_dragDistance + delta).clamp(0.0, _pageWidth);
    setState(() {
      _dragDistance = nextDistance;
    });
  }

  Future<void> _onDragEnd(DragEndDetails details) async {
    final velocity = details.primaryVelocity ?? 0;
    final shouldCompleteByDistance = _dragDistance >= widget.distanceThreshold;
    final shouldCompleteByVelocity = velocity >= widget.velocityThreshold;
    final shouldCompleteByProgress =
        _progress >= widget.completeProgressThreshold;

    final shouldComplete =
        shouldCompleteByDistance ||
        shouldCompleteByVelocity ||
        shouldCompleteByProgress;

    if (!shouldComplete) {
      await _animateDragDistanceTo(0);
      return;
    }

    if (!widget.canPop) {
      await _animateDragDistanceTo(0);
      widget.onPopRequested();
      return;
    }

    await _animateDragDistanceTo(_pageWidth);
    if (!mounted) {
      return;
    }

    final didPop = await Navigator.of(context).maybePop();
    if (!didPop && mounted) {
      await _animateDragDistanceTo(
        0,
        duration: const Duration(milliseconds: 180),
      );
    }
  }

  void _onDragCancel() {
    _animateDragDistanceTo(0);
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
            AnimatedOpacity(
              opacity: hasOffset ? (0.08 + 0.22 * _progress) : 0,
              duration: const Duration(milliseconds: 80),
              child: const ColoredBox(color: Colors.black),
            ),
            hasOffset ? translatedContent : baseContent,
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: widget.edgeWidth,
              child: GestureDetector(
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

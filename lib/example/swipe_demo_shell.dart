import "dart:async";

import "package:flutter/material.dart";

import "../widgets/ios_edge_swipe_back_scope.dart";

typedef SwipeDemoBodyBuilder =
    Widget Function(BuildContext context, SwipeDemoController controller);

typedef SwipeDemoStatusBuilder =
    List<Widget> Function(BuildContext context, SwipeDemoController controller);

class SwipeDemoController {
  const SwipeDemoController({
    required this.isDirty,
    required this.canPop,
    required this.backRequestCount,
    required this.setDirty,
  });

  final bool isDirty;
  final bool canPop;
  final int backRequestCount;
  final ValueChanged<bool> setDirty;
}

/// Reusable shell that wires a page into [IosEdgeSwipeBackScope] and exposes
/// dirty-state hooks to scenario content.
class SwipeDemoShell extends StatefulWidget {
  const SwipeDemoShell({
    super.key,
    required this.title,
    required this.bodyBuilder,
    this.showStatusCard = true,
    this.statusBuilder,
    this.leaveDialogTitle = "确认返回",
    this.leaveDialogContent = "你有未保存内容，确定离开吗？",
  });

  final String title;
  final SwipeDemoBodyBuilder bodyBuilder;
  final bool showStatusCard;
  final SwipeDemoStatusBuilder? statusBuilder;
  final String leaveDialogTitle;
  final String leaveDialogContent;

  @override
  State<SwipeDemoShell> createState() => _SwipeDemoShellState();
}

class _SwipeDemoShellState extends State<SwipeDemoShell> {
  bool _isDirty = false;
  bool _canPop = true;
  int _backRequestCount = 0;

  void _setDirty(bool isDirty) {
    if (_isDirty == isDirty && _canPop == !isDirty) {
      return;
    }

    setState(() {
      _isDirty = isDirty;
      _canPop = !isDirty;
    });
  }

  Future<void> _requestPop() async {
    setState(() {
      _backRequestCount += 1;
    });

    if (!_isDirty) {
      await _allowAndPop();
      return;
    }

    final shouldLeave =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(widget.leaveDialogTitle),
              content: Text(widget.leaveDialogContent),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text("继续编辑"),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text("离开"),
                ),
              ],
            );
          },
        ) ??
        false;

    if (shouldLeave) {
      await _allowAndPop();
    }
  }

  Future<void> _allowAndPop() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _canPop = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(Navigator.of(context).maybePop());
      }
    });
  }

  Widget _buildStatusCard(SwipeDemoController controller) {
    final extraStatusLines =
        widget.statusBuilder?.call(context, controller) ?? <Widget>[];

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("isDirty: ${controller.isDirty}"),
            Text("canPop: ${controller.canPop}"),
            Text("back request count: ${controller.backRequestCount}"),
            ...extraStatusLines,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = SwipeDemoController(
      isDirty: _isDirty,
      canPop: _canPop,
      backRequestCount: _backRequestCount,
      setDirty: _setDirty,
    );

    return IosEdgeSwipeBackScope(
      canPop: _canPop,
      onPopRequested: _requestPop,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Column(
          children: [
            Expanded(child: widget.bodyBuilder(context, controller)),
            if (widget.showStatusCard) _buildStatusCard(controller),
          ],
        ),
      ),
    );
  }
}

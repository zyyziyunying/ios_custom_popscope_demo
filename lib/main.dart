import "package:flutter/material.dart";

import "navigation/no_pop_gesture_material_page_route.dart";
import "widgets/ios_edge_swipe_back_scope.dart";

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "iOS Custom PopScope Demo",
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("主页")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "这个 Demo 做了两件事：\n"
              "1) 禁用 iOS 原生侧滑返回\n"
              "2) 用 Flutter 自己实现左边缘跟手动画，并统一走 requestPop",
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.of(context).push(
                  NoPopGestureMaterialPageRoute<void>(
                    builder: (_) => const EditPage(),
                  ),
                );
              },
              child: const Text("进入编辑页（可测试侧滑返回）"),
            ),
          ],
        ),
      ),
    );
  }
}

class EditPage extends StatefulWidget {
  const EditPage({super.key});

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  final TextEditingController _controller = TextEditingController();
  bool _isDirty = false;
  bool _canPop = true;
  int _backRequestCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
              title: const Text("确认返回"),
              content: const Text("你有未保存内容，确定离开吗？"),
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
        Navigator.of(context).maybePop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return IosEdgeSwipeBackScope(
      canPop: _canPop,
      onPopRequested: _requestPop,
      child: Scaffold(
        appBar: AppBar(title: const Text("编辑页")),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              "测试方式：\n"
              "- 点导航栏返回\n"
              "- iOS 从左边缘向右滑（跟手动画）\n"
              "- Android 系统返回",
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: "输入点内容，模拟未保存状态",
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _isDirty = value.trim().isNotEmpty;
                  _canPop = !_isDirty;
                });
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("isDirty: $_isDirty"),
                    Text("canPop: $_canPop"),
                    Text("back request count: $_backRequestCount"),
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

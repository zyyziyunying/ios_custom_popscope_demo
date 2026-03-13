import "dart:collection";

import "package:flutter/material.dart";

import "swipe_demo_shell.dart";

typedef ScenarioPageWrapper =
    Widget Function(BuildContext context, Widget child);

class SwipeDemoScenarioConfig {
  const SwipeDemoScenarioConfig({
    required this.id,
    required this.menuTitle,
    required this.menuDescription,
    required this.pageTitle,
    required this.bodyBuilder,
    this.isPrimary = false,
    this.showStatusCard = true,
    this.statusBuilder,
    this.pageWrapper,
  });

  final String id;
  final String menuTitle;
  final String menuDescription;
  final String pageTitle;
  final SwipeDemoBodyBuilder bodyBuilder;
  final bool isPrimary;
  final bool showStatusCard;
  final SwipeDemoStatusBuilder? statusBuilder;
  final ScenarioPageWrapper? pageWrapper;
}

class SwipeDemoScenarioPage extends StatelessWidget {
  const SwipeDemoScenarioPage({super.key, required this.config});

  final SwipeDemoScenarioConfig config;

  @override
  Widget build(BuildContext context) {
    final scenarioBody = SwipeDemoShell(
      title: config.pageTitle,
      bodyBuilder: config.bodyBuilder,
      showStatusCard: config.showStatusCard,
      statusBuilder: config.statusBuilder,
    );

    final wrapper = config.pageWrapper;
    if (wrapper == null) {
      return scenarioBody;
    }

    return wrapper(context, scenarioBody);
  }
}

final UnmodifiableListView<SwipeDemoScenarioConfig> swipeDemoScenarioConfigs =
    UnmodifiableListView<SwipeDemoScenarioConfig>(<SwipeDemoScenarioConfig>[
      SwipeDemoScenarioConfig(
        id: "basic_edit",
        isPrimary: true,
        menuTitle: "进入编辑页（可测试侧滑返回）",
        menuDescription: "基础编辑场景：覆盖可返回/不可返回与脏状态弹窗",
        pageTitle: "编辑页",
        bodyBuilder: _buildBasicEditBody,
      ),
      SwipeDemoScenarioConfig(
        id: "page_view_conflict",
        menuTitle: "PageView 手势竞争",
        menuDescription: "覆盖横向手势竞争：PageView 与边缘返回",
        pageTitle: "PageView 手势竞争场景",
        bodyBuilder: _buildPageViewConflictBody,
      ),
      SwipeDemoScenarioConfig(
        id: "nested_scroll",
        menuTitle: "ListView / NestedScrollView",
        menuDescription: "覆盖纵向滚动与边缘返回共存",
        pageTitle: "ListView / NestedScrollView 场景",
        bodyBuilder: _buildNestedScrollBody,
      ),
      SwipeDemoScenarioConfig(
        id: "keyboard",
        menuTitle: "键盘弹起",
        menuDescription: "覆盖输入法弹起时的边缘返回行为",
        pageTitle: "键盘弹起场景",
        bodyBuilder: _buildKeyboardBody,
        showStatusCard: false,
      ),
      SwipeDemoScenarioConfig(
        id: "dark_mode",
        menuTitle: "深色模式",
        menuDescription: "覆盖深色模式下返回过渡与边缘提示阴影观感",
        pageTitle: "深色模式场景",
        bodyBuilder: _buildDarkModeBody,
        statusBuilder: _buildDarkModeStatus,
        pageWrapper: _wrapDarkTheme,
      ),
    ]);

Widget _buildBasicEditBody(
  BuildContext context,
  SwipeDemoController controller,
) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        "测试方式：\n"
        "- 点导航栏返回\n"
        "- iOS 可返回时从左边缘向右滑（原生侧滑）\n"
        "- iOS 不可返回时从左边缘向右滑（边缘提示）\n"
        "- Android 系统返回",
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: "输入点内容，模拟未保存状态",
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          controller.setDirty(value.trim().isNotEmpty);
        },
      ),
    ],
  );
}

Widget _buildPageViewConflictBody(
  BuildContext context,
  SwipeDemoController controller,
) {
  final colors = <Color>[
    Colors.blue.shade300,
    Colors.purple.shade300,
    Colors.teal.shade300,
    Colors.orange.shade300,
  ];

  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        "验证点：页面中部左右滑应优先切换 PageView；\n"
        "从屏幕左边缘滑动应触发返回手势。",
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 220,
        child: PageView.builder(
          itemCount: colors.length,
          itemBuilder: (context, index) {
            return Card(
              color: colors[index],
              child: Center(
                child: Text(
                  "Page ${index + 1}",
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: "输入内容后再测试侧滑",
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          controller.setDirty(value.trim().isNotEmpty);
        },
      ),
    ],
  );
}

Widget _buildNestedScrollBody(
  BuildContext context,
  SwipeDemoController controller,
) {
  return NestedScrollView(
    headerSliverBuilder: (context, innerBoxIsScrolled) {
      return [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text("验证点：纵向滚动保持流畅，边缘返回不影响列表交互。"),
          ),
        ),
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          title: const Text("NestedScrollView Header"),
          forceElevated: innerBoxIsScrolled,
        ),
      ];
    },
    body: ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: 18,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: "输入点内容，模拟未保存状态",
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                controller.setDirty(value.trim().isNotEmpty);
              },
            ),
          );
        }

        return Card(
          child: ListTile(
            title: Text("列表项 #$index"),
            subtitle: const Text("用于回归 ListView / NestedScrollView 滚动行为"),
          ),
        );
      },
    ),
  );
}

Widget _buildKeyboardBody(
  BuildContext context,
  SwipeDemoController controller,
) {
  return ListView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: [
      const Text("验证点：键盘弹起时，边缘返回手势仍可正常触发。"),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: "顶部输入框",
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          controller.setDirty(value.trim().isNotEmpty);
        },
      ),
      const SizedBox(height: 280),
      TextField(
        decoration: const InputDecoration(
          labelText: "底部输入框（用于键盘弹起后测试）",
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          controller.setDirty(value.trim().isNotEmpty);
        },
      ),
      const SizedBox(height: 320),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("isDirty: ${controller.isDirty}"),
              Text("canPop: ${controller.canPop}"),
              Text("back request count: ${controller.backRequestCount}"),
            ],
          ),
        ),
      ),
    ],
  );
}

Widget _buildDarkModeBody(
  BuildContext context,
  SwipeDemoController controller,
) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text("验证点：深色模式下返回过渡与边缘提示阴影是否自然。"),
      const SizedBox(height: 16),
      Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101725), Color(0xFF273B57)],
          ),
        ),
        child: const Center(child: Text("Dark Surface Preview")),
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: "输入内容后测试深色模式返回手势",
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          controller.setDirty(value.trim().isNotEmpty);
        },
      ),
    ],
  );
}

List<Widget> _buildDarkModeStatus(
  BuildContext context,
  SwipeDemoController controller,
) {
  return <Widget>[const Text("theme: dark")];
}

Widget _wrapDarkTheme(BuildContext context, Widget child) {
  return Theme(
    data: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    child: child,
  );
}

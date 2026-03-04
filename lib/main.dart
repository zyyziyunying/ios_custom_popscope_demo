import "package:flutter/material.dart";

import "example/example_scenario_pages.dart";
import "navigation/no_pop_gesture_material_page_route.dart";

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
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  SwipeDemoScenarioConfig get _primaryScenario {
    return swipeDemoScenarioConfigs.firstWhere(
      (scenario) => scenario.isPrimary,
    );
  }

  Iterable<SwipeDemoScenarioConfig> get _extraScenarios {
    return swipeDemoScenarioConfigs.where((scenario) => !scenario.isPrimary);
  }

  void _openScenario(BuildContext context, SwipeDemoScenarioConfig scenario) {
    Navigator.of(context).push(
      NoPopGestureMaterialPageRoute<void>(
        builder: (_) => SwipeDemoScenarioPage(config: scenario),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryScenario = _primaryScenario;

    return Scaffold(
      appBar: AppBar(title: const Text("主页")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            "这个 Demo 做了两件事：\n"
            "1) 禁用 iOS 原生侧滑返回\n"
            "2) 用 Flutter 自己实现左边缘跟手动画，并统一走 requestPop",
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              _openScenario(context, primaryScenario);
            },
            child: Text(primaryScenario.menuTitle),
          ),
          const SizedBox(height: 24),
          Text("专项回归场景", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ..._extraScenarios.map((scenario) {
            return Card(
              child: ListTile(
                title: Text(scenario.menuTitle),
                subtitle: Text(scenario.menuDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _openScenario(context, scenario);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

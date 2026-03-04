import "package:flutter_test/flutter_test.dart";

import "package:ios_custom_popscope_demo/main.dart";

void main() {
  testWidgets("home can navigate to edit page", (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text("主页"), findsOneWidget);
    expect(find.text("进入编辑页（可测试侧滑返回）"), findsOneWidget);
    expect(find.text("PageView 手势竞争"), findsOneWidget);
    expect(find.text("ListView / NestedScrollView"), findsOneWidget);
    expect(find.text("键盘弹起"), findsOneWidget);
    expect(find.text("深色模式"), findsOneWidget);

    await tester.tap(find.text("进入编辑页（可测试侧滑返回）"));
    await tester.pumpAndSettle();

    expect(find.text("编辑页"), findsOneWidget);
    expect(find.text("输入点内容，模拟未保存状态"), findsOneWidget);
  });
}

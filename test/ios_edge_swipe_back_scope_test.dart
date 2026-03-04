import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/widgets/ios_edge_swipe_back_scope.dart";

void main() {
  testWidgets("onPopRequested is called when back is blocked", (tester) async {
    var callCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: IosEdgeSwipeBackScope(
          canPop: false,
          onPopRequested: () {
            callCount += 1;
          },
          child: const Scaffold(body: SizedBox()),
        ),
      ),
    );

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(callCount, 1);
  });
}

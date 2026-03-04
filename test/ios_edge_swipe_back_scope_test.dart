import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/navigation/no_pop_gesture_material_page_route.dart";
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

  testWidgets(
    "route-driven swipe on iOS adds blocker and updates route progress",
    (tester) async {
      late NoPopGestureMaterialPageRoute<void> pushedRoute;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      pushedRoute = NoPopGestureMaterialPageRoute<void>(
                        builder: (_) {
                          return IosEdgeSwipeBackScope(
                            canPop: true,
                            onPopRequested: () {},
                            child: const Scaffold(body: SizedBox.expand()),
                          );
                        },
                      );

                      Navigator.of(context).push(pushedRoute);
                    },
                    child: const Text("push"),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text("push"));
      await tester.pumpAndSettle();

      expect(pushedRoute.backSwipeProgress, 0);
      expect(find.byKey(iosEdgeSwipeBlockerKey), findsNothing);

      final gesture = await tester.startGesture(const Offset(4, 100));
      await gesture.moveBy(const Offset(48, 0));
      await tester.pump();

      expect(find.byKey(iosEdgeSwipeHotZoneKey), findsOneWidget);
      expect(find.byKey(iosEdgeSwipeBlockerKey), findsOneWidget);
      expect(pushedRoute.backSwipeProgress, greaterThan(0));

      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{TargetPlatform.iOS}),
  );
}

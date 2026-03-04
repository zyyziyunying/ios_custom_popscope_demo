import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/navigation/no_pop_gesture_material_page_route.dart";
import "package:ios_custom_popscope_demo/widgets/ios_edge_swipe_back_scope.dart";

const _detailLabel = "detail-page";
const _iosOnly = TargetPlatformVariant(<TargetPlatform>{TargetPlatform.iOS});

Future<NoPopGestureMaterialPageRoute<void>> _pumpAndPushSwipePage(
  WidgetTester tester, {
  required bool canPop,
  required VoidCallback onPopRequested,
  double distanceThreshold = 80,
  double velocityThreshold = 900,
  double completeProgressThreshold = 0.35,
}) async {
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
                        canPop: canPop,
                        onPopRequested: onPopRequested,
                        distanceThreshold: distanceThreshold,
                        velocityThreshold: velocityThreshold,
                        completeProgressThreshold: completeProgressThreshold,
                        child: const Scaffold(
                          body: Center(child: Text(_detailLabel)),
                        ),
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

  return pushedRoute;
}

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
      final pushedRoute = await _pumpAndPushSwipePage(
        tester,
        canPop: true,
        onPopRequested: () {},
      );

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
    variant: _iosOnly,
  );

  testWidgets("high-velocity fling pops when canPop is true", (tester) async {
    await _pumpAndPushSwipePage(
      tester,
      canPop: true,
      onPopRequested: () {},
      distanceThreshold: 240,
      completeProgressThreshold: 0.95,
    );

    await tester.timedDragFrom(
      const Offset(4, 120),
      const Offset(80, 0),
      const Duration(milliseconds: 50),
    );
    await tester.pumpAndSettle();

    expect(find.text(_detailLabel), findsNothing);
  }, variant: _iosOnly);

  testWidgets(
    "high-velocity fling rebounds and requests pop when canPop is false",
    (tester) async {
      var requestCount = 0;

      final pushedRoute = await _pumpAndPushSwipePage(
        tester,
        canPop: false,
        onPopRequested: () {
          requestCount += 1;
        },
        distanceThreshold: 240,
        completeProgressThreshold: 0.95,
      );

      await tester.timedDragFrom(
        const Offset(4, 120),
        const Offset(80, 0),
        const Duration(milliseconds: 50),
      );
      await tester.pumpAndSettle();

      expect(requestCount, 1);
      expect(find.text(_detailLabel), findsOneWidget);
      expect(pushedRoute.backSwipeProgress, closeTo(0, 0.001));
    },
    variant: _iosOnly,
  );

  testWidgets(
    "drag distance at threshold completes pop and below threshold rebounds",
    (tester) async {
      final pushedRoute = await _pumpAndPushSwipePage(
        tester,
        canPop: true,
        onPopRequested: () {},
        distanceThreshold: 80,
        velocityThreshold: 100000,
        completeProgressThreshold: 0.95,
      );

      final belowThresholdGesture = await tester.startGesture(
        const Offset(4, 120),
      );
      await belowThresholdGesture.moveBy(const Offset(79, 0));
      await tester.pump();
      await belowThresholdGesture.up();
      await tester.pumpAndSettle();

      expect(find.text(_detailLabel), findsOneWidget);
      expect(pushedRoute.backSwipeProgress, closeTo(0, 0.001));

      final atThresholdGesture = await tester.startGesture(
        const Offset(4, 120),
      );
      await atThresholdGesture.moveBy(const Offset(80, 0));
      await tester.pump();
      await atThresholdGesture.up();
      await tester.pumpAndSettle();

      expect(find.text(_detailLabel), findsNothing);
    },
    variant: _iosOnly,
  );
}

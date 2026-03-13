import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/widgets/ios_edge_swipe_back_scope.dart";

const _detailLabel = "detail-page";
const _iosOnly = TargetPlatformVariant(<TargetPlatform>{TargetPlatform.iOS});

double _hintWidth(WidgetTester tester) {
  final hint = tester.widget<AnimatedContainer>(
    find.byKey(iosEdgeSwipeHintKey),
  );
  return hint.constraints?.maxWidth ?? 0;
}

Future<void> _pumpAndPushSwipePage(
  WidgetTester tester, {
  required bool canPop,
  required VoidCallback onPopRequested,
  double distanceThreshold = 80,
  double velocityThreshold = 900,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) {
                        return IosEdgeSwipeBackScope(
                          canPop: canPop,
                          onPopRequested: onPopRequested,
                          distanceThreshold: distanceThreshold,
                          velocityThreshold: velocityThreshold,
                          child: const Scaffold(
                            body: Center(child: Text(_detailLabel)),
                          ),
                        );
                      },
                    ),
                  );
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

  testWidgets("canPop=true leaves iOS edge swipe to the system", (
    tester,
  ) async {
    await _pumpAndPushSwipePage(tester, canPop: true, onPopRequested: () {});

    expect(find.byKey(iosEdgeSwipeHotZoneKey), findsNothing);
    expect(find.byKey(iosEdgeSwipeHintKey), findsNothing);

    await tester.timedDragFrom(
      const Offset(4, 120),
      const Offset(320, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(find.text(_detailLabel), findsNothing);
  }, variant: _iosOnly);

  testWidgets("blocked swipe shows hint and requests pop after threshold", (
    tester,
  ) async {
    var requestCount = 0;

    await _pumpAndPushSwipePage(
      tester,
      canPop: false,
      onPopRequested: () {
        requestCount += 1;
      },
      distanceThreshold: 80,
      velocityThreshold: 100000,
    );

    expect(find.byKey(iosEdgeSwipeHotZoneKey), findsOneWidget);

    final gesture = await tester.startGesture(const Offset(4, 120));
    await gesture.moveBy(const Offset(48, 0));
    await tester.pump();

    expect(find.byKey(iosEdgeSwipeBlockerKey), findsOneWidget);

    expect(_hintWidth(tester), greaterThan(0));

    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(requestCount, 1);
    expect(find.text(_detailLabel), findsOneWidget);

    expect(_hintWidth(tester), 0);
  }, variant: _iosOnly);

  testWidgets("changing canPop clears blocked hint state", (tester) async {
    final canPopNotifier = ValueNotifier<bool>(false);
    addTearDown(canPopNotifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: canPopNotifier,
          builder: (context, canPop, child) {
            return IosEdgeSwipeBackScope(
              canPop: canPop,
              onPopRequested: () {},
              child: const Scaffold(body: Center(child: Text(_detailLabel))),
            );
          },
        ),
      ),
    );

    final gesture = await tester.startGesture(const Offset(4, 120));
    await gesture.moveBy(const Offset(48, 0));
    await tester.pump();

    expect(find.byKey(iosEdgeSwipeHotZoneKey), findsOneWidget);
    expect(find.byKey(iosEdgeSwipeBlockerKey), findsOneWidget);

    expect(_hintWidth(tester), greaterThan(0));

    canPopNotifier.value = true;
    await tester.pump();

    expect(find.byKey(iosEdgeSwipeHotZoneKey), findsNothing);
    expect(find.byKey(iosEdgeSwipeBlockerKey), findsNothing);
    expect(find.byKey(iosEdgeSwipeHintKey), findsNothing);

    await gesture.up();
  }, variant: _iosOnly);
}

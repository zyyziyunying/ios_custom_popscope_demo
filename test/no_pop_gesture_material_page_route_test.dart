import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/navigation/no_pop_gesture_material_page_route.dart";

void main() {
  test("NoPopGestureMaterialPageRoute uses custom gesture-friendly config", () {
    final route = NoPopGestureMaterialPageRoute<void>(
      builder: (_) => const SizedBox.shrink(),
    );

    expect(route.popGestureEnabled, isFalse);
    expect(route.opaque, isFalse);
    expect(route.delegatedTransition, isNotNull);
  });

  testWidgets("delegated transition adds parallax and dim on iOS", (
    tester,
  ) async {
    const hostKey = ValueKey<String>("ios_transition_host");

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Builder(
          builder: (context) {
            final route = NoPopGestureMaterialPageRoute<void>(
              builder: (_) => const SizedBox.shrink(),
            );

            final transitionedChild =
                route.delegatedTransition!(
                  context,
                  const AlwaysStoppedAnimation<double>(1),
                  const AlwaysStoppedAnimation<double>(1),
                  true,
                  const SizedBox.expand(),
                ) ??
                const SizedBox.shrink();

            return KeyedSubtree(key: hostKey, child: transitionedChild);
          },
        ),
      ),
    );

    final parallaxFinder = find.descendant(
      of: find.byKey(hostKey),
      matching: find.byType(FractionalTranslation),
    );
    expect(parallaxFinder, findsOneWidget);

    final parallax = tester.widget<FractionalTranslation>(parallaxFinder);
    expect(parallax.translation.dx, closeTo(-0.08, 0.0001));

    final opacityFinder = find.descendant(
      of: parallaxFinder,
      matching: find.byType(Opacity),
    );
    expect(opacityFinder, findsOneWidget);

    final opacity = tester.widget<Opacity>(opacityFinder);
    expect(opacity.opacity, closeTo(0.08, 0.0001));
  });

  testWidgets("delegated transition is passthrough on Android", (tester) async {
    const hostKey = ValueKey<String>("android_transition_host");
    const childKey = ValueKey<String>("delegated_child");

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Builder(
          builder: (context) {
            final route = NoPopGestureMaterialPageRoute<void>(
              builder: (_) => const SizedBox.shrink(),
            );

            final transitionedChild =
                route.delegatedTransition!(
                  context,
                  const AlwaysStoppedAnimation<double>(1),
                  const AlwaysStoppedAnimation<double>(1),
                  true,
                  const SizedBox(key: childKey),
                ) ??
                const SizedBox.shrink();

            return KeyedSubtree(key: hostKey, child: transitionedChild);
          },
        ),
      ),
    );

    expect(find.byKey(childKey), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(hostKey),
        matching: find.byType(FractionalTranslation),
      ),
      findsNothing,
    );
  });
}

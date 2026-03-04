import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_custom_popscope_demo/navigation/no_pop_gesture_material_page_route.dart";

void main() {
  test("NoPopGestureMaterialPageRoute disables iOS pop gesture", () {
    final route = NoPopGestureMaterialPageRoute<void>(
      builder: (_) => const SizedBox.shrink(),
    );

    expect(route.popGestureEnabled, isFalse);
  });
}

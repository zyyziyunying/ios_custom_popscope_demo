import "package:flutter/material.dart";

/// A [MaterialPageRoute] that always disables iOS interactive back swipe.
class NoPopGestureMaterialPageRoute<T> extends MaterialPageRoute<T> {
  NoPopGestureMaterialPageRoute({required super.builder, super.settings});

  @override
  bool get popGestureEnabled => false;
}

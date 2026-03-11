# Repository Guidelines

## Project Structure & Module Organization
`lib/` contains the Flutter app code. Use `lib/main.dart` for app bootstrap, `lib/widgets/` for reusable UI and gesture primitives, `lib/navigation/` for custom route behavior, and `lib/example/` for demo scenarios used to exercise swipe-back flows. `test/` mirrors those areas with widget and route tests. Native iOS host code lives under `ios/Runner/`, with platform tests in `ios/RunnerTests/`. Keep planning and regression notes in `docs/plan/`, `docs/progress/`, and related Markdown files at `docs/`.

## Build, Test, and Development Commands
Run `flutter pub get` after dependency changes. Use `flutter run -d ios` to launch the demo on an iOS simulator or device. Use `flutter analyze` to enforce the configured lints from `analysis_options.yaml`. Run `flutter test` for the Dart and widget test suite. For native inspection in Xcode, open `ios/Runner.xcworkspace`.

## Coding Style & Naming Conventions
Follow standard Dart style: 2-space indentation, trailing commas where formatting benefits, and small focused widgets. Match the existing codebase by using `UpperCamelCase` for classes, `lowerCamelCase` for members, and `snake_case.dart` for file names such as `ios_edge_swipe_back_scope.dart`. Keep imports package-based for app code in tests, and prefer concise comments only where gesture or navigation behavior is non-obvious. Format before review with `dart format lib test`.

## Testing Guidelines
Add tests beside the feature area they cover and keep file names ending in `_test.dart`. Prefer `testWidgets` for navigation, gesture, and `PopScope` behavior; use plain `test` for route configuration or pure logic. Cover both allowed and blocked back-navigation paths, especially iOS-only gestures and threshold edge cases. Run `flutter test` before opening a PR.

## Commit & Pull Request Guidelines
Recent history uses short, imperative Chinese summaries focused on the change, for example `新增 Example 完成文档...` or `优化 iOS 自定义侧滑返回渲染计划...`. Keep commits scoped to one feature, fix, or doc update. PRs should explain the user-visible behavior change, list verification steps, link the relevant issue or plan doc, and include screenshots or screen recordings for gesture/UI changes.

## Documentation Notes
When referencing internal docs, prefer file names over hard-coded relative links, matching the convention already documented in `README.md`.

# example_completion.md

> iOS 原生侧滑 / 禁止态边缘提示回归 Example 说明

## 1. 结论
当前 Example 已完成配置化改造，可覆盖 2026-03-04 那轮 iOS 回归中关注的场景：
- `PageView` 横向手势竞争
- `ListView / NestedScrollView` 纵向滚动共存
- 键盘弹起场景
- 深色模式下返回过渡与边缘提示阴影视觉检查

同时保留基础编辑场景（可返回/不可返回 + 脏状态弹窗），用于日常快速验证。

## 2. Example 架构（可复用）

### 2.1 场景配置层
- 文件：`lib/example/example_scenario_pages.dart`
- 关键对象：
  - `SwipeDemoScenarioConfig`：单个场景配置模型
  - `swipeDemoScenarioConfigs`：场景注册表（新增场景只需改这里）
  - `SwipeDemoScenarioPage`：统一把配置转为页面

### 2.2 统一壳层（业务语义复用）
- 文件：`lib/example/swipe_demo_shell.dart`
- 负责：
  - 统一接入 `IosEdgeSwipeBackScope`
  - 统一维护 `isDirty/canPop/backRequestCount`
  - 统一 `requestPop` 弹窗流程
  - 可选状态卡与扩展状态行

### 2.3 首页入口层
- 文件：`lib/main.dart`
- 负责：
  - 从 `swipeDemoScenarioConfigs` 读取主场景与专项场景
  - 统一使用支持原生 iOS 侧滑的页面路由跳转
  - 禁止态返回提示仍由 `IosEdgeSwipeBackScope` 承接

## 3. 已完成场景清单
1. 基础编辑场景（主入口）
   - 按钮文案：`进入编辑页（可测试侧滑返回）`
2. `PageView` 手势竞争
3. `ListView / NestedScrollView`
4. 键盘弹起
5. 深色模式

## 4. 后续如何新增场景（推荐流程）
1. 在 `lib/example/example_scenario_pages.dart` 新增一个 `bodyBuilder`。
2. 在 `swipeDemoScenarioConfigs` 追加一条 `SwipeDemoScenarioConfig`。
3. 如需特殊外观（如强制主题），通过 `pageWrapper` 注入。
4. 如需定制状态展示，使用 `statusBuilder`。
5. 运行 `flutter analyze` 与 `flutter test` 做回归。

## 5. 验证命令
```bash
flutter analyze
flutter test
```

> 说明：该 Example 目标是“回归验证可复用”，不是视觉最终稿；如后续要给业务/QA 使用，可在此基础上继续加参数面板和操作日志。

> 文档维护约定：跨文档引用优先写文件名，不硬编码相对路径；如需补充语义，再在文件名后附中文说明。

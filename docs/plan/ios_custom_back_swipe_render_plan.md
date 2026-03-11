# ios_custom_back_swipe_render_plan.md

> iOS 自定义侧滑返回渲染改造计划

> 文档维护约定：跨文档引用优先写文件名，不硬编码相对路径；代码定位再写具体文件路径。

## 背景与问题
当前自定义侧滑返回方案在拖拽时底部出现黑色区域；原生 iOS 交互中，当前页右移时应露出上一页内容，并带有轻微视差和层次过渡。

## 当前状态（截至 2026-03-04）
- 第一阶段已完成并验证通过：
  - 路由改造为“禁用系统侧滑 + 非 opaque”。
  - 去除黑底，改为页面边缘阴影。
  - 增加拖拽期间命中拦截，避免点击穿透。
- 第二阶段已完成并通过当前版本验收：
  - 已切换为 route 级动画协同（primary/secondary animation）。
  - 已为上一页增加 parallax 与亮度过渡。
  - 已将边缘手势改为驱动 route animation（而非仅 widget 平移），并补充回弹时长策略。
- 原“高速甩出专项验证/手感校准”项按当前结果暂定完成；后续若有新需求并入新 plan。

## 根因确认
1. `lib/widgets/ios_edge_swipe_back_scope.dart` 旧实现存在黑色遮罩层（`AnimatedOpacity + ColoredBox(Colors.black)`）。
2. 旧路由实现受 `MaterialPageRoute` 约束（`opaque = true`），导致路由栈下层无法自然透出。
3. 仅在 widget 层平移当前页时，难以完整协同上一页 transition（parallax / dim 细节不足）。

## 实施方案

### 第一阶段（优先解决可见问题：露出上一页）✅ 已完成
1. ✅ 改造路由为“禁用系统侧滑 + 非 opaque”的自定义 Route（保留现有手势控制）。
2. ✅ 去掉黑色底层渲染，改为“当前页右侧阴影”增强层次感。
3. ✅ 增加拖拽期间命中拦截，避免露出的上一页误触。
4. ✅ 保持现有行为：
   - `canPop = true` 时拖拽完成执行 pop。
   - `canPop = false` 时回弹并触发 `requestPop`。

### 第二阶段（高仿 iOS 交互效果）✅ 当前版本已完成
1. ✅ 切换为 route 级动画驱动（primary/secondary animation 协同）。
2. ✅ 为上一页添加轻微视差（parallax）与亮度过渡。
3. ✅ 手势释放策略与曲线调优（当前版本验收通过）：
   - 已完成：回弹路径时长按拖拽进度/速度动态调整。
   - 已完成：高速甩出完成路径验证与当前手感校准（后续优化并入新计划）。

## 验证计划
1. iOS 模拟器/真机手工验证三条路径：
   - 可返回（`canPop = true`）
   - 不可返回（`canPop = false`）
   - 快速甩手势（高 velocity）
2. 回归点：
   - 侧滑过程中底层应显示上一页内容。
   - 拖拽未达阈值时正确回弹。
   - 不出现误触上一页控件。
   - route 驱动期间动画连续，无跳帧/突变。
3. 自动化测试补充：
   - ✅ 路由配置测试（`popGestureEnabled=false`、`opaque=false`、delegated transition 存在）。
   - ✅ delegated transition 行为测试（iOS parallax/dim；Android passthrough）。
   - ✅ 手势期间命中拦截与 route 进度联动测试。
   - ✅ 高速甩出完成/回弹分支已按当前版本验收口径完成。

## 后续安排
1. 当前计划按已完成状态归档。
2. 待你下发新的 plan 后，再按新目标拆分任务和验证项。

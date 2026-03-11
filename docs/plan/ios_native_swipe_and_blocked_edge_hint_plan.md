# ios_native_swipe_and_blocked_edge_hint_plan.md

> iOS 原生侧滑 + 禁止态边缘微动效改造计划

> 文档维护约定：跨文档引用优先写文件名，不硬编码相对路径；代码定位再写具体文件路径。

## 目标（需求确认）
1. 当页面允许返回（`canPop = true`）时，使用原生 iOS 侧滑返回效果。
2. 当页面禁止直接返回（`canPop = false`）时，不使用原生整页侧滑，改为“屏幕左边缘微动效提示”。
3. 避免出现“页面已侧滑一段 -> 被拦截 -> 弹回”的割裂体验。

## 现状问题
1. 当前路由与手势实现是“统一自定义侧滑”，不区分允许态/禁止态。
2. 当前方案在禁止态下仍会产生整页位移，再回弹并触发拦截逻辑，体验不自然。

## 方案概览
### A. 路由层（恢复原生 iOS 侧滑能力）
1. 页面 push 改为支持原生 iOS 回退手势的路由（优先 `MaterialPageRoute`，必要时封装轻量路由适配层）。
2. 不再依赖“整页自定义 route 驱动”来模拟系统侧滑主流程。

### B. 页面层（仅在禁止态启用边缘微动效）
1. `canPop = true`：
   - `IosEdgeSwipeBackScope` 不拦截左边缘拖拽，系统手势直接生效。
2. `canPop = false`：
   - 启用左边缘热区拦截（仅阻止系统手势起滑）。
   - 热区内拖拽仅驱动“边缘微动效”（例如 4~8 px 的小幅位移/亮度变化），不推动整个页面、不露出上一页。
   - 达到阈值后触发 `onPopRequested`（用于弹确认框/执行业务流程）；未达阈值则微动效回弹。

### C. 状态切换
1. `canPop` 运行时从 `false -> true`：立即移除拦截热区，恢复原生 iOS 侧滑。
2. `canPop` 运行时从 `true -> false`：立即启用拦截与微动效逻辑。
3. 切换时清理临时动画状态，避免残影或跳变。

## 实施步骤
1. **路由切换**
   - 将示例入口从 `NoPopGestureMaterialPageRoute` 迁移为原生 iOS 手势可用路由。
2. **手势组件改造**
   - 精简 `IosEdgeSwipeBackScope`：删除整页平移与 route 进度驱动分支，保留 PopScope + 禁止态边缘微动效。
3. **参数与交互调优**
   - 设定禁止态阈值（距离/速度）与回弹时长，保证提示明确且不突兀。
4. **回归与清理**
   - 更新文案、注释与测试；对不再需要的旧 route 代码做降级或移除。

## 改造清单（按文件落地）
### 1. 路由与入口
- [ ] `lib/main.dart`
  - 将场景页 push 从 `NoPopGestureMaterialPageRoute` 切回原生 iOS 侧滑可用路由。
  - 优先尝试 `MaterialPageRoute`；若当前组合下原生侧滑不生效，再补一个“只负责保留原生手势”的轻量 route 适配层。
- [ ] `lib/example/example_scenario_pages.dart`
  - 保持场景注册结构不变，仅确认所有场景在新路由下都能正常进入/返回。
- [ ] 入口文案
  - 首页说明从“禁用 iOS 原生侧滑 + 自定义整页侧滑”改成“双态行为”：允许态原生返回，禁止态边缘提示。

### 2. `IosEdgeSwipeBackScope` 组件裁剪
- [ ] 删除与 `NoPopGestureMaterialPageRoute` 强耦合的逻辑
  - 移除 route import、`_currentRoute`、`start/update/cancel/finishUserDragBackGesture` 相关调用。
  - 移除整页 `Transform.translate`、route progress 计算、上一页露出协同分支。
- [ ] 保留通用返回语义
  - 继续使用 `PopScope(canPop: ...)` 承接导航栏返回、系统返回和业务 `requestPop` 入口。
  - `canPop = true` 时不额外拦截左边缘，让系统手势直接接管。
- [ ] 新增“禁止态边缘微动效”
  - 仅在 iOS 且 `canPop = false` 时渲染左边缘热区。
  - 热区拖拽只驱动局部提示状态，例如 `hintOffset` / `hintOpacity` / `hintShadow`，不推动整个页面。
  - 达到距离阈值或速度阈值后，触发一次 `onPopRequested`；未达阈值则回弹。
- [ ] 做好状态切换清理
  - `didUpdateWidget` 中处理 `canPop` 动态切换，及时清空微动效残留状态。
  - 若引入 `AnimationController` 或 `TweenAnimationBuilder`，同步补 `dispose` 与中断保护。

### 3. 业务壳层联动
- [ ] `lib/example/swipe_demo_shell.dart`
  - 保持 `_requestPop` 作为唯一业务出口，避免按钮返回、系统返回、边缘提示走出多套逻辑。
  - 校验 `_allowAndPop()` 在新路由方案下仍能稳定放行并关闭当前页。
- [ ] 脏状态切换
  - 验证同一页面会话里 `isDirty: false -> true -> false` 时，原生侧滑与禁止态边缘提示能即时切换。
  - 切换瞬间不保留旧手势会话、不出现残影或误触发。

### 4. 旧代码清理策略
- [ ] `lib/navigation/no_pop_gesture_material_page_route.dart`
  - 若新方案完全落地且不再依赖自定义 route，删除该文件及其引用。
  - 若为了兼容性保留轻量适配层，则将该文件降级为最小能力版本，不再承担自定义整页拖拽。
- [ ] 同步清理注释与命名
  - 移除“custom swipe / route-driven / reveal previous page”这类已过时表述。
  - 将测试名、页面说明、文档术语统一到“native swipe + blocked edge hint”。

## 建议执行顺序
1. 先做最小 PoC：仅把 `lib/main.dart` 切回原生 route，确认 iOS 原生侧滑在当前工程里能工作。
2. 再精简 `IosEdgeSwipeBackScope`：先删 route-driven 整页拖拽，再补禁止态边缘微动效。
3. 然后联调 `SwipeDemoShell`：重点验证脏状态切换和确认弹窗流程。
4. 最后清理旧 route、旧测试和旧文案，避免中途删早了影响回归定位。

## 详细回归清单
### 自动化
- [ ] `test/ios_edge_swipe_back_scope_test.dart`
  - 覆盖 `canPop = false` 时热区存在、拖拽只触发提示态、不发生整页位移、阈值触发 `onPopRequested`。
  - 覆盖 `canPop` 动态切换时热区显隐和提示状态重置。
  - 覆盖快速甩手势在禁止态下仍只触发提示逻辑，不直接 pop。
- [ ] `test/widget_test.dart`
  - 更新首页说明文案断言与基本导航断言。
- [ ] `test/no_pop_gesture_material_page_route_test.dart`
  - 若自定义 route 被移除，则删除该测试。
  - 若保留轻量适配 route，则只保留“原生手势可用性前提配置”相关断言，不再测自定义整页动画。

### 手工回归
- [ ] iOS 模拟器
  - 允许态：慢拖、快甩、拖到半程后取消。
  - 禁止态：短拖回弹、长拖触发确认、多次连续触发稳定性。
- [ ] iOS 真机
  - 验证边缘热区宽度、微动效位移幅度、回弹时长是否自然。
  - 验证键盘弹起、`PageView`、`NestedScrollView` 场景下无新冲突。
- [ ] Android / 非 iOS
  - 确认不存在额外左边缘热区，也不引入返回行为回归。

## 验收标准
1. `canPop = true`：左边缘侧滑表现与原生 iOS 一致（整页跟手、展示上一页）。
2. `canPop = false`：拖拽仅有边缘微动效，页面主体不位移，上一页不显示。
3. 禁止态下触发拦截后，不出现“半滑后弹回”的视觉突变。
4. Android 与非 iOS 平台行为不回归。

## 测试计划
1. 自动化测试
   - `canPop = false` 时：边缘热区存在、拖拽不产生整页位移、阈值触发 `onPopRequested`。
   - `canPop` 动态切换时：拦截器显隐正确，动画状态可重置。
2. 手工回归（iOS 模拟器 + 真机）
   - 允许态：慢拖、快甩、半程取消。
   - 禁止态：短拖回弹、长拖触发确认、连续多次拖拽稳定性。

## 风险与对策
1. Flutter 在特定路由组合下原生侧滑手势可能不生效：
   - 对策：先做最小 PoC 验证路由选择；必要时改为自定义轻量路由适配层。
2. 禁止态边缘微动效过强/过弱影响可感知性：
   - 对策：预留可调参数，真机按体验快速迭代。

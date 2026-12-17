# 团队协作与角色产出说明

本项目由 AI Agent 团队按以下角色分工完成。每个角色的产出都落实为
仓库中的具体交付物（而非仅文档描述），对应关系如下。

## Project Manager（需求分析与任务拆分）

- 将需求拆分为：Dashboard、交易管理、分类管理、统计、持久化、
  导航、UI/UX、测试 8 个工作流（见 README「功能一览」与任务顺序）。
- 验收口径：所有统计必须由真实数据动态计算；删除必须二次确认；
  金额禁止浮点运算。这些约束体现在对应测试用例命名与断言中。

## Architect（架构设计与技术选型）

- 三层结构 `data → services → features`（见 `lib/` 目录划分）。
- 技术选型及理由记录在 README「架构说明」：
  Provider + 单 Store、sqflite（测试用 ffi）、fl_chart、整数分金额。
- 可测性设计：`DatabaseFactory` 注入（`lib/data/finance_database.dart`），
  统计/筛选为纯函数（`lib/services/`），使单元与持久化测试无需 UI。

## UI/UX Designer（设计规范）

- 统一设计规范集中在 `lib/core/app_theme.dart`：
  颜色（收入绿 `#1B7F3B` / 支出红 `#C62828`）、间距（4/8/16/24）、
  圆角（卡片 16 / 按钮 12）、Material 3。
- 空态 / 错误态 / 加载态组件：`lib/widgets/common.dart`。
- 收入与支出在全站使用一致且易区分的颜色与 `+/-` 符号。

## Flutter Developer（功能实现）

- `lib/features/` 下四个页面 + 交易表单，全部交互可用，无占位按钮。
- `lib/state/finance_store.dart`：唯一事实来源，保证统计实时同步。
- 分类删除的事务化迁移逻辑：`CategoryRepository.delete`。

## QA Engineer（测试与 Bug 修复）

- 单元测试：`test/core`、`test/services`（金额、统计、筛选）。
- 数据层测试：`test/data`（CRUD、分类删除关联处理）。
- 持久化测试：`test/persistence`（文件库关闭重开、幂等初始化）。
- Widget 测试：`test/widget`（首页统计、新增/编辑/删除确认、
  筛选搜索、空状态、分类管理全流程）。
- 测试过程中实际发现并修复的 Bug 记录在 README「测试与调试记录」。

## Code Reviewer（代码审查）

- 统一代码风格：`dart format` + `flutter analyze` 零告警通过。
- 审查要点落实：无重复金额计算路径（统一走 `Money`/`StatisticsService`）、
  Repository 校验集中（金额>0、分类存在性）、UI 不直接触碰 SQL。
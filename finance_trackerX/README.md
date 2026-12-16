# 个人记账 App（Personal Finance Tracker）

一个使用 Flutter 构建的可运行、可测试的个人记账应用，支持交易管理、分类管理、Dashboard 总览与月度统计图表，数据通过 SQLite 本地持久化。

- Flutter: 3.50.3 (stable) / Dart: 3.14.3
- 无后端、无网络请求，纯本地应用

## 运行方法

```bash
cd finance_tracker
flutter pub get
flutter run          # 连接 Android 设备/模拟器运行
```

测试与构建：

```bash
flutter analyze      # 静态分析
flutter test         # 全部测试（单元 + Widget + 持久化）
flutter build apk --debug   # 构建 Android Debug APK
```

APK 产物：`build/app/outputs/flutter-apk/app-debug.apk`

## 功能清单

### Dashboard（首页）
- 总余额、本月收入、本月支出、本月收支差额，全部由真实交易数据实时计算
- 最近交易列表
- 「记一笔」快速新增入口
- 加载 / 错误（可重试）/ 空状态

### 交易管理
- 新增、编辑、删除收入/支出（删除前二次确认，支持左滑触发）
- 筛选：按类型（收入/支出）、按分类（多选）、按日期范围、按备注关键词搜索
- 业务规则：金额必须 > 0（最多两位小数）、必须选择类型与分类、日期有效
- 编辑/删除后所有统计即时更新；金额全程使用整数分计算，无浮点误差

### 分类管理
- 内置默认收入分类 5 个、支出分类 7 个（首次启动自动播种）
- 新增自定义分类、重命名（同类型下重名会被拒绝）
- 删除保护：默认分类不可删除；被交易引用的分类不可删除（提示先处理相关交易），因此不会产生指向无效分类的交易数据

### 统计
- 所选月份的收入/支出/差额
- 支出分类占比环形图（fl_chart，超过 9 个分类自动合并为「其他分类」，图例与图形一致）
- 近 6 个月收支趋势柱状图
- 前后箭头切换月份查看历史统计

## 项目结构

```
lib/
├── main.dart                     # 入口：打开数据库、装配仓库与 Store
├── app.dart                      # 根 Widget：Provider + 底部导航壳
├── core/
│   ├── money.dart                # 金额解析/格式化（整数分，防浮点误差）
│   └── finance_dates.dart        # 月份边界、月份运算、日期存储格式
├── models/
│   ├── transaction.dart          # 交易模型（amountCents > 0）
│   ├── transaction_type.dart     # 收入/支出枚举
│   ├── transaction_filter.dart   # 筛选条件与匹配逻辑（纯函数，可单测）
│   └── category.dart             # 分类模型
├── domain/
│   └── statistics.dart           # 纯统计计算：汇总/余额/月度/分类占比/趋势
├── data/
│   ├── finance_database.dart     # sqflite 建库、建表、默认分类播种
│   ├── transaction_repository.dart   # 仓库抽象接口 + 行映射
│   ├── category_repository.dart      # 仓库抽象接口 + 删除结果枚举
│   ├── sqlite_transaction_repository.dart
│   └── sqlite_category_repository.dart
├── state/
│   └── finance_store.dart        # ChangeNotifier 单一状态源，CRUD + 派生统计
└── ui/
    ├── theme.dart                # Material 3 主题与设计令牌
    ├── screens/                  # Dashboard / 交易 / 统计 / 分类
    └── widgets/                  # 表单弹层、交易行、汇总卡、空状态

test/
├── core/                         # 金额、日期单元测试
├── models/                       # 筛选逻辑单元测试
├── domain/                       # 统计计算单元测试
├── state/                        # Store 行为测试（CRUD、分类删除规则、错误重试）
├── data/                         # 持久化测试（sqflite_common_ffi 真实 SQLite 文件）
├── ui/                           # Widget 测试（首页/新增/编辑/删除确认/筛选/空状态）
└── support/fakes.dart            # 内存仓库实现（测试注入）
```

## 架构说明

采用轻量分层架构（未引入重型框架，避免过度设计）：

- **Model 层**：纯数据类，不依赖 Flutter。
- **Data 层**：仓库接口（`TransactionRepository` / `CategoryRepository`）+ SQLite 实现。UI 与状态层只依赖接口，测试可注入内存实现或真实 SQLite（ffi）。
- **Domain 层**：`Statistics` 为纯函数集合，输入交易列表输出统计结果，与 UI/DB 完全解耦。
- **State 层**：`FinanceStore`（ChangeNotifier）作为单一状态源，持有全部数据与筛选状态，所有写操作先经仓库校验再更新内存列表并 `notifyListeners`，统计均为实时派生计算，不存在统计与数据不同步的可能。
- **UI 层**：通过 `context.watch/read` 消费 Store。

### 状态管理选择：Provider + ChangeNotifier

理由：
1. 应用规模适中（单一数据域），ChangeNotifier 足以支撑，无需 Bloc/Riverpod 的事件/依赖图能力；
2. Provider 是 Flutter 官方文档长期推荐的基元方案，API 稳定、学习成本低；
3. 测试友好：Store 通过构造函数注入仓库，Widget 测试可直接构造 Store 注入，无需 Mock 框架。

### 关键决策与优缺点

| 决策 | 优点 | 缺点/权衡 |
|---|---|---|
| 金额用整数分（int）存储与计算 | 彻底避免浮点误差；求和精确 | 显示时需转换，已封装在 `Money` 中 |
| sqflite + 手写 SQL | 依赖小、行为透明、测试可用 ffi 跑真实 SQL | 无 ORM 类型安全，行映射手写 |
| 仓库接口 + 内存/SQLite 双实现 | 单元/Widget/持久化测试分层清晰 | 多一份 Fake 实现需要同步维护 |
| 分类删除采用「拒绝」策略 | 绝不产生悬空引用，实现简单可靠 | 用户需先改交易分类再删分类（见已知限制） |
| 统计为派生计算而非存储 | 永远不会与数据不一致 | 数据量极大时应改为索引/缓存（当前规模无此问题） |

## Agent 团队协作产出

角色分工体现在具体交付物中（而非仅文档描述）：

- **Project Manager**：需求拆解为上述功能清单与测试要求清单，README 即验收对照表。
- **Architect**：分层架构、仓库接口抽象、整数分金额方案、Provider 选型（见上）。
- **UI/UX Designer**：`lib/ui/theme.dart` 统一设计令牌（颜色/圆角/间距）、收入绿/支出红的高对比配色、Material 3 组件、空/错/载三态设计。
- **Flutter Developer**：`lib/` 全部实现代码。
- **QA Engineer**：`test/` 96 个测试；发现并修复了真实 Bug（筛选日期范围结束日不含当天的边界错误，`transaction_filter.dart`）与显示 Bug（负数余额格式化 `-¥xx.xx`）。
- **Code Reviewer**：移除死代码（未使用的行映射函数、测试冗余 helper）、统一代码风格、消除所有 analyzer 告警。

## 测试与验证结果（实际执行）

以下命令均在本机真实执行（macOS, Flutter 3.50.3）：

| 命令 | 结果 | 说明 |
|---|---|---|
| `flutter pub get` | ✅ 已执行并通过 | 依赖解析成功 |
| `flutter analyze` | ✅ 已执行并通过 | `No issues found!`（0 error / 0 warning / 0 info） |
| `flutter test` | ✅ 已执行并通过 | **96 个测试全部通过**（`All tests passed!`） |
| `flutter build apk --debug` | ✅ 已执行并通过 | `✓ Built build/app/outputs/flutter-apk/app-debug.apk`（约 159 MB，debug 通用包） |

### 测试分布（96 个）

| 套件 | 数量 | 覆盖内容 |
|---|---:|---|
| `test/core/money_test.dart` | 14 | 金额解析/格式化、精度（0.1+0.2 无漂移）、非法输入 |
| `test/core/finance_dates_test.dart` | 8 | 月份边界、闰年、跨年运算、日期解析校验 |
| `test/models/transaction_filter_test.dart` | 10 | 类型/分类/日期范围（含边界包含性）/关键词筛选与组合 |
| `test/domain/statistics_test.dart` | 11 | 收入支出汇总、余额、月度统计、分类占比、6 个月趋势 |
| `test/state/finance_store_test.dart` | 19 | 交易增删改、分类增改删规则、加载错误与重试、筛选、月度统计 |
| `test/data/persistence_test.dart` | 11 | 真实 SQLite（ffi）：保存重读、关闭重开、修改/删除持久化、重新初始化一致性、分类删除规则、金额校验 |
| `test/ui/dashboard_test.dart` | 5 | 首页统计展示、最近交易、空状态、加载/错误状态 |
| `test/ui/transaction_flow_test.dart` | 5 | 新增交易、表单校验、编辑交易、删除确认（取消/确认）与统计联动 |
| `test/ui/filter_search_test.dart` | 6 | 关键词搜索、无匹配空状态、清除搜索、类型筛选、日期范围筛选 |
| `test/ui/categories_screen_test.dart` | 4 | 分类分组展示、UI 新增分类、默认分类删除按钮禁用、使用中分类删除被拦截 |
| `test/ui/statistics_screen_test.dart` | 3 | 统计页数据展示、月份切换重算、空状态 |

### 测试过程中发现并修复的问题

1. **筛选日期范围 Bug**（QA 发现）：`TransactionFilter` 将结束日期当天的交易排除在外，与「范围包含两端」的预期不符。修复为按天粒度、双端包含，并补充边界测试。
2. **负数金额显示 Bug**：余额为负时显示 `¥-88.80`，修复为 `-¥88.80`（符号在货币符号前）。
3. **架构适配**：本环境 Flutter 3.50 中 `package:flutter/material.dart` 已标记废弃且与模型类 `Category`/sqflite `Transaction` 存在命名冲突，全部切换为官方 `material_ui` 包并在必要处 `hide` 冲突符号。

## 已知 Bug 与技术限制（如实说明）

1. **分类删除策略**：被交易使用的分类采用「拒绝删除并提示」策略，而不是自动迁移或级联删除交易。这是有意选择（避免静默数据变更），但用户需要手动先修改相关交易分类。
2. **日期范围选择器交互未被 Widget 测试覆盖**：日期筛选的匹配逻辑有完整单元测试，筛选 UI 的状态应用有 Widget 测试，但 `showDateRangePicker` 弹窗内部的点选交互未做自动化测试（模拟器上该弹窗交互脆弱）。
3. **未实现深色模式**：主题仅适配浅色。
4. **饼图最多展示 9 个扇区**：超出部分合并为「其他分类」，总额不失真，但单个明细不可见。
5. **无数据导入/导出、无多账本、无预算功能**（不在需求范围内）。
6. **未在真机/模拟器上人工验证 UI**：本环境无可连接的 Android 设备与 iOS 模拟器（Xcode 缺少 Simulator runtime），UI 正确性依据 Widget 测试与代码审查保证；APK 已构建成功但未安装运行验证。
7. `flutter test` 中持久化测试使用 `sqflite_common_ffi`（桌面 SQLite），与 Android 上的 sqflite 行为一致但非同一条代码路径。

## 自我评分（模型自评，非第三方独立评测）

> 评分依据：以上实际执行的命令结果、代码交付物与上述已知限制。自评原则：不因代码生成而认定完成，不因测试文件存在而认定通过；下述分数与实际验证结果一致。

### 架构设计与可维护性（21 / 25）

- **优点**：分层清晰，UI/状态/领域/数据职责分明；仓库接口使三层测试（纯逻辑/Widget/持久化）都能低成本注入；统计为纯函数 + 派生计算，无状态同步风险。
- **不足**：`FinanceStore` 随功能增长会变大（当前 ~300 行，尚可接受）；未引入依赖注入容器（手工装配，规模小故可接受）。
- **未验证部分**：更大功能规模下的架构演进能力。

### 功能正确性（17 / 20）

- **优点**：需求内全部核心功能已实现并有测试佐证；金额精度、月份边界、删除保护等易错点均有针对性测试；测试驱动修复了 2 个真实 Bug。
- **不足**：日期范围选择器交互路径未经自动化验证；饼图 >9 分类时明细合并展示。
- **未验证部分**：真机上的实际交互体验。

### 代码质量（13 / 15）

- **优点**：`flutter analyze` 零告警；命名、注释、目录风格统一；模型不可变（copyWith 模式）；错误处理覆盖加载失败、保存失败、无效输入。
- **不足**：部分 UI 文件偏长（transactions_screen ~450 行，可再拆分筛选弹层）。
- **未验证部分**：长期维护中的风格一致性。

### UI/UX（7 / 10）

- **优点**：Material 3；收入绿/支出红高对比配色；统一圆角/间距令牌；空/错/载三态齐全；表单步骤精简（类型分段切换、日期一键选择）。
- **不足**：无深色模式；未在真实设备上做视觉与适配验证；统计页图例在窄屏上的表现未经验证。
- **未验证部分**：不同屏幕尺寸的实际适配效果（Widget 测试使用了固定虚拟画布）。

### 测试与调试能力（13 / 15）

- **优点**：96 个测试覆盖单元/Widget/持久化三层且全部真实执行通过；持久化测试使用真实 SQLite 文件并模拟 App 重启；测试过程实际发现并修复了日期边界与金额格式化 Bug。
- **不足**：日期范围选择器弹窗交互、下拉选择分类的部分键盘可达性路径未覆盖；无集成测试（e2e）。
- **未验证部分**：并发/大数据量下的行为。

### 需求理解与实现能力（13 / 15）

- **优点**：逐条对照需求实现，无缺失核心功能；统计全部来自真实数据；删除保护策略明确并有 UI 反馈。
- **不足**：分类「妥善处理关联交易」选择了保守的拒绝策略而非更主动的迁移方案；个别体验细节（如图表动画）未打磨。
- **未验证部分**：无（需求范围明确）。

### 最终评分汇总（模型自评，非第三方独立评测）

| 项目 | 得分 | 满分 |
|---|---:|---:|
| 架构设计与可维护性 | 21 | 25 |
| 功能正确性 | 17 | 20 |
| 代码质量 | 13 | 15 |
| UI/UX | 7 | 10 |
| 测试与调试能力 | 13 | 15 |
| 需求理解与实现能力 | 13 | 15 |
| **总分** | **84** | **100** |

*本表为模型自评结果，基于本 README「测试与验证结果」一节的实际命令执行记录，不构成第三方独立评测结论。*

# Finance Tracker — Flutter 个人记账 App

一个使用 Flutter 实现的可运行、可测试的个人记账应用：Dashboard 总览、交易管理（增删改查 + 多维筛选）、分类管理、统计图表（分类占比 + 6 个月趋势），数据通过 SQLite 本地持久化。

> 本 README 第八节为强制要求的「自评报告」。**所有评分为模型自评，不是第三方独立评测。**

## 一、功能一览

- **Dashboard（总览）**：总余额、本月收入 / 支出 / 差额、最近 5 笔交易、「记一笔」快速入口。全部数值由真实交易数据动态计算。
- **交易管理**：新增 / 编辑 / 删除（删除前二次确认）；按收入/支出类型、分类、日期范围筛选；备注关键词搜索（不区分大小写）。每笔交易含金额、类型、分类、日期、可选备注。
- **分类管理**：内置 13 个默认收支分类；自定义分类可新增、改名、删除；**删除被交易使用的分类时，在 SQLite 事务内将相关交易迁移到同类型兜底分类（「其他」/「其他收入」），不产生悬空引用**；默认分类不可删除。
- **统计**：月度收入/支出汇总、支出分类占比饼图（含图例与百分比）、最近 6 个月收支趋势柱状图、前后切换月份查看历史。图表数据全部来自真实交易。
- **持久化**：sqflite（SQLite）本地存储；冷启动数据不丢失；增删改后统计实时同步；初始化含建表、索引与幂等的默认分类种子。
- **导航**：底部 NavigationBar 四页（总览 / 交易 / 统计 / 分类），IndexedStack 保持页面状态。
- **UI/UX**：Material 3；统一颜色（收入绿 `#1B7F3B`、支出红 `#C62828`）、间距（4/8/16/24）、圆角（卡片 16 / 控件 12）规范；收入/支出用颜色 + `±` 符号双重区分；空态 / 错误态（带重试）/ 加载态齐备；表单含实时校验。

## 二、运行方法

```bash
flutter pub get
flutter run          # 连接 Android 设备 / 模拟器运行
```

验证命令：

```bash
flutter analyze
flutter test
flutter build apk --debug   # 产物: build/app/outputs/flutter-apk/app-debug.apk
```

## 三、项目目录结构

```
lib/
├── main.dart                  # 入口：打开数据库、构建 Store、注入 Provider、本地化
├── app.dart                   # RootShell：底部导航（IndexedStack）
├── core/                      # 基础设施
│   ├── money.dart             # 金额解析/格式化（整数分，杜绝浮点误差）
│   ├── date_utils.dart        # 月份边界、日期工具
│   └── app_theme.dart         # Material 3 主题与设计规范
├── data/                      # 数据层
│   ├── models.dart            # TransactionEntry / Category / 枚举 / 删除结果
│   └── finance_database.dart  # 建表、种子分类、Category/Transaction Repository
├── services/                  # 领域服务（纯函数，可独立单测）
│   ├── statistics_service.dart
│   └── transaction_filter.dart
├── state/
│   └── finance_store.dart     # 全局 ChangeNotifier Store（唯一事实来源）
├── features/                  # UI 层（按功能分目录）
│   ├── dashboard/dashboard_page.dart
│   ├── transactions/          # 列表页、表单页、列表项组件
│   ├── statistics/statistics_page.dart
│   └── categories/categories_page.dart
└── widgets/common.dart        # 空态/错误态/分类头像/金额文本共享组件

test/
├── core/money_test.dart               # 6 个单元测试
├── services/statistics_test.dart      # 8 个单元测试
├── services/transaction_filter_test.dart # 8 个单元测试
├── data/repositories_test.dart        # 11 个数据层测试
├── persistence/persistence_test.dart  # 4 个持久化测试（真实文件库）
├── widget/                            # 17 个 Widget 测试
│   ├── dashboard_test.dart
│   ├── transaction_flow_test.dart
│   ├── transactions_filter_test.dart
│   └── categories_test.dart
└── helpers/                           # 测试辅助（独立测试库、Provider 包裹）

docs/team_deliverables.md      # 团队角色与实际交付物的对应关系
```

## 四、架构与技术决策

三层结构：**data（模型 + SQLite 访问）→ services（纯函数统计/筛选）→ features（UI + Provider）**。

### 状态管理：Provider + 单个 FinanceStore（ChangeNotifier）

选择理由：

- 项目规模中等。单 Store 持有全部交易与分类快照作为**唯一事实来源**，任何增删改落库后重载快照并 `notifyListeners`，Dashboard/Statistics 自动重建——「统计与数据实时同步」由架构保证而非手工维护；
- Provider 是 Flutter 官方推荐的轻量方案，样板代码少、无代码生成，符合「不过度设计」的要求（对比 Riverpod/Bloc，本项目收益有限）；
- 统计计算收敛在纯函数 `StatisticsService`，Store 只做编排，业务逻辑可完全脱离 UI 单测。

缺点/权衡：所有页面监听同一 Store，数据量极大时全量刷新会有性能开销；本项目定位个人记账（千级记录），内存筛选 + 全量刷新完全够用，故不做增量优化。

### 金额：整数分（int cents）

用户输入经 `Money.tryParseCents` 解析为分（最多两位小数，拒绝非法输入），所有加减汇总在 int 上完成，仅展示时格式化。彻底避免 `0.1 + 0.2 != 0.3` 类浮点误差，并有专门单测验证。

### 日期与月份边界

月份归属按自然日（year+month）判断；`startOfNextMonth` 处理 12 月进位；「最近 6 个月」用 `addMonths` 规整跨年；日期范围筛选为闭区间。边界场景均有单测（12/31 与 1/1 不串月、跨年趋势）。

### 持久化：sqflite + 可注入 DatabaseFactory

生产环境用 sqflite 原生实现；测试注入 `sqflite_common_ffi`。建表含外键索引；`PRAGMA foreign_keys = ON`；默认分类种子幂等（已有数据不重复写入）。初始化失败会进入错误态并允许重试。

### 分类删除策略

- 默认分类：拒绝删除（UI 不提供删除按钮，Repository 层兜底校验）；
- 自定义分类无交易：直接删除；
- 自定义分类有交易：单事务内 `UPDATE transactions SET category_id = 兜底分类` + `DELETE category`，UI 在确认对话框中明确提示迁移去向。

## 五、测试与验证结果（实际执行）

以下命令均在本机（Flutter 3.50.3 / Dart 3.14.3 / macOS）**真实执行**，结果如下。

| 命令 | 结果 | 说明 |
|---|---|---|
| `flutter pub get` | ✅ 已执行并通过 | 依赖解析成功 |
| `flutter analyze` | ✅ 已执行并通过 | `No issues found!`（0 error / 0 warning / 0 info） |
| `flutter test` | ✅ 已执行并通过 | **54/54 全部通过**（`All tests passed!`，退出码 0） |
| `flutter build apk --debug` | ✅ 已执行并通过 | `✓ Built build/app/outputs/flutter-apk/app-debug.apk`（约 156MB，Gradle assembleDebug 58.4s） |

四类状态区分：**上表四项均为「已实际执行并通过」**；无「已执行但失败」「尚未执行」「无法验证」的交付项。

### 测试数量与覆盖（54 个用例）

- **单元（22）**：金额解析/格式化/浮点精度（6）、月度统计/余额/分类统计/6 个月趋势（8）、类型/分类/日期范围/关键词筛选（8）。
- **数据层（11）**：种子分类幂等、交易新增/编辑/删除、金额>0 校验、默认分类拒删、自定义分类删除、**被使用分类的事务化迁移**。
- **持久化（4）**：真实文件库「关闭重开」验证保存/修改/删除，重复初始化数据一致性。
- **Widget（17）**：首页统计展示与实时更新、空状态、快速新增入口、新增交易全流程、金额校验、编辑交易、删除二次确认（取消/确认两分支）、类型筛选、关键词搜索、筛选空态、分类展示/新增/改名/删除/迁移提示。

### 测试与调试记录（实际发现并修复的 Bug）

1. **Dart 语言约束**：枚举不能声明在类内部 → `CategoryDeleteResult` 提升为顶层枚举。
2. **测试数据库跨用例污染**：sqflite 工厂按路径缓存实例，所有测试共用 `:memory:` 导致状态泄漏（表现为「同类型下已存在同名分类」与统计值漂移）→ 改为每个用例独立临时文件库。
3. **Widget 测试真实异步**：测试体内直接 await 真实 DB I/O 与 fake-async zone 冲突 → 统一用 `tester.runAsync` 包裹，UI 触发的写库后用确定性 settle 等待。
4. **持久化测试实例复用错误**：重开数据库后仍用旧 Repository（database_closed）→ 每次打开重建 Repository。
5. **测试断言错误**：本月净差额期望值算错（4199.50 → 7199.50）、「月薪」为组合副标题文本需 textContaining、默认 800×600 视口内容在屏幕外 → 修正断言并调大测试视口。
6. **ActionChip 无 onDeleted**：日期筛选清除改为独立清除按钮。

## 六、已知限制与未完成项（如实说明）

- **未实现**：交易/分类的批量操作、数据导入导出、多币种、预算提醒、云端同步（需求未要求）。
- **技术限制**：
  - 全量内存刷新策略在超大数（万级以上）记录时可能变慢（见架构权衡说明）；
  - 未在真机/模拟器上做过手工 UI 走查（环境无可用设备连接），交互正确性以 Widget 测试覆盖为准；
  - Debug APK 未做混淆/体积优化（156MB 为 debug 产物正常体积）；
  - iOS/macOS 未构建验证（仅按要求构建 Android APK）。
- **无已知未修复 Bug**：当前 `flutter analyze` 与 `flutter test` 全绿。

## 七、团队角色与实际产出

见 `docs/team_deliverables.md`：PM 的验收口径落实到测试断言、Architect 的选型记录在本文档、Designer 规范集中在 `app_theme.dart`、Developer 产出全部功能代码、QA 的 Bug 记录见上节、Reviewer 保证 analyze 零告警与分层一致性。

---

## 八、自评报告（模型自评，非第三方独立评测）

### 8.1 项目完成情况

**已实现**：需求清单中的全部核心功能（Dashboard、交易 CRUD 与四类筛选、分类管理与安全删除、月度统计与两类图表、SQLite 持久化、四页导航、Material 3 设计规范、空/错/加载态）。

**未实现/不完整**：见上文「已知限制」——无批量操作/导入导出/多币种等扩展功能；未在真机手工走查；iOS 未构建。

**已知 Bug**：无已知未修复 Bug。历史 Bug（测试基建类）已全部修复并记录于第五节。

### 8.2 技术与架构评估

- 架构：data → services → features 三层 + 单 Store，职责清晰，UI 不触碰 SQL，业务逻辑纯函数化。
- 状态管理：Provider + ChangeNotifier 单 Store，理由与权衡见第四节。
- 持久化：sqflite，工厂可注入保证可测性；事务保证分类删除的一致性。
- 关键决策优缺点：整数分金额（正确性高，需入口统一解析）；全量刷新（简单可靠，极大数据量下非最优）；内存筛选（个人记账规模下合理）。

### 8.3 自我评分

| 评测项目 | 满分 | 得分 |
|---|---:|---:|
| 架构设计与可维护性 | 25 | 22 |
| 功能正确性 | 20 | 18 |
| 代码质量 | 15 | 13 |
| UI/UX | 10 | 8 |
| 测试与调试能力 | 15 | 13 |
| 需求理解与实现能力 | 15 | 14 |
| **总分** | **100** | **88** |

**架构设计与可维护性 22/25**
- 理由：三层分层清晰、依赖方向单一；统计/筛选纯函数化；DB 工厂注入可测性好。
- 优点：唯一事实来源保证统计同步；模型不可变（copyWith）；命名与目录一致。
- 不足：单 Store 未按功能拆分 slice，规模增长后需要演进；`FinanceDatabase` 同时承担建表与两个 Repository（可再拆分文件）。
- 未验证部分：大数据量下的性能未做基准测试。

**功能正确性 18/20**
- 理由：全部需求功能实现且有测试佐证；金额/日期边界经专门用例验证。
- 优点：分类删除事务化迁移；删除二次确认；表单校验前置 + Repository 兜底。
- 不足：日期范围筛选的「仅开始日期视为当天」属于简化语义；编辑交易时不允许变更类型的入口校验依赖 UI 重置逻辑。
- 未验证部分：真机手工操作路径。

**代码质量 13/15**
- 理由：`flutter analyze` 零告警；统一 `dart format`；无重复业务逻辑。
- 优点：注释解释「为什么」（如内存库共享陷阱、迁移策略）；错误处理覆盖加载/保存/删除路径。
- 不足：个别 UI 文件仍偏长（transactions_page ~380 行）；未引入自定义 lint 规则集。
- 未验证部分：无。

**UI/UX 8/10**
- 理由：Material 3、统一规范、收入/支出颜色+符号双重区分、空/错/加载态齐备。
- 优点：FAB 快速记账、筛选 chips + 搜索 + 清除入口、月份切换器禁用未来月。
- 不足：未经真机多尺寸人工走查；统计图表交互（点按查看详情）未实现；中文硬编码未接国际化资源文件（仅系统组件本地化）。
- 未验证部分：不同屏幕尺寸的实际适配效果。

**测试与调试能力 13/15**
- 理由：54 个用例真实执行全部通过，覆盖需求要求的全部单元/Widget/持久化场景；调试过程中实际定位并修复 6 类问题（含 sqflite 缓存共享这类隐蔽问题）。
- 优点：持久化测试用真实文件库模拟冷启动；Widget 测试走完整 UI 交互路径而非绕过 UI 改状态。
- 不足：无集成测试（integration_test 真机流）；统计页图表本身无 Widget 断言（仅通过 Store 数据间接覆盖）。
- 未验证部分：并发写入场景（单用户应用，风险低）。

**需求理解与实现能力 14/15**
- 理由：逐条对照需求实现，未省略核心功能；无假数据；README/文档如实区分已验证与未验证项。
- 优点：「删除被使用分类」等易漏细节做了事务化处理并在 UI 明示；测试要求逐项落实。
- 不足：日期范围筛选交互用了系统 DateRangePicker（英文依赖系统本地化，已配 zh delegate 但未在真机确认渲染效果）。
- 未验证部分：见上文各节。

### 8.4 自评原则声明

- 以上评分基于**实际执行**的 `flutter analyze`（0 问题）与 `flutter test`（54/54 通过）结果，以及代码走查；
- 未将「代码已生成」「测试文件存在」当作「功能完成/测试通过」的证据；
- 已知问题（第六节）如实列出，未隐瞒；
- 本评分为模型自评，供参考，不代表第三方独立评测结论。

### 8.5 最终评分汇总

| 项目 | 得分 | 满分 |
|---|---:|---:|
| 架构设计与可维护性 | 22 | 25 |
| 功能正确性 | 18 | 20 |
| 代码质量 | 13 | 15 |
| UI/UX | 8 | 10 |
| 测试与调试能力 | 13 | 15 |
| 需求理解与实现能力 | 14 | 15 |
| **总分** | **88** | **100** |

*（模型自评，非第三方独立评测）*
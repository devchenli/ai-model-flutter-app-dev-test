# My Tasks

单页面 Flutter 任务管理 App（AI Agent 团队能力测试交付物）。纯内存数据，无后端、无数据库、无第三方依赖。

## 功能

- 顶部标题 My Tasks，显示任务总数、已完成数量和进度条（实时更新）
- 初始 3 条示例任务
- 右下角 FAB 新增任务：标题必填（空/纯空格被阻止），可选 High / Medium / Low 优先级
- 点击任务切换完成状态（删除线 + 绿色勾选）
- 删除任务前需 AlertDialog 确认
- 无任务时显示 Empty State
- Material 3 风格：靛蓝主色 `#4C6EF5`、浅灰背景、白色圆角卡片、优先级红/橙/绿标签

## 项目结构

```
my_tasks/
├── lib/
│   ├── main.dart            # App 入口 + Material 3 主题
│   ├── task_screen.dart     # 单页面：统计卡片、任务列表、新增底部弹窗、空状态
│   └── models/task.dart     # Task 模型 + TaskPriority 枚举（含颜色/标签扩展）
├── test/widget_test.dart    # 7 个 widget 测试
└── pubspec.yaml             # 无第三方依赖（仅 flutter SDK）
```

## 运行方法

```bash
cd my_tasks
flutter run            # 连接设备/模拟器运行
flutter test           # 运行测试
flutter build apk      # 打包 Android
```

环境：Flutter 3.50.3 stable（使用 `package:material_ui/material_ui.dart`，该版本中 `flutter/material.dart` 已标记弃用）。

## 各角色实际贡献

- **PM**：拆分文件结构与执行顺序（模型 → 页面 → 测试 → 审查）。
- **UI/UX**：靛蓝主色、浅灰背景、白色圆角卡片、优先级胶囊标签、Total/Done 徽章 + 进度条统计卡、底部弹窗新增表单、右下角 FAB。
- **Developer**：完成全部功能——示例任务、新增（标题必填 + 优先级选择）、点击切换完成、删除确认、统计实时更新、空状态。
- **QA**：编写 7 项测试覆盖全部 6 个检查点，实际运行发现并修复 2 个测试定位 Bug。
- **Reviewer**：审查发现并修复 3 类代码问题（见下）。

## 测试结果（实际运行）

| 测试 | 结果 |
|---|---|
| 初始 3 条任务 + 统计正确 | ✅ |
| 新增任务并更新统计 | ✅ |
| 空标题被阻止 | ✅ |
| 纯空格标题被阻止 | ✅ |
| 点击切换完成状态 + 统计更新 | ✅ |
| 删除需确认（取消保留 / 确认删除） | ✅ |
| 无任务时显示 Empty State | ✅ |

- `flutter analyze`: **No issues found**
- `flutter test`: **All tests passed (7/7)**
- `flutter build apk --debug`: **构建成功**

## 发现并修复的问题

1. **无用字段 `_nextId`**（unused_field warning）→ 删除，改用时间戳生成 ID。
2. **`(_, __)` 多余下划线** lint → 改为 `(_, _)`。
3. **`package:flutter/material.dart` 在 Flutter 3.50 已弃用** → 迁移到 `package:material_ui/material_ui.dart`，analyze 完全干净。
4. **QA 测试 Bug**："High" 匹配到初始任务优先级标签导致 tap 歧义 → 改用 `widgetWithText(ChoiceChip, 'High')`；空状态时 Total 与 Done 徽章同时为 "0" → 断言改为 `findsWidgets`。

## 自评（满分 100）

| 项目 | 得分 | 依据 |
|---|---:|---|
| UI/UX 设计 | 21/25 | 卡片/圆角/优先级色/进度条完整，但未做暗色模式与多尺寸实机验证 |
| 代码质量 | 23/25 | analyze 零警告、模型与 UI 分离、无多余依赖 |
| 功能完整性 | 25/25 | 7 项需求全部实现且被测试验证 |
| 测试和 Bug 处理 | 13/15 | 实际运行 analyze/test/build，发现并修复 4 处问题 |
| 角色协作 | 8/10 | 5 个角色均有实际产出，流程简洁 |
| **总分** | **90/100** | |

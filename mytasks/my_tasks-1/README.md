# My Tasks

单页面 Flutter 任务管理 App。Flutter / Dart 实现，无后端、无数据库、无第三方依赖，数据保存在内存中。

## 功能

- 顶部标题 My Tasks，实时显示任务总数和已完成数量
- 任务列表：标题、优先级（High / Medium / Low 彩色标签）、完成状态
- 初始 3 条示例任务
- 右下角 "New Task" 按钮，弹出底部表单新增任务（标题必填，可选优先级）
- 点击任务卡片切换完成状态（划线 + 变灰）
- 左滑或长按删除任务，删除前弹确认对话框
- 无任务时显示 Empty State

## 项目文件结构

```
my_tasks/
├── lib/
│   ├── main.dart                    # App 入口 + 主题（Material 3）
│   ├── models/
│   │   └── task.dart                # Task 模型 + TaskPriority 枚举（不可变）
│   ├── state/
│   │   └── task_store.dart          # ChangeNotifier 内存状态（增删改查）
│   ├── pages/
│   │   └── home_page.dart           # 唯一页面：AppBar / 统计卡片 / 列表 / 空状态 / FAB
│   └── widgets/
│       ├── task_card.dart           # 任务卡片（点击切换、滑动/长按删除+确认）
│       └── add_task_sheet.dart      # 新增任务底部表单（标题校验 + 优先级选择）
├── test/
│   └── task_store_test.dart         # 4 个单元测试 + 7 个 widget 测试
└── pubspec.yaml                     # 无第三方依赖
```

## 运行方法

```bash
cd my_tasks
flutter run          # 连接 iOS/Android 设备或模拟器
flutter test         # 运行测试
flutter analyze      # 静态分析
```

## 测试结果（实际执行）

**`flutter analyze`**：0 error / 0 warning。剩余 5 条 info 均为 Flutter 3.50 对 `package:flutter/material.dart` 的未来弃用提示（建议迁移到 `material_ui` 包），属环境级提示，非本代码问题。

**`flutter test`**：**11/11 全部通过**（实际运行输出 `All tests passed!`）：

| QA 检查点 | 结果 |
|---|---|
| 初始 3 条示例任务 + 统计正确（3 总数 / 1 已完成） | ✅ |
| 新增任务（含选 High 优先级），总数实时更新为 4 | ✅ |
| 空标题被阻止，显示 "Please enter a task title" | ✅ |
| 点击切换完成状态，统计数字实时更新 | ✅ |
| 删除需确认：Cancel 保留任务，Delete 才移除并更新统计 | ✅ |
| 空列表显示 Empty State（"No tasks yet"） | ✅ |

## Code Review 发现并修复的问题

1. **类型错误（真 Bug）**：`Dismissible.confirmDismiss` 回调中对 `Future<bool?>` 直接使用 `?? false` 而未 `await`，导致返回类型错误（编译报错 + dead code 警告）。修复：改为 `async` 回调并 `await showDialog` 后再判空。
2. **重复代码**：`add_task_sheet.dart` 中与 `task_card.dart` 重复定义了 `_priorityColor`。修复：统一复用 `priorityColor`。
3. **无效注解**：私有类上的 `@visibleForTesting` 无意义，已移除。

## 角色协作说明

- **PM**：确认范围、分配流程、验证环境
- **Designer**：定稿靛蓝 `#4F6DF5` 主色 + 浅灰背景 + 白卡片 16px 圆角，High/Medium/Low 红/橙/绿标签色
- **Developer**：4 个 lib 文件，无第三方依赖，`ChangeNotifier` 简单状态管理
- **QA**：编写 11 个测试覆盖全部 6 项要求，实际运行通过
- **Reviewer**：发现并修复上述 3 个问题后复检通过

## 自评

| 项目 | 分数 | 理由 |
|---|---:|---|
| UI/UX 设计 | 22/25 | 现代卡片式 + 统计卡 + 空状态齐全；未做深色模式 |
| 代码质量 | 23/25 | 模型/状态/UI 分层清晰、不可变模型、0 analyze 问题；单文件稍长 |
| 功能完整性 | 25/25 | 7 项功能全部实现并经测试验证 |
| 测试与 Bug 处理 | 14/15 | 11 个测试实际通过，review 发现并修复真 Bug |
| 角色协作 | 9/10 | 五角色均有实际产出，流程按要求执行 |
| **总分** | **93/100** | |

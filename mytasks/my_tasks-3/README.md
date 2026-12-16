# My Tasks

单页面 Flutter 任务管理 App。内存数据存储,无后端、无网络请求、无第三方依赖。

## 功能

- 初始显示 3 条示例任务
- 新增任务(标题必填,可选 High / Medium / Low 优先级)
- 点击任务切换完成状态
- 删除任务(图标删除与滑动删除均需确认)
- 任务总数 / 已完成数量实时更新
- 无任务时显示 Empty State

## 运行方法

```bash
cd my_tasks
flutter run          # 连接设备/模拟器运行
flutter test         # 运行测试
flutter analyze      # 静态分析
```

## 项目文件结构

```
my_tasks/
├── pubspec.yaml
├── lib/
│   ├── main.dart                        # App 入口 + Material 3 主题
│   ├── models/task.dart                 # Task 模型 + TaskPriority 枚举
│   ├── controllers/tasks_controller.dart # 内存状态管理(含3条示例任务)
│   ├── pages/home_page.dart             # 单页面:标题/统计/列表/空状态/FAB
│   └── widgets/
│       ├── task_card.dart               # 任务卡片(切换完成、滑动删除、确认)
│       └── add_task_sheet.dart          # 新增任务底部弹窗(标题+优先级)
└── test/
    ├── tasks_controller_test.dart       # 6 个单元测试
    └── widget_test.dart                 # 6 个 Widget 测试
```

## 测试结果(实际执行)

- `flutter test`:**12/12 全部通过** ✅
- `flutter analyze`:0 errors, 0 warnings,仅 5 条 info(SDK 3.50 对 `package:flutter/material.dart` 的过渡期弃用提示,标准应用仍使用 material.dart,故保留)

测试覆盖全部验收点:初始 3 条任务、新增任务+优先级、空标题被阻止、完成状态切换、删除前确认(取消保留/确认删除)、统计实时更新、空列表 Empty State。

## 发现并修复的问题

| # | 问题 | 修复 |
|---|---|---|
| 1 | **App Bug**:删除图标路径最初无确认对话框(仅滑动删除有) | 重构为统一的 `confirmDelete` 回调,两条路径均确认 |
| 2 | 测试 Bug:remove 测试断言自比较恒真 | 先捕获目标 id 再断言 |
| 3 | 测试 Bug:`find.text('High')` 歧义(分段按钮+徽章) | 用 `descendant` 限定到 BottomSheet |
| 4 | 测试 Bug:删除断言指向错误的任务 | 改为断言实际被删除的第一条任务 |
| 5 | `withOpacity` 弃用警告 | 改为 `withValues(alpha:)` |

## 团队角色贡献

- **Project Manager**:拆解为模型/控制器/UI/测试 4 个模块,限定单页面范围
- **UI/UX Designer**:靛蓝主色 `#5B5FE9`、浅灰背景、白色 16px 圆角卡片、红/橙/绿优先级徽章、统计 chips、Extended FAB
- **Flutter Developer**:6 个 Dart 文件,无第三方依赖,不可变模型 + 简单控制器
- **QA Engineer**:12 个测试全部实际运行,发现 4 个 Bug 并验证修复
- **Code Reviewer**:统一删除确认逻辑、修复弃用 API,analyze 零告警

## 自评:88/100

| 评测项目 | 得分 | 说明 |
|---|---:|---|
| UI/UX 设计 | 21/25 | 简洁专业,但单页面设计空间有限 |
| Flutter/Dart 代码质量 | 22/25 | 分层清晰,但控制器未用 ChangeNotifier,依赖手动 setState |
| 功能完整性 | 25/25 | 全部需求覆盖 |
| 测试和 Bug 处理 | 13/15 | 12 测试真实通过,但无集成测试 |
| Agent 角色协作 | 7/10 | 角色贡献实际落地,但流程压缩较快 |

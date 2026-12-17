import 'package:intl/intl.dart';

/// 金额工具：内部统一使用「整数分」存储与计算，彻底避免浮点精度问题。
///
/// - 解析：只接受形如 `12`、`12.3`、`12.34`、`.5` 的非负十进制字符串，
///   小数位最多 2 位。
/// - 计算：所有加减汇总均在 int（分）上完成，最后一步才格式化为字符串。
class Money {
  Money._();

  static final RegExp _pattern = RegExp(r'^(\d+(\.\d{1,2})?|\.\d{1,2})$');

  /// 将用户输入的金额字符串解析为「分」。
  /// 非法输入（空串、负号、超过 2 位小数、非数字）返回 null。
  static int? tryParseCents(String raw) {
    final input = raw.trim();
    if (input.isEmpty || !_pattern.hasMatch(input)) return null;

    final dot = input.indexOf('.');
    final intPartStr = dot < 0 ? input : input.substring(0, dot);
    final fracPartStr = dot < 0 ? '' : input.substring(dot + 1);

    final intPart = intPartStr.isEmpty ? 0 : int.parse(intPartStr);
    final fracPart =
        fracPartStr.isEmpty ? 0 : int.parse(fracPartStr.padRight(2, '0'));

    if (intPart > 99999999) return null; // 防止异常大的输入
    return intPart * 100 + fracPart;
  }

  /// 校验输入是否 represent 一个大于 0 的金额。
  static bool isValidPositiveAmount(String raw) {
    final cents = tryParseCents(raw);
    return cents != null && cents > 0;
  }

  /// 将「分」格式化为带千分位的金额字符串，如 `1,234.50`。
  static String format(int cents) {
    final formatter = NumberFormat('#,##0.00', 'en_US');
    final sign = cents < 0 ? '-' : '';
    return '$sign${formatter.format(cents.abs() / 100)}';
  }

  /// 带符号显示：收入 `+12.00`、支出 `-12.00`。
  static String formatSigned(int cents, {required bool positive}) {
    final sign = positive ? '+' : '-';
    return '$sign${format(cents.abs())}';
  }
}

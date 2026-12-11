import 'package:flutter/material.dart';

const kPrimary = Color(0xFF1769AA);

/// إجمالي الصيانة = المصنعية + القطع (لازم الجدول يكون اسمه r)
const repairTotalSql =
    'IFNULL(r.labor_cost, 0) + IFNULL((SELECT SUM(quantity * price_at_replacement) FROM repair_parts WHERE repair_id = r.id), 0)';

/// يحوّل الأرقام العربية لإنجليزية
String digits(String s) => s
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return '${c - (c >= 0x06F0 ? 0x06F0 : 0x0660)}';
    })
    .replaceAll('٫', '.')
    .replaceAll(RegExp('[,٬]'), '')
    .trim();

/// 1234567 -> 1,234,567
String money(Object? n) => ((n as num?) ?? 0)
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

/// 900.0 -> "900" و 12.5 -> "12.5"
String num2str(Object? n) {
  final v = (n as num?) ?? 0;
  return v == v.roundToDouble() ? '${v.toInt()}' : '$v';
}

String dateOnly(Object? d) => d.toString().split('T').first;

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String message,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('حذف', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
  return ok == true;
}

Widget appField({
  required String label,
  required TextEditingController controller,
  required IconData icon,
  TextInputType? keyboard,
  int maxLines = 1,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}
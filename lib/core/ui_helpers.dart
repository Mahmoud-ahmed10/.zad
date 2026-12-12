import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'theme.dart';

/// رسالة قصيرة محفّزة (لا تُستخدم للّوم أبداً)
void toast(String title, String message) {
  try {
    Get.closeAllSnackbars();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.darkGreen,
      colorText: Colors.white,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      borderRadius: 16,
      duration: const Duration(seconds: 3),
      icon: const Icon(Icons.auto_awesome, color: AppColors.gold),
      shouldIconPulse: false,
    );
  } catch (_) {
    // لا يوجد Overlay متاح بعد (مثلاً أثناء الإقلاع)
  }
}

/// مربع حوار لإدخال رقم
Future<int?> askNumber({
  required String title,
  String? hint,
  int? initial,
  int min = 0,
  int max = 100000,
}) async {
  final ctrl = TextEditingController(text: initial?.toString() ?? '');
  final result = await Get.dialog<int>(
    AlertDialog(
      backgroundColor: Get.context!.z.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            final v = int.tryParse(_normalizeDigits(ctrl.text.trim()));
            if (v == null) return;
            Get.back(result: v.clamp(min, max));
          },
          child: const Text('تأكيد'),
        ),
      ],
    ),
  );
  return result;
}

/// مربع حوار لتأكيد إجراء
Future<bool> confirmDialog(String title, String message, {String okLabel = 'تأكيد'}) async {
  final r = await Get.dialog<bool>(
    AlertDialog(
      backgroundColor: Get.context!.z.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () => Get.back(result: true), child: Text(okLabel)),
      ],
    ),
  );
  return r ?? false;
}

/// تحويل الأرقام العربية-الهندية المُدخلة إلى لاتينية للتحليل
String _normalizeDigits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = ar.indexOf(ch);
    b.write(i >= 0 ? i.toString() : ch);
  }
  return b.toString();
}

String normalizeDigits(String s) => _normalizeDigits(s);

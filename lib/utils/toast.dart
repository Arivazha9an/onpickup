// utils/toast.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:overlay_support/overlay_support.dart';

enum ToastType { success, error, info, warning }

void showAppToast(String message, {ToastType type = ToastType.info}) {
  final context = Get.context!;
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  final bgColor = isDark ? const Color(0xFF1C1E21) : Colors.white;
  final textColor = isDark ? const Color(0xFFE8EAED) : Colors.black87;
  final borderColor = theme.dividerColor;
  final config = _toastConfig(type);

  showOverlayNotification(
        (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center, // ✅ center align
            children: [
              Material(
                color: Colors.transparent,
                child: Container(
                  // ✅ content width மட்டும் — no horizontal padding stretch
                  constraints: const BoxConstraints(
                    maxWidth: 280, // max width limit
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(30), // ✅ pill shape
                    border: Border.all(
                      color: borderColor.withOpacity(0.15),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min, // ✅ hug content
                    children: [
                      // ICON BOX
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: config.color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Icon(config.icon, color: config.color, size: 14),
                      ),
                      const SizedBox(width: 8),
                      // TEXT
                      Flexible(
                        child: Text(
                          message,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
    duration: const Duration(seconds: 3),
    position: NotificationPosition.top,
  );
}

class _ToastConfig {
  final Color color;
  final IconData icon;
  const _ToastConfig(this.color, this.icon);
}

_ToastConfig _toastConfig(ToastType type) {
  switch (type) {
    case ToastType.success:
      return const _ToastConfig(Color(0xFF34C07A), Icons.check_circle_outline_rounded);
    case ToastType.error:
      return const _ToastConfig(Color(0xFFE05252), Icons.error_outline_rounded);
    case ToastType.warning:
      return const _ToastConfig(Color(0xFFFFA500), Icons.warning_amber_rounded);
    case ToastType.info:
      return const _ToastConfig(Color(0xFF60A5FA), Icons.info_outline_rounded);
  }
}
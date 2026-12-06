import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// ป้ายทรงพิลพื้นหลังม่วงอ่อน ใช้แสดงราคา/สถานะสั้น ๆ
class PillBadge extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? textColor;
  final IconData? icon;

  const PillBadge({
    super.key,
    required this.text,
    this.background,
    this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? AppColors.primarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor ?? AppColors.primary),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: textColor ?? AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import '../../core/theme/app_colors.dart';

/// Reusable section header with icon, title, and "View All" button
class SectionHeader extends StatelessWidget {
  final String title;
  final HeroIcons? icon;
  final IconData? materialIcon;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback? onViewAll;
  final String viewAllText;

  const SectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.materialIcon,
    this.iconColor = AppColors.primary500,
    this.iconBackground = AppColors.primary50,
    this.onViewAll,
    this.viewAllText = 'عرض الكل',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: icon != null
                      ? HeroIcon(icon!, size: 20, color: iconColor)
                      : Icon(materialIcon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    title,
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.neutral800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    viewAllText,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: AppColors.primary500,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

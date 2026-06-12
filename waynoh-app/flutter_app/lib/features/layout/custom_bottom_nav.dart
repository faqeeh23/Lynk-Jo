import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:heroicons/heroicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decorations.dart';
import '../../../core/theme/app_text_styles.dart';

class CustomBottomNav extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const CustomBottomNav({super.key, required this.navigationShell});

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70.h,
      margin: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 20.h),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: AppDecorations.shadowLarge,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _NavBarItem(
              icon: HeroIcons.user,
              label: "حسابي",
              index: 4,
              currentIndex: navigationShell.currentIndex,
              onTap: () => _goBranch(4),
            ),
            _NavBarItem(
              icon: HeroIcons.chatBubbleLeftRight,
              label: "الرسائل",
              index: 3,
              currentIndex: navigationShell.currentIndex,
              onTap: () => _goBranch(3),
            ),

            _NavBarItem(
              icon: HeroIcons.buildingStorefront,
              label: "المتاجر",
              index: 2,
              currentIndex: navigationShell.currentIndex,
              onTap: () => _goBranch(2),
            ),

            _NavBarItem(
              icon: HeroIcons.squares2x2,
              label: "الأقسام",
              index: 1,
              currentIndex: navigationShell.currentIndex,
              onTap: () => _goBranch(1),
            ),
            _NavBarItem(
              icon: HeroIcons.home,
              label: "الرئيسية",
              index: 0,
              currentIndex: navigationShell.currentIndex,
              onTap: () => _goBranch(0),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final HeroIcons icon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = index == currentIndex;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                HeroIcon(
                  icon,
                  style:
                      isSelected ? HeroIconStyle.solid : HeroIconStyle.outline,
                  color:
                      isSelected ? AppColors.primary600 : AppColors.neutral400,
                  size: 24.sp,
                ),
                if (isSelected)
                  Positioned(
                    top: -8.h,
                    right: 0,
                    left: 0,
                    child: Center(
                      child: Container(
                        width: 4.w,
                        height: 4.h,
                        decoration: const BoxDecoration(
                          color: AppColors.primary600,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              style: AppTextStyles.captionSmall(
                color: isSelected ? AppColors.primary600 : AppColors.neutral400,
              ).copyWith(
                fontSize: 10.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}



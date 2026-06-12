import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'custom_bottom_nav.dart';
import 'custom_drawer.dart';
import '../../../core/theme/app_colors.dart';

class MainLayout extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayout({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // Crucial for floating navbar effect
      backgroundColor: AppColors.neutral50,

      // Global Drawer
      // Note: We use endDrawer for RTL layout (Right Side Drawer)
      endDrawer: const CustomDrawer(),

      body: navigationShell,

      bottomNavigationBar: CustomBottomNav(navigationShell: navigationShell),
    );
  }
}

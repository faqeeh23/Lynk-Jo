import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/home_config_model.dart';
import '../../core/theme/app_colors.dart';
import 'providers/home_config_admin_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AdminHomeConfigScreen extends ConsumerStatefulWidget {
  const AdminHomeConfigScreen({super.key});

  @override
  ConsumerState<AdminHomeConfigScreen> createState() =>
      _AdminHomeConfigScreenState();
}

class _AdminHomeConfigScreenState extends ConsumerState<AdminHomeConfigScreen> {
  Map<String, SectionConfig>? _editedSections;
  bool _hasChanges = false;

  // Section names in Arabic
  final Map<String, String> _sectionNames = {
    'categories': 'شريط الفئات',
    'featured_stores': 'المتاجر المميزة',
    'banners': 'اللافتات الإعلانية',
    'flash_sales': 'العروض السريعة',
    'new_arrivals': 'أحدث المنتجات',
    'trending': 'المنتجات الرائجة',
  };

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(adminHomeConfigProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Stack(
          children: [
            // 1. Background Mesh Gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF3F4F6), // Neutral 100
                      Color(0xFFE5E7EB), // Neutral 200
                    ],
                  ),
                ),
              ),
            ),
            // Decorative Blob 1
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryColor.withValues(alpha: 0.05),
                ),
              ),
            ),

            // 2. Content
            SafeArea(
              child: Column(
                children: [
                  // Custom Header
                  _buildHeader(context),

                  Expanded(
                    child: configAsync.when(
                      data: (config) {
                        _editedSections ??= Map.from(config.sections);

                        return ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 80),
                          physics: const BouncingScrollPhysics(),
                          children: [
                            // Info card
                            Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                color: AppColors.primary50,
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: AppColors.primaryColor
                                      .withValues(alpha: 0.1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const HeroIcon(
                                    HeroIcons.informationCircle,
                                    color: AppColors.primaryColor,
                                    size: 24,
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Text(
                                      'تحكم في الأقسام المعروضة في الصفحة الرئيسية للتطبيق. يمكنك تفعيل أو تعطيل الأقسام حسب الحاجة.',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.sp,
                                        height: 1.5,
                                        color: AppColors.primaryColor
                                            .withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 24.h),

                            Text(
                              'الأقسام',
                              style: GoogleFonts.cairo(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.neutral800,
                              ),
                            ),
                            SizedBox(height: 16.h),

                            // Sections list
                            ..._buildSectionsList(),
                          ],
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, stack) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const HeroIcon(HeroIcons.exclamationCircle,
                                size: 60, color: AppColors.errorColor),
                            SizedBox(height: 16.h),
                            Text(
                              'حدث خطأ في تحميل الإعدادات',
                              style: GoogleFonts.cairo(
                                  color: AppColors.errorColor,
                                  fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 16.h),
                            ElevatedButton(
                              onPressed: () =>
                                  ref.refresh(adminHomeConfigProvider),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryColor,
                                foregroundColor: Colors.white,
                              ),
                              child: Text('إعادة المحاولة',
                                  style: GoogleFonts.cairo()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: _hasChanges
            ? FloatingActionButton.extended(
                onPressed: _saveChanges,
                backgroundColor: AppColors.primaryColor,
                icon: const HeroIcon(HeroIcons.check, color: Colors.white),
                label: Text(
                  'حفظ التغييرات',
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold, color: Colors.white),
                ),
              )
            : FloatingActionButton(
                onPressed: _showResetDialog,
                backgroundColor: AppColors.warningColor,
                tooltip: 'إعادة التعيين',
                child: const HeroIcon(HeroIcons.arrowPath, color: Colors.white),
              ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const HeroIcon(HeroIcons.arrowRight, size: 20),
              color: AppColors.neutral800,
              onPressed: () => context.pop(),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تكوين الصفحة الرئيسية',
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neutral900,
                  ),
                ),
                Text(
                  'إدارة ترتيب وظهور الأقسام',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.neutral500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSectionsList() {
    if (_editedSections == null) return [];

    // Sort by order
    final sortedEntries = _editedSections!.entries.toList()
      ..sort((a, b) => a.value.order.compareTo(b.value.order));

    return sortedEntries.map((entry) {
      final sectionKey = entry.key;
      final config = entry.value;
      final displayName = _sectionNames[sectionKey] ?? sectionKey;

      return Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: config.enabled
                ? AppColors.primaryColor.withValues(alpha: 0.2)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: SwitchListTile(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          value: config.enabled,
          onChanged: (value) {
            setState(() {
              _editedSections![sectionKey] = SectionConfig(
                enabled: value,
                order: config.order,
              );
              _hasChanges = true;
            });
          },
          title: Text(
            displayName,
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral900,
            ),
          ),
          subtitle: Text(
            'التسلسل: ${config.order}',
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              color: AppColors.neutral500,
            ),
          ),
          secondary: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color:
                  config.enabled ? AppColors.primary50 : AppColors.neutral100,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: HeroIcon(
              _getSectionIcon(sectionKey),
              color: config.enabled
                  ? AppColors.primaryColor
                  : AppColors.neutral400,
              size: 22,
            ),
          ),
          // activeColor: AppColors.primaryColor,
        ),
      );
    }).toList();
  }

  HeroIcons _getSectionIcon(String sectionKey) {
    switch (sectionKey) {
      case 'categories':
        return HeroIcons.squares2x2;
      case 'featured_stores':
        return HeroIcons.star;
      case 'banners':
        return HeroIcons.photo;
      case 'flash_sales':
        return HeroIcons.fire;
      case 'new_arrivals':
        return HeroIcons.sparkles;
      case 'trending':
        return HeroIcons.arrowTrendingUp;
      default:
        return HeroIcons.rectangleStack;
    }
  }

  Future<void> _saveChanges() async {
    if (_editedSections == null) return;

    try {
      await ref
          .read(homeConfigNotifierProvider.notifier)
          .updateConfig(_editedSections!);

      if (mounted) {
        setState(() => _hasChanges = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✓ تم حفظ الإعدادات بنجاح',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.successColor,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ: $e',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.errorColor,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
          ),
        );
      }
    }
  }

  Future<void> _showResetDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          title: Row(
            children: [
              const HeroIcon(HeroIcons.arrowPath,
                  color: AppColors.warningColor),
              SizedBox(width: 8.w),
              Text(
                'إعادة التعيين',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'هل أنت متأكد من إعادة تعيين جميع الإعدادات إلى القيم الافتراضية؟',
            style: GoogleFonts.cairo(color: AppColors.neutral700),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warningColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              child: Text('إعادة التعيين',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    if (confirm == true && mounted) {
      try {
        await ref.read(homeConfigNotifierProvider.notifier).resetToDefault();

        if (mounted) {
          setState(() {
            _hasChanges = false;
            _editedSections = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✓ تم إعادة التعيين بنجاح',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.successColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r)),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حدث خطأ: $e',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.errorColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r)),
            ),
          );
        }
      }
    }
  }
}

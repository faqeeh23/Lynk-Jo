import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../auth/presentation/providers/auth_repository_provider.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class EditProfileScreen extends HookConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final nameController = useTextEditingController(text: user?['name'] ?? '');
    final phoneController =
        useTextEditingController(text: user?['phone'] ?? '');
    final city = useState(user?['city'] ?? '');
    final isLoading = useState(false);

    final jordanCities = [
      'عمان',
      'الزرقاء',
      'إربد',
      'الرصيفة',
      'السلط',
      'مادبا',
      'المفرق',
      'جرش',
      'معان',
      'الطفيلة',
      'عجلون',
      'العقبة',
      'الكرك'
    ];

    Future<void> handleSave() async {
      if (user == null) return;

      final name = nameController.text.trim();
      final phone = phoneController.text.trim();

      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("الاسم الكامل مطلوب"), backgroundColor: Colors.red),
        );
        return;
      }

      if (phone.isNotEmpty && !RegExp(r'^07[0-9]{8}$').hasMatch(phone)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("رقم الهاتف يجب أن يكون بصيغة 07XXXXXXXX"),
              backgroundColor: Colors.red),
        );
        return;
      }

      isLoading.value = true;
      final userId = user['uid'] ?? user['id'];
      final result = await ref.read(authRepositoryProvider).updateProfile(
            userId,
            name: name,
            phone: phone.isEmpty ? null : phone,
          );
      isLoading.value = false;

      if (!context.mounted) return;
      result.fold(
        (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("فشل التحديث: ${f.message}"),
              backgroundColor: Colors.red),
        ),
        (_) {
          final updateData = {
            'name': name,
            'phone': phone.isEmpty ? null : phone,
            'city': city.value.isEmpty ? null : city.value,
          };
          ref
              .read(authProvider.notifier)
              .updateUser({...user, ...updateData});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("تم التحديث بنجاح! ✅"),
                backgroundColor: Colors.green),
          );
          context.pop();
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "تعديل الملف الشخصي",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
              fontSize: 18.sp),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            // Profile Photo
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: const Color(0xFFF1F5F9), width: 4),
                      image: user?['photoURL'] != null
                          ? DecorationImage(
                              image: NetworkImage(user!['photoURL']),
                              fit: BoxFit.cover)
                          : null,
                    ),
                    child: user?['photoURL'] == null
                        ? const Center(
                            child: HeroIcon(HeroIcons.user,
                                size: 50, color: Color(0xFFCBD5E1)))
                        : null,
                  ),
                ],
              ),
            ),
            SizedBox(height: 30.h),

            // Form
            _EditField(
              label: "الاسم الكامل *",
              hint: "أدخل اسمك الكامل",
              controller: nameController,
            ),
            SizedBox(height: 20.h),

            _EditField(
              label: "رقم الهاتف",
              hint: "07XXXXXXXX",
              controller: phoneController,
              keyboardType: TextInputType.phone,
              subtitle: "صيغة الرقم: 07 + 8 أرقام",
            ),
            SizedBox(height: 20.h),

            _CityPickerField(
              label: "المدينة",
              selectedCity: city.value,
              cities: jordanCities,
              onSelect: (v) => city.value = v,
            ),

            SizedBox(height: 40.h),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: isLoading.value ? null : handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                  elevation: 0,
                ),
                child: isLoading.value
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              color: Colors.white, size: 22),
                          SizedBox(width: 10.w),
                          Text(
                            "حفظ التغييرات",
                            style: GoogleFonts.cairo(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white),
                          ),
                        ],
                      ),
              ),
            ),

            SizedBox(height: 15.h),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: () => context.pop(),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text(
                  "إلغاء",
                  style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF64748B)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String? subtitle;

  const _EditField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF475569))),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(fontSize: 16.sp),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
              border: InputBorder.none,
            ),
          ),
        ),
        if (subtitle != null) ...[
          SizedBox(height: 4.h),
          Text(subtitle!,
              style: GoogleFonts.cairo(
                  fontSize: 12.sp, color: const Color(0xFF94A3B8))),
        ]
      ],
    );
  }
}

class _CityPickerField extends StatelessWidget {
  final String label;
  final String selectedCity;
  final List<String> cities;
  final Function(String) onSelect;

  const _CityPickerField({
    required this.label,
    required this.selectedCity,
    required this.cities,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF475569))),
        SizedBox(height: 8.h),
        InkWell(
          onTap: () => _showCitiesModal(context),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              selectedCity.isEmpty ? "اختر المدينة" : selectedCity,
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                color: selectedCity.isEmpty
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF1E293B),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showCitiesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Container(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            Text("اختر المدينة",
                style: GoogleFonts.cairo(
                    fontSize: 18.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 15.h),
            Expanded(
              child: ListView.builder(
                itemCount: cities.length,
                itemBuilder: (ctx, i) => ListTile(
                  title: Text(cities[i],
                      textAlign: TextAlign.right, style: GoogleFonts.cairo()),
                  trailing: selectedCity == cities[i]
                      ? const Icon(Icons.check, color: AppColors.primary500)
                      : null,
                  onTap: () {
                    onSelect(cities[i]);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

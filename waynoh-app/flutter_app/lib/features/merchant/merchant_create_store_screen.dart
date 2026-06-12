// lib/features/merchant/merchant_create_store_screen.dart
// Merchant self-service store registration (POST /stores) — same backend as admin.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/exceptions/api_exception.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';

const _categories = [
  'الملابس',
  'العطور',
  'مستلزمات التجميل',
  'الهدايا',
];

const _jordanCities = [
  'عمان',
  'الزرقاء',
  'إربد',
  'العقبة',
  'السلط',
  'مادبا',
  'جرش',
  'عجلون',
  'المفرق',
  'الكرك',
  'الطفيلة',
  'معان',
];

Map<String, dynamic> _defaultWorkingHours() => {
      for (final day in ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'])
        day: {'start': '09:00', 'end': '22:00', 'isOpen': true},
    };

class MerchantCreateStoreScreen extends HookConsumerWidget {
  const MerchantCreateStoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final nameCtrl = useTextEditingController();
    final nameArCtrl = useTextEditingController();
    final phoneCtrl = useTextEditingController();
    final descriptionCtrl = useTextEditingController();
    final emailCtrl = useTextEditingController(
        text: user?['email'] as String? ?? '');
    final passwordCtrl = useTextEditingController();
    final storeType = useState('physical');
    final selectedCategory = useState(_categories.first);
    final selectedCity = useState<String?>(null);
    final selectedPackage = useState('standard');
    final selectedDuration = useState('1');
    final deliveryCities = useState(<String>[]);
    final workingHours = useState<Map<String, dynamic>>(_defaultWorkingHours());
    final logo = useState<({Uint8List? bytes, String? name})>(
        (bytes: null, name: null));
    final banner = useState<({Uint8List? bytes, String? name})>(
        (bytes: null, name: null));
    final isSubmitting = useState(false);

    useEffect(() {
      ref.read(analyticsProvider).logMerchantCreateStoreScreenViewed();
      return null;
    }, []);

    Future<void> pickImage({required bool isLogo}) async {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: isLogo ? 512 : 1200,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (isLogo) {
        logo.value = (bytes: bytes, name: image.name);
      } else {
        banner.value = (bytes: bytes, name: image.name);
      }
    }

    void showError(String msg) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(msg, style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error500),
      );
    }

    Future<void> submit() async {
      if (nameCtrl.text.trim().isEmpty) {
        showError('يرجى إدخال اسم المتجر');
        return;
      }
      if (emailCtrl.text.trim().isEmpty) {
        showError('يرجى إدخال البريد الإلكتروني');
        return;
      }
      if (passwordCtrl.text.length < 6) {
        showError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
        return;
      }
      if (selectedCity.value == null) {
        showError('يرجى اختيار المحافظة');
        return;
      }
      if (descriptionCtrl.text.trim().isEmpty) {
        showError('يرجى إدخال وصف المتجر');
        return;
      }
      if (logo.value.bytes == null) {
        showError('يرجى اختيار شعار للمتجر');
        return;
      }

      isSubmitting.value = true;
      try {
        final fields = {
          'name': nameCtrl.text.trim(),
          'name_ar': nameArCtrl.text.trim(),
          'phone': phoneCtrl.text.trim(),
          'whatsapp_phone': '',
          'instagram_link': '',
          'facebook_link': '',
          'location_url': '',
          'store_type': storeType.value,
          'working_hours': jsonEncode(workingHours.value),
          'delivery_cities': jsonEncode(deliveryCities.value),
          'category': selectedCategory.value,
          'location': selectedCity.value!,
          'description': descriptionCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'password': passwordCtrl.text,
          'package': selectedPackage.value,
          'subscription_months': selectedDuration.value,
        };
        final api = ref.read(storesApiProvider);
        final res = await api.createStoreRegistration(
          fields: fields,
          logoBytes: logo.value.bytes!,
          logoName: logo.value.name,
          bannerBytes: banner.value.bytes,
          bannerName: banner.value.name,
        );
        if (res['success'] == true) {
          await ref.read(analyticsProvider).logMerchantCreateStoreSuccess();
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم إنشاء المتجر. إذا لم تظهر لوحة التاجر مباشرة، أعد تسجيل الدخول لتحديث الصلاحيات.',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
              ),
              backgroundColor: AppColors.success500,
            ),
          );
          context.go('/merchant');
        } else {
          showError('تعذر إكمال إنشاء المتجر');
        }
      } on ApiException catch (e) {
        showError(e.arabicMessage);
      } catch (e) {
        showError('حدث خطأ: $e');
      } finally {
        isSubmitting.value = false;
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text(
            'إنشاء متجر',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 18.sp,
              color: const Color(0xFF1E293B),
            ),
          ),
          leading: IconButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/merchant');
              }
            },
            icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            _BenefitBlock(
              title: 'ابدأ البيع في دقائق',
              body:
                  'أنشئ صفحتك، اعرض منتجاتك، ووصل لآلاف العملاء عبر وينوح من لوحة تاجر واحدة.',
            ),
            SizedBox(height: 20.h),
            _fieldLabel('اسم المتجر (إنجليزي)'),
            TextField(
                controller: nameCtrl,
                textAlign: TextAlign.right,
                decoration: _inputDeco(hint: 'مثال: My Boutique')),
            SizedBox(height: 12.h),
            _fieldLabel('اسم المتجر (عربي)'),
            TextField(
                controller: nameArCtrl,
                textAlign: TextAlign.right,
                decoration: _inputDeco(hint: 'اتركه فارغاً إن لزم')),
            SizedBox(height: 12.h),
            _fieldLabel('الهاتف'),
            TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                textAlign: TextAlign.right,
                decoration: _inputDeco(hint: '07xxxxxxxx')),
            SizedBox(height: 12.h),
            _fieldLabel('البريد الإلكتروني'),
            TextField(
                controller: emailCtrl,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDeco(hint: 'email@example.com')),
            SizedBox(height: 8.h),
            Text(
              'إن كان لديك حساباً وينوح باستخدام هذا البريد، استخدم نفس كلمة سرّك — السيرفر سيربط متجرك بحسابك تلقائياً عند تطابق البريد.',
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(
                fontSize: 11.sp,
                color: const Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            SizedBox(height: 12.h),
            _fieldLabel('كلمة المرور'),
            TextField(
                controller: passwordCtrl,
                obscureText: true,
                textAlign: TextAlign.right,
                decoration: _inputDeco(hint: '6 أحرف على الأقل')),
            SizedBox(height: 12.h),
            _fieldLabel('وصف المتجر'),
            TextField(
                controller: descriptionCtrl,
                maxLines: 3,
                textAlign: TextAlign.right,
                decoration: _inputDeco(hint: 'نبذة عن تخصصك ومنتجاتك')),
            SizedBox(height: 12.h),
            _fieldLabel('تصنيف رئيسي'),
            DropdownButtonFormField<String>(
              value: selectedCategory.value,
              items: _categories
                  .map((c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c, style: GoogleFonts.cairo())))
                  .toList(),
              onChanged: (v) {
                if (v != null) selectedCategory.value = v;
              },
              decoration: _inputDeco(),
            ),
            SizedBox(height: 12.h),
            _fieldLabel('المحافظة'),
            DropdownButtonFormField<String>(
              value: selectedCity.value,
              hint: Text('اختر', style: GoogleFonts.cairo()),
              items: _jordanCities
                  .map((c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c, style: GoogleFonts.cairo())))
                  .toList(),
              onChanged: (v) => selectedCity.value = v,
              decoration: _inputDeco(),
            ),
            SizedBox(height: 12.h),
            _fieldLabel('نوع المتجر'),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('محل فعلي'),
                  selected: storeType.value == 'physical',
                  onSelected: (_) => storeType.value = 'physical',
                ),
                SizedBox(width: 8.w),
                ChoiceChip(
                  label: const Text('أونلاين'),
                  selected: storeType.value == 'online',
                  onSelected: (_) => storeType.value = 'online',
                ),
              ],
            ),
            SizedBox(height: 20.h),
            _fieldLabel('الشعار (مطلوب)'),
            _ImagePickerTile(
              label: logo.value.bytes == null
                  ? 'اختر شعاراً'
                  : (logo.value.name ?? 'شعار مرفوع'),
              icon: HeroIcons.photo,
              onTap: () => pickImage(isLogo: true),
            ),
            SizedBox(height: 12.h),
            _fieldLabel('اللافتة (اختياري)'),
            _ImagePickerTile(
              label: banner.value.bytes == null
                  ? 'صورة بانر (اختياري)'
                  : (banner.value.name ?? 'بانر مرفوع'),
              icon: HeroIcons.rectangleStack,
              onTap: () => pickImage(isLogo: false),
            ),
            SizedBox(height: 28.h),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isSubmitting.value ? null : submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary600,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
                child: isSubmitting.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'إرسال طلب فتح المتجر',
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }

  static InputDecoration _inputDeco({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.cairo(color: const Color(0xFF94A3B8)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
    );
  }

  static Widget _fieldLabel(String t) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          t,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w700,
            fontSize: 13.sp,
            color: const Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}

class _BenefitBlock extends StatelessWidget {
  final String title;
  final String body;

  const _BenefitBlock({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
              fontSize: 20.sp,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            body,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePickerTile extends StatelessWidget {
  final String label;
  final HeroIcons icon;
  final VoidCallback onTap;

  const _ImagePickerTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                    color: const Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              HeroIcon(icon, color: AppColors.primary600, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

// lib/features/admin/admin_add_store_screen.dart
// Full Add Store form matching the web AdminPage.jsx exactly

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

import '../../core/theme/app_colors.dart';
import 'providers/admin_stores_provider.dart';

// ═══════════════════════════════════════════════════════════════════════
// Constants matching the web AdminPage.jsx
// ═══════════════════════════════════════════════════════════════════════

const _categories = ['الملابس', 'العطور', 'مستلزمات التجميل', 'الهدايا'];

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

const _dayLabels = {
  'sun': 'الأحد',
  'mon': 'الإثنين',
  'tue': 'الثلاثاء',
  'wed': 'الأربعاء',
  'thu': 'الخميس',
  'fri': 'الجمعة',
  'sat': 'السبت',
};

Map<String, dynamic> _defaultWorkingHours() => {
      for (final day in _dayLabels.keys)
        day: {'start': '09:00', 'end': '22:00', 'isOpen': true},
    };

// ═══════════════════════════════════════════════════════════════════════
// Main Screen
// ═══════════════════════════════════════════════════════════════════════

class AdminAddStoreScreen extends HookConsumerWidget {
  const AdminAddStoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ── Text Controllers ──
    final nameCtrl = useTextEditingController();
    final nameArCtrl = useTextEditingController();
    final phoneCtrl = useTextEditingController();
    final whatsappCtrl = useTextEditingController();
    final instagramCtrl = useTextEditingController();
    final facebookCtrl = useTextEditingController();
    final locationUrlCtrl = useTextEditingController();
    final descriptionCtrl = useTextEditingController();
    final emailCtrl = useTextEditingController();
    final passwordCtrl = useTextEditingController();

    // ── Dropdown / toggle states ──
    final storeType = useState('physical'); // 'physical' | 'online'
    final selectedCategory = useState(_categories.first);
    final selectedCity = useState<String?>(null);
    final selectedPackage = useState('standard');
    final selectedDuration = useState('1'); // subscription months as string
    final deliveryCities = useState<List<String>>([]);
    final workingHours = useState<Map<String, dynamic>>(_defaultWorkingHours());

    // ── Image states ──
    final logo =
        useState<({Uint8List? bytes, String? name})>((bytes: null, name: null));
    final banner =
        useState<({Uint8List? bytes, String? name})>((bytes: null, name: null));

    // ── UI states ──
    final isSubmitting = useState(false);
    final passwordStrength = useState(0);

    // ── Helpers ──
    Future<void> pickImage(bool isLogo) async {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: isLogo ? 512 : 1200,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (isLogo) {
          logo.value = (bytes: bytes, name: image.name);
        } else {
          banner.value = (bytes: bytes, name: image.name);
        }
      }
    }

    void updatePasswordStrength(String value) {
      int s = 0;
      if (value.isNotEmpty) {
        if (value.length < 6) {
          s = 1;
        } else if (value.length >= 8 &&
            (RegExp(r'[0-9]').hasMatch(value) ||
                RegExp(r'[^A-Za-z0-9]').hasMatch(value))) {
          s = 3;
        } else {
          s = 2;
        }
      }
      passwordStrength.value = s;
    }

    void toggleCity(String city) {
      final list = List<String>.from(deliveryCities.value);
      if (list.contains(city)) {
        list.remove(city);
      } else {
        list.add(city);
      }
      deliveryCities.value = list;
    }

    void openTimePicker(String day, String field) {
      final List<String> timeOptions = List.generate(48, (i) {
        final hours = (i ~/ 2).toString().padLeft(2, '0');
        final minutes = (i % 2 == 0) ? '00' : '30';
        return "$hours:$minutes";
      });
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => Container(
          padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 15.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("اختر الوقت",
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold, fontSize: 18.sp)),
              SizedBox(height: 15.h),
              SizedBox(
                height: 300,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 100,
                    childAspectRatio: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: timeOptions.length,
                  itemBuilder: (ctx, idx) {
                    final time = timeOptions[idx];
                    final isSelected = workingHours.value[day]?[field] == time;
                    return GestureDetector(
                      onTap: () {
                        workingHours.value = {
                          ...workingHours.value,
                          day: {...workingHours.value[day], field: time}
                        };
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryColor
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryColor
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(time,
                            style: GoogleFonts.cairo(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                              fontSize: 13.sp,
                            )),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── Submit ──
    Future<void> submit() async {
      // Validate
      if (nameCtrl.text.trim().isEmpty) {
        _showError(context, 'يرجى إدخال اسم المتجر');
        return;
      }
      if (emailCtrl.text.trim().isEmpty) {
        _showError(context, 'يرجى إدخال البريد الإلكتروني');
        return;
      }
      if (passwordCtrl.text.trim().isEmpty || passwordCtrl.text.length < 6) {
        _showError(context, 'كلمة المرور يجب أن تكون 6 أحرف على الأقل');
        return;
      }
      if (selectedCity.value == null) {
        _showError(context, 'يرجى اختيار المدينة');
        return;
      }
      if (descriptionCtrl.text.trim().isEmpty) {
        _showError(context, 'يرجى إدخال وصف المتجر');
        return;
      }
      if (logo.value.bytes == null) {
        _showError(context, 'يرجى اختيار شعار للمتجر');
        return;
      }

      isSubmitting.value = true;
      try {
        // Delegate the multipart upload to AdminStoresNotifier
        // so no Dio imports are needed in this screen.
        final fields = {
          'name': nameCtrl.text.trim(),
          'name_ar': nameArCtrl.text.trim(),
          'phone': phoneCtrl.text.trim(),
          'whatsapp_phone': whatsappCtrl.text.trim(),
          'instagram_link': instagramCtrl.text.trim(),
          'facebook_link': facebookCtrl.text.trim(),
          'location_url': locationUrlCtrl.text.trim(),
          'store_type': storeType.value,
          'working_hours': jsonEncode(workingHours.value),
          'delivery_cities': jsonEncode(deliveryCities.value),
          'category': selectedCategory.value,
          'location': selectedCity.value!,
          'description': descriptionCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'password': passwordCtrl.text.trim(),
          'package': selectedPackage.value,
          'subscription_months': selectedDuration.value,
        };

        final success = await ref
            .read(adminStoresProvider.notifier)
            .addStoreWithMedia(
              fields: fields,
              logoBytes: logo.value.bytes,
              logoName: logo.value.name,
              bannerBytes: banner.value.bytes,
              bannerName: banner.value.name,
            );

        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم إنشاء المتجر بنجاح ✅',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              backgroundColor: AppColors.successColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
            ),
          );
          context.pop();
        } else if (!success && context.mounted) {
          _showError(context, ref.read(adminStoresProvider).error ?? 'حدث خطأ أثناء إنشاء المتجر');
        }
      } catch (e) {
        if (context.mounted) _showError(context, 'حدث خطأ: $e');
      } finally {
        isSubmitting.value = false;
      }
    }

    // ── Build ──
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'إضافة متجر جديد',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w900,
              fontSize: 18.sp,
              color: const Color(0xFF1E293B),
            ),
          ),
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(left: 8.w),
              child: TextButton(
                onPressed: isSubmitting.value ? null : submit,
                child: isSubmitting.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: AppColors.primaryColor, strokeWidth: 2))
                    : Text('إنشاء',
                        style: GoogleFonts.cairo(
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 16.sp,
                        )),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ══════════════════════════════════════════
              //  SECTION: Store Images (Logo + Banner)
              // ══════════════════════════════════════════
              const _SectionHeader(title: 'صور المتجر', icon: HeroIcons.photo),
              SizedBox(height: 12.h),
              _ImagePickerRow(
                logo: logo.value,
                banner: banner.value,
                onPickLogo: () => pickImage(true),
                onPickBanner: () => pickImage(false),
              ),

              SizedBox(height: 28.h),

              // ══════════════════════════════════════════
              //  SECTION: Basic Info
              // ══════════════════════════════════════════
              const _SectionHeader(
                  title: 'معلومات المتجر', icon: HeroIcons.buildingStorefront),
              SizedBox(height: 12.h),
              _FormField(
                  label: 'اسم المتجر (English)',
                  controller: nameCtrl,
                  hint: 'Store Name',
                  textDirection: TextDirection.ltr),
              SizedBox(height: 16.h),
              _FormField(
                  label: 'اسم المتجر (بالعربي)',
                  controller: nameArCtrl,
                  hint: 'اسم المتجر'),
              SizedBox(height: 16.h),
              _FormField(
                  label: 'وصف المتجر',
                  controller: descriptionCtrl,
                  hint: 'وصف قصير للمتجر...',
                  maxLines: 3),
              SizedBox(height: 16.h),

              // Category dropdown
              _DropdownField(
                label: 'القسم',
                value: selectedCategory.value,
                items: _categories
                    .map((c) => DropdownMenuItem(
                        value: c,
                        child:
                            Text(c, style: GoogleFonts.cairo(fontSize: 14.sp))))
                    .toList(),
                onChanged: (v) =>
                    selectedCategory.value = v ?? _categories.first,
              ),
              SizedBox(height: 16.h),

              // City dropdown
              _DropdownField(
                label: 'المدينة',
                value: selectedCity.value,
                hint: 'اختر المدينة',
                items: _jordanCities
                    .map((c) => DropdownMenuItem(
                        value: c,
                        child:
                            Text(c, style: GoogleFonts.cairo(fontSize: 14.sp))))
                    .toList(),
                onChanged: (v) => selectedCity.value = v,
              ),

              SizedBox(height: 28.h),

              // ══════════════════════════════════════════
              //  SECTION: Store Type
              // ══════════════════════════════════════════
              const _SectionHeader(
                  title: 'نوع المتجر', icon: HeroIcons.squares2x2),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: _StoreTypeCard(
                      icon: HeroIcons.mapPin,
                      label: 'محل تجاري',
                      isSelected: storeType.value == 'physical',
                      onTap: () => storeType.value = 'physical',
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _StoreTypeCard(
                      icon: HeroIcons.globeAlt,
                      label: 'صفحة بيع أونلاين',
                      isSelected: storeType.value == 'online',
                      onTap: () => storeType.value = 'online',
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // Conditional: Working Hours or Delivery Cities
              if (storeType.value == 'physical') ...[
                Text('ساعات الدوام',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                        color: AppColors.primaryColor)),
                SizedBox(height: 10.h),
                ..._dayLabels.entries.map((entry) {
                  final dayData = workingHours.value[entry.key] ?? {};
                  final isOpen = dayData['isOpen'] == true;
                  return Container(
                    margin: EdgeInsets.only(bottom: 10.h),
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.value,
                                style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.sp)),
                            ChoiceChip(
                              label: Text(isOpen ? 'مفتوح' : 'مغلق'),
                              selected: isOpen,
                              onSelected: (val) {
                                workingHours.value = {
                                  ...workingHours.value,
                                  entry.key: {...dayData, 'isOpen': val}
                                };
                              },
                              selectedColor: const Color(0xFFDCFCE7),
                              backgroundColor: const Color(0xFFE2E8F0),
                              labelStyle: GoogleFonts.cairo(
                                color: isOpen
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF64748B),
                                fontWeight: FontWeight.bold,
                                fontSize: 12.sp,
                              ),
                              side: BorderSide.none,
                            ),
                          ],
                        ),
                        if (isOpen) ...[
                          SizedBox(height: 10.h),
                          Row(
                            children: [
                              Expanded(
                                child: _TimeBox(
                                  label: 'من',
                                  time: dayData['start'] ?? '09:00',
                                  onTap: () =>
                                      openTimePicker(entry.key, 'start'),
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: _TimeBox(
                                  label: 'إلى',
                                  time: dayData['end'] ?? '22:00',
                                  onTap: () => openTimePicker(entry.key, 'end'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ] else ...[
                Text('مدن التوصيل المتاحة',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                        color: AppColors.primaryColor)),
                SizedBox(height: 8.h),
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _jordanCities.map((city) {
                      final isSelected = deliveryCities.value.contains(city);
                      return FilterChip(
                        label: Text(city,
                            style: GoogleFonts.cairo(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            )),
                        selected: isSelected,
                        onSelected: (_) => toggleCity(city),
                        selectedColor: AppColors.primaryColor,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.primaryColor
                              : const Color(0xFFE2E8F0),
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r)),
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text(
                    'حدد جميع المدن التي يوفر المتجر خدمة التوصيل إليها.',
                    style: GoogleFonts.cairo(
                        fontSize: 11.sp, color: const Color(0xFF64748B)),
                  ),
                ),
              ],

              SizedBox(height: 28.h),

              // ══════════════════════════════════════════
              //  SECTION: Contact Info
              // ══════════════════════════════════════════
              const _SectionHeader(
                  title: 'معلومات التواصل', icon: HeroIcons.phone),
              SizedBox(height: 12.h),
              _FormField(
                label: 'رقم الهاتف',
                controller: phoneCtrl,
                hint: '079xxxxxxx',
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
              ),
              SizedBox(height: 16.h),
              _FormField(
                label: 'رقم الواتساب',
                controller: whatsappCtrl,
                hint: '96279xxxxxxx',
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
              ),
              SizedBox(height: 16.h),
              _FormField(
                label: 'رابط انستغرام',
                controller: instagramCtrl,
                hint: 'https://instagram.com/...',
                textDirection: TextDirection.ltr,
              ),
              SizedBox(height: 16.h),
              _FormField(
                label: 'رابط فيسبوك',
                controller: facebookCtrl,
                hint: 'https://facebook.com/...',
                textDirection: TextDirection.ltr,
              ),
              SizedBox(height: 16.h),
              _FormField(
                label: 'رابط الموقع (Google Maps)',
                controller: locationUrlCtrl,
                hint: 'https://maps.google.com/...',
                textDirection: TextDirection.ltr,
              ),

              SizedBox(height: 28.h),

              // ══════════════════════════════════════════
              //  SECTION: Account & Package
              // ══════════════════════════════════════════
              const _SectionHeader(
                  title: 'الحساب والاشتراك', icon: HeroIcons.lockClosed),
              SizedBox(height: 12.h),
              _FormField(
                label: 'البريد الإلكتروني (لتسجيل دخول المتجر)',
                controller: emailCtrl,
                hint: 'store@example.com',
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
              ),
              SizedBox(height: 16.h),

              // Password with strength indicator
              _FormField(
                label: 'كلمة المرور',
                controller: passwordCtrl,
                hint: '******',
                obscure: true,
                onChanged: updatePasswordStrength,
              ),
              if (passwordCtrl.text.isNotEmpty) ...[
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2.r),
                        child: LinearProgressIndicator(
                          value: passwordStrength.value / 3.0,
                          backgroundColor: const Color(0xFFE0E0E0),
                          color: passwordStrength.value == 1
                              ? const Color(0xFFEF4444)
                              : passwordStrength.value == 2
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF10B981),
                          minHeight: 4,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      passwordStrength.value == 1
                          ? 'ضعيفة'
                          : passwordStrength.value == 2
                              ? 'متوسطة'
                              : 'قوية',
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: passwordStrength.value == 1
                            ? const Color(0xFFEF4444)
                            : passwordStrength.value == 2
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ],

              SizedBox(height: 16.h),

              // Package dropdown
              _DropdownField(
                label: 'حزمة الاشتراك',
                value: selectedPackage.value,
                items: [
                  DropdownMenuItem(
                    value: 'standard',
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle)),
                      SizedBox(width: 10.w),
                      Text('Standard (أساسية)',
                          style: GoogleFonts.cairo(fontSize: 14.sp)),
                    ]),
                  ),
                  DropdownMenuItem(
                    value: 'pro',
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                              color: Color(0xFF6bb8ca),
                              shape: BoxShape.circle)),
                      SizedBox(width: 10.w),
                      Text('Pro (احترافية)',
                          style: GoogleFonts.cairo(fontSize: 14.sp)),
                    ]),
                  ),
                  DropdownMenuItem(
                    value: 'premium',
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                              color: Color(0xFFFFA000),
                              shape: BoxShape.circle)),
                      SizedBox(width: 10.w),
                      Text('Premium (مميزة)',
                          style: GoogleFonts.cairo(fontSize: 14.sp)),
                    ]),
                  ),
                ],
                onChanged: (v) => selectedPackage.value = v ?? 'standard',
              ),

              SizedBox(height: 16.h),

              // Subscription duration dropdown
              _DropdownField(
                label: 'مدة الاشتراك',
                value: selectedDuration.value,
                items: [
                  DropdownMenuItem(
                    value: '1',
                    child: Text('شهر واحد',
                        style: GoogleFonts.cairo(fontSize: 14.sp)),
                  ),
                  DropdownMenuItem(
                    value: '3',
                    child: Text('3 أشهر',
                        style: GoogleFonts.cairo(fontSize: 14.sp)),
                  ),
                  DropdownMenuItem(
                    value: '6',
                    child: Text('6 أشهر',
                        style: GoogleFonts.cairo(fontSize: 14.sp)),
                  ),
                  DropdownMenuItem(
                    value: '12',
                    child: Text('سنة كاملة',
                        style: GoogleFonts.cairo(fontSize: 14.sp)),
                  ),
                ],
                onChanged: (v) => selectedDuration.value = v ?? '1',
              ),

              SizedBox(height: 36.h),

              // ══════════════════════════════════════════
              //  SUBMIT BUTTON
              // ══════════════════════════════════════════
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isSubmitting.value ? null : submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                    elevation: 4,
                    shadowColor: AppColors.primaryColor.withValues(alpha: 0.4),
                  ),
                  child: isSubmitting.value
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(
                          'إنشاء المتجر',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w900,
                            fontSize: 16.sp,
                          ),
                        ),
                ),
              ),
              SizedBox(height: 30.h),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Reusable widgets
// ═══════════════════════════════════════════════════════════════════════

void _showError(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: const Color(0xFFEF4444),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final HeroIcons icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: HeroIcon(icon, size: 18, color: AppColors.primaryColor),
        ),
        SizedBox(width: 10.w),
        Text(title,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 16.sp,
              color: const Color(0xFF1E293B),
            )),
      ],
    );
  }
}

class _FormField extends HookWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final int maxLines;
  final bool obscure;
  final TextDirection? textDirection;
  final ValueChanged<String>? onChanged;

  const _FormField({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.obscure = false,
    this.textDirection,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Force rebuild when text changes (for password strength)
    if (onChanged != null) {
      useListenable(controller);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
                color: const Color(0xFF374151))),
        SizedBox(height: 6.h),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          obscureText: obscure,
          textDirection: textDirection,
          onChanged: onChanged,
          style: GoogleFonts.cairo(
              fontSize: 14.sp, color: const Color(0xFF1E293B)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(
                color: const Color(0xFFCBD5E1), fontSize: 14.sp),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide:
                  const BorderSide(color: AppColors.primaryColor, width: 2),
            ),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 15.w, vertical: 13.h),
          ),
        ),
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final String? hint;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
                color: const Color(0xFF374151))),
        SizedBox(height: 6.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            hint: hint != null
                ? Text(hint!,
                    style: GoogleFonts.cairo(
                        color: const Color(0xFFCBD5E1), fontSize: 14.sp))
                : null,
            borderRadius: BorderRadius.circular(12.r),
            style: GoogleFonts.cairo(
                fontSize: 14.sp, color: const Color(0xFF1E293B)),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _StoreTypeCard extends StatelessWidget {
  final HeroIcons icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _StoreTypeCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryColor.withValues(alpha: 0.08)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color:
                isSelected ? AppColors.primaryColor : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryColor.withValues(alpha: 0.15)
                    : const Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              child: HeroIcon(icon,
                  size: 24,
                  color: isSelected
                      ? AppColors.primaryColor
                      : const Color(0xFF94A3B8)),
            ),
            SizedBox(height: 10.h),
            Text(label,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.sp,
                  color: isSelected
                      ? AppColors.primaryColor
                      : const Color(0xFF64748B),
                )),
          ],
        ),
      ),
    );
  }
}

class _ImagePickerRow extends StatelessWidget {
  final ({Uint8List? bytes, String? name}) logo;
  final ({Uint8List? bytes, String? name}) banner;
  final VoidCallback onPickLogo;
  final VoidCallback onPickBanner;

  const _ImagePickerRow({
    required this.logo,
    required this.banner,
    required this.onPickLogo,
    required this.onPickBanner,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Logo picker
        Expanded(
          child: GestureDetector(
            onTap: onPickLogo,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: logo.bytes != null
                      ? AppColors.primaryColor
                      : const Color(0xFFE2E8F0),
                  width: logo.bytes != null ? 2 : 1,
                ),
              ),
              child: logo.bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(13.r),
                      child: Image.memory(logo.bytes!, fit: BoxFit.cover),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_a_photo_outlined,
                            size: 32, color: Color(0xFF94A3B8)),
                        SizedBox(height: 8.h),
                        Text('شعار المتجر *',
                            style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B))),
                      ],
                    ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        // Banner picker
        Expanded(
          flex: 2,
          child: GestureDetector(
            onTap: onPickBanner,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: banner.bytes != null
                      ? AppColors.primaryColor
                      : const Color(0xFFE2E8F0),
                  width: banner.bytes != null ? 2 : 1,
                ),
              ),
              child: banner.bytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(13.r),
                      child: Image.memory(banner.bytes!,
                          fit: BoxFit.cover, width: double.infinity),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.panorama_outlined,
                            size: 32, color: Color(0xFF94A3B8)),
                        SizedBox(height: 8.h),
                        Text('صورة الغلاف (اختياري)',
                            style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B))),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String label;
  final String time;
  final VoidCallback onTap;
  const _TimeBox(
      {required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 12.sp, color: const Color(0xFF64748B))),
        SizedBox(height: 5.h),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            alignment: Alignment.center,
            child: Text(time,
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B))),
          ),
        ),
      ],
    );
  }
}

// lib/features/profile/widgets/address_form_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/models/address_model.dart';
import '../../../core/providers/addresses_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/snackbar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AddressFormDialog extends HookConsumerWidget {
  final SavedAddress? address;

  const AddressFormDialog({super.key, this.address});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final label = useState(address?.label ?? 'منزل');
    final fullName = useTextEditingController(text: address?.fullName ?? '');
    final phoneNumber =
        useTextEditingController(text: address?.phoneNumber ?? '');
    final governorate = useState(address?.governorate ?? 'عمّان');
    final city = useTextEditingController(text: address?.city ?? '');
    final detailedAddress =
        useTextEditingController(text: address?.detailedAddress ?? '');
    final buildingNumber =
        useTextEditingController(text: address?.buildingNumber ?? '');
    final floor = useTextEditingController(text: address?.floor ?? '');
    final specialDirections =
        useTextEditingController(text: address?.specialDirections ?? '');
    final isLoading = useState(false);

    final governorates = [
      'عمّان',
      'إربد',
      'الزرقاء',
      'العقبة',
      'المفرق',
      'الكرك',
      'مادبا',
      'جرش',
      'عجلون',
      'الطفيلة',
      'معان',
      'السلط',
    ];

    Future<void> saveAddress() async {
      if (!formKey.currentState!.validate()) return;

      isLoading.value = true;

      try {
        final newAddress = SavedAddress(
          id: address?.id ?? '',
          label: label.value,
          fullName: fullName.text.trim(),
          phoneNumber: phoneNumber.text.trim(),
          governorate: governorate.value,
          city: city.text.trim(),
          detailedAddress: detailedAddress.text.trim(),
          buildingNumber: buildingNumber.text.trim().isEmpty
              ? null
              : buildingNumber.text.trim(),
          floor: floor.text.trim().isEmpty ? null : floor.text.trim(),
          specialDirections: specialDirections.text.trim().isEmpty
              ? null
              : specialDirections.text.trim(),
          isDefault: address?.isDefault ?? false,
        );

        bool success;
        if (address == null) {
          // Create new
          success = await ref
              .read(addressNotifierProvider.notifier)
              .createAddress(newAddress);
        } else {
          // Update existing
          success =
              await ref.read(addressNotifierProvider.notifier).updateAddress(
                    address!.id,
                    newAddress.toJson(),
                  );
        }

        isLoading.value = false;

        if (success && context.mounted) {
          // Show success message before closing
          AppSnackBar.showSuccess(
            context,
            address == null
                ? 'تم إضافة العنوان بنجاح'
                : 'تم تحديث العنوان بنجاح',
            onUndo: null,
          );

          // Small delay to show snackbar, then close
          await Future.delayed(const Duration(milliseconds: 400));
          if (context.mounted) {
            Navigator.pop(context, true);
          }
        } else if (!success && context.mounted) {
          // Show error from provider state
          final state = ref.read(addressNotifierProvider);
          String errorMsg = 'فشل في حفظ العنوان';

          if (state.hasError) {
            errorMsg = state.error.toString();
            // Clean up DioException message if needed
            if (errorMsg.contains('DioException')) {
              if (errorMsg.contains('400')) {
                errorMsg = 'تأكد من صحة البيانات المدخلة';
              } else {
                errorMsg = 'خطأ في الاتصال بالخادم';
              }
            }
          }

          AppSnackBar.showError(context, errorMsg);
        }
      } catch (e) {
        isLoading.value = false;
        if (context.mounted) {
          AppSnackBar.showError(context, 'حدث خطأ: ${e.toString()}');
        }
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Text(
                        address == null ? 'إضافة عنوان' : 'تعديل العنوان',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral900,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const HeroIcon(HeroIcons.xMark, size: 20),
                      ),
                    ],
                  ),

                  SizedBox(height: 20.h),

                  // Label Selection
                  Text(
                    'نوع العنوان',
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: ['منزل', 'عمل', 'أخرى'].map((l) {
                      final isSelected = label.value == l;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => label.value = l,
                          child: Container(
                            margin: EdgeInsets.only(left: 8.w),
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryColor
                                  : AppColors.neutral50,
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryColor
                                    : AppColors.neutral200,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              l,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.neutral700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  SizedBox(height: 16.h),

                  // Full Name
                  _buildTextField(
                    controller: fullName,
                    label: 'الاسم الكامل',
                    hint: 'أدخل اسمك الكامل',
                    validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null,
                  ),

                  // Phone Number
                  _buildTextField(
                    controller: phoneNumber,
                    label: 'رقم الهاتف',
                    hint: '07XXXXXXXX',
                    keyboardType: TextInputType.phone,
                    validator: (v) => v!.isEmpty ? 'رقم الهاتف مطلوب' : null,
                  ),

                  // Governorate
                  Text(
                    'المحافظة',
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  DropdownButtonFormField<String>(
                    initialValue: governorate.value,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.neutral50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide:
                            const BorderSide(color: AppColors.neutral200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide:
                            const BorderSide(color: AppColors.neutral200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: const BorderSide(
                            color: AppColors.primaryColor, width: 2),
                      ),
                    ),
                    items: governorates.map((g) {
                      return DropdownMenuItem(
                          value: g, child: Text(g, style: GoogleFonts.cairo()));
                    }).toList(),
                    onChanged: (v) => governorate.value = v!,
                  ),
                  SizedBox(height: 16.h),

                  // City
                  _buildTextField(
                    controller: city,
                    label: 'المدينة / المنطقة',
                    hint: 'مثال: الشميساني',
                    validator: (v) => v!.isEmpty ? 'المدينة مطلوبة' : null,
                  ),

                  // Detailed Address
                  _buildTextField(
                    controller: detailedAddress,
                    label: 'العنوان التفصيلي',
                    hint: 'مثال: شارع الملك حسين',
                    maxLines: 2,
                    validator: (v) => v!.isEmpty ? 'العنوان مطلوب' : null,
                  ),

                  // Building & Floor (Optional)
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: buildingNumber,
                          label: 'رقم المبنى (اختياري)',
                          hint: 'مثال: 15',
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _buildTextField(
                          controller: floor,
                          label: 'الطابق (اختياري)',
                          hint: 'مثال: 3',
                        ),
                      ),
                    ],
                  ),

                  // Special Directions
                  _buildTextField(
                    controller: specialDirections,
                    label: 'ملاحظات إضافية (اختياري)',
                    hint: 'مثال: بجانب البنك العربي',
                    maxLines: 2,
                  ),

                  SizedBox(height: 24.h),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading.value ? null : saveAddress,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      child: isLoading.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              address == null ? 'حفظ العنوان' : 'تحديث العنوان',
                              style: GoogleFonts.cairo(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.neutral700,
          ),
        ),
        SizedBox(height: 8.h),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(color: AppColors.neutral400),
            filled: true,
            fillColor: AppColors.neutral50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
              borderSide: const BorderSide(color: AppColors.neutral200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
              borderSide: const BorderSide(color: AppColors.neutral200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
              borderSide:
                  const BorderSide(color: AppColors.primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.r),
              borderSide: const BorderSide(color: AppColors.errorColor),
            ),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          ),
          style: GoogleFonts.cairo(fontSize: 14.sp),
        ),
        SizedBox(height: 16.h),
      ],
    );
  }
}

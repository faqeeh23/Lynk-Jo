// lib/features/profile/saved_addresses_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/models/address_model.dart';
import '../../core/providers/addresses_provider.dart';
import '../../core/theme/app_colors.dart';
import 'widgets/address_form_dialog.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(savedAddressesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const HeroIcon(
              HeroIcons.arrowRight,
              color: AppColors.neutral900,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'العناوين المحفوظة',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
            ),
          ),
        ),
        body: addressesAsync.when(
          data: (addresses) {
            if (addresses.isEmpty) {
              return _buildEmptyState(context);
            }
            return ListView.builder(
              padding: EdgeInsets.all(20.w),
              itemCount: addresses.length,
              itemBuilder: (context, index) {
                return _AddressCard(
                  address: addresses[index],
                  onEdit: () => _showAddressDialog(context, ref,
                      address: addresses[index]),
                  onDelete: () =>
                      _deleteAddress(context, ref, addresses[index].id),
                  onSetDefault: () =>
                      _setDefault(context, ref, addresses[index].id),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              'حدث خطأ في تحميل العناوين',
              style: GoogleFonts.cairo(color: AppColors.errorColor),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddressDialog(context, ref),
          backgroundColor: AppColors.primaryColor,
          label: Text(
            'إضافة عنوان',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          icon: const HeroIcon(
            HeroIcons.plus,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const HeroIcon(
            HeroIcons.mapPin,
            size: 64,
            color: AppColors.neutral400,
          ),
          SizedBox(height: 16.h),
          Text(
            'لا توجد عناوين محفوظة',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral700,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'أضف عنوانك لتسهيل عملية الشراء',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddressDialog(BuildContext context, WidgetRef ref,
      {SavedAddress? address}) {
    showDialog(
      context: context,
      builder: (context) => AddressFormDialog(address: address),
    ).then((saved) {
      if (saved == true) {
        ref.invalidate(savedAddressesProvider);
      }
    });
  }

  void _deleteAddress(BuildContext context, WidgetRef ref, String addressId) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حذف العنوان',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
          content: Text('هل أنت متأكد من حذف هذا العنوان؟',
              style: GoogleFonts.cairo()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.neutral600)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final success = await ref
                    .read(addressNotifierProvider.notifier)
                    .deleteAddress(addressId);
                if (success) {
                  ref.invalidate(savedAddressesProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('تم حذف العنوان', style: GoogleFonts.cairo()),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              child: Text('حذف',
                  style: GoogleFonts.cairo(
                      color: AppColors.errorColor,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _setDefault(
      BuildContext context, WidgetRef ref, String addressId) async {
    final success = await ref
        .read(addressNotifierProvider.notifier)
        .setDefaultAddress(addressId);
    if (success) {
      ref.invalidate(savedAddressesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('تم تعيين العنوان كافتراضي', style: GoogleFonts.cairo()),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}

class _AddressCard extends StatelessWidget {
  final SavedAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color:
              address.isDefault ? AppColors.primaryColor : AppColors.neutral100,
          width: address.isDefault ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: _getLabelColor(address.label).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  address.label,
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: _getLabelColor(address.label),
                  ),
                ),
              ),
              if (address.isDefault) ...[
                SizedBox(width: 8.w),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HeroIcon(HeroIcons.check,
                          size: 12, color: AppColors.primaryColor),
                      SizedBox(width: 4.w),
                      Text(
                        'افتراضي',
                        style: GoogleFonts.cairo(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              PopupMenuButton(
                icon: const HeroIcon(HeroIcons.ellipsisVertical,
                    size: 20, color: AppColors.neutral600),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    onTap: onEdit,
                    child: Row(
                      children: [
                        const HeroIcon(HeroIcons.pencil, size: 16),
                        SizedBox(width: 8.w),
                        Text('تعديل', style: GoogleFonts.cairo()),
                      ],
                    ),
                  ),
                  if (!address.isDefault)
                    PopupMenuItem(
                      onTap: onSetDefault,
                      child: Row(
                        children: [
                          const HeroIcon(HeroIcons.check, size: 16),
                          SizedBox(width: 8.w),
                          Text('تعيين كافتراضي', style: GoogleFonts.cairo()),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    onTap: onDelete,
                    child: Row(
                      children: [
                        const HeroIcon(HeroIcons.trash,
                            size: 16, color: AppColors.errorColor),
                        SizedBox(width: 8.w),
                        Text('حذف',
                            style:
                                GoogleFonts.cairo(color: AppColors.errorColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // Name and phone
          Text(
            address.fullName,
            style: GoogleFonts.cairo(
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            address.phoneNumber,
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: AppColors.neutral600,
            ),
          ),

          SizedBox(height: 8.h),

          // Address
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2.h),
                child: const HeroIcon(HeroIcons.mapPin,
                    size: 16, color: AppColors.neutral500),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  address.formattedAddress,
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral700,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),

          if (address.specialDirections != null &&
              address.specialDirections!.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: AppColors.neutral50,
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Row(
                children: [
                  const HeroIcon(HeroIcons.informationCircle,
                      size: 14, color: AppColors.neutral600),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      address.specialDirections!,
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: AppColors.neutral700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getLabelColor(String label) {
    switch (label) {
      case 'منزل':
        return Colors.blue;
      case 'عمل':
        return Colors.purple;
      default:
        return AppColors.neutral600;
    }
  }
}

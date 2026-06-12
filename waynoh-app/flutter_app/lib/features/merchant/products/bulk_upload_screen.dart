import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';

class BulkUploadScreen extends ConsumerStatefulWidget {
  const BulkUploadScreen({super.key});

  @override
  ConsumerState<BulkUploadScreen> createState() => _BulkUploadScreenState();
}

class _BulkUploadScreenState extends ConsumerState<BulkUploadScreen> {
  PlatformFile? _selectedFile;
  bool _isUploading = false;
  Map<String, dynamic>? _result;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedFile = result.files.first;
        _result = null;
      });
    }
  }

  Future<void> _upload() async {
    if (_selectedFile == null) return;

    setState(() {
      _isUploading = true;
      _result = null;
    });

    try {
      final bytes = _selectedFile!.bytes;
      if (bytes == null) {
        setState(() => _isUploading = false);
        return;
      }

      final result = await ref
          .read(merchantRepositoryProvider)
          .bulkUploadProducts(bytes, _selectedFile!.name);

      if (mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('فشل في رفع الملف: ${f.message}',
                style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error500,
          )),
          (_) => setState(() => _result = {'success': true}),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في رفع الملف: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error500,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'استيراد جماعي',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E293B),
            fontSize: 18.sp,
          ),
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header info card
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const HeroIcon(
                    HeroIcons.arrowUpTray,
                    size: 48,
                    color: AppColors.primary500,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'رفع منتجات بالجملة',
                    style: GoogleFonts.cairo(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'ارفع ملف CSV أو Excel لإضافة منتجات متعددة دفعة واحدة',
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      color: AppColors.neutral500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            SizedBox(height: 16.h),

            // Required columns info
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          color: Color(0xFFF59E0B), size: 20),
                      SizedBox(width: 8.w),
                      Text(
                        'الأعمدة المطلوبة',
                        style: GoogleFonts.cairo(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  _buildColumnInfo('name_ar', 'اسم المنتج (مطلوب)', true),
                  _buildColumnInfo('price', 'السعر (مطلوب)', true),
                  _buildColumnInfo('category', 'الفئة', false),
                  _buildColumnInfo('description', 'الوصف', false),
                  _buildColumnInfo('sizes', 'المقاسات (مفصولة بفاصلة)', false),
                  _buildColumnInfo('colors', 'الألوان (مفصولة بفاصلة)', false),
                  _buildColumnInfo('quantity', 'الكمية', false),
                  _buildColumnInfo('audience', 'الفئة المستهدفة', false),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            // File picker
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: _selectedFile != null
                        ? AppColors.primary500
                        : const Color(0xFFCBD5E1),
                    width: _selectedFile != null ? 2 : 1,
                    style: _selectedFile != null
                        ? BorderStyle.solid
                        : BorderStyle.solid,
                  ),
                ),
                child: Center(
                  child: _selectedFile == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const HeroIcon(
                              HeroIcons.document,
                              size: 32,
                              color: AppColors.neutral400,
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              'اضغط لاختيار ملف CSV / XLSX',
                              style: GoogleFonts.cairo(
                                fontSize: 14.sp,
                                color: AppColors.neutral500,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const HeroIcon(
                              HeroIcons.documentCheck,
                              size: 28,
                              color: AppColors.primary500,
                            ),
                            SizedBox(width: 12.w),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedFile!.name,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                                Text(
                                  '${(_selectedFile!.size / 1024).toStringAsFixed(1)} KB',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.sp,
                                    color: AppColors.neutral400,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(width: 12.w),
                            GestureDetector(
                              onTap: _pickFile,
                              child: const Icon(
                                Icons.swap_horiz,
                                color: AppColors.primary500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),

            SizedBox(height: 20.h),

            // Upload button
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed:
                    (_selectedFile != null && !_isUploading) ? _upload : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  elevation: 0,
                ),
                child: _isUploading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const HeroIcon(
                            HeroIcons.arrowUpTray,
                            size: 20,
                            color: Colors.white,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            'رفع واستيراد',
                            style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // Results
            if (_result != null) ...[
              SizedBox(height: 24.h),
              _buildResultCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildColumnInfo(String column, String description, bool required) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
            decoration: BoxDecoration(
              color:
                  required ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(4.r),
            ),
            child: Text(
              column,
              style: GoogleFonts.sourceCodePro(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: required
                    ? const Color(0xFF166534)
                    : const Color(0xFF475569),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            description,
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              color: const Color(0xFF78350F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final imported = _result!['imported'] ?? 0;
    final totalRows = _result!['total_rows'] ?? 0;
    final errors = (_result!['errors'] as List?) ?? [];
    final success = imported > 0;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: success ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: success ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                success ? Icons.check_circle : Icons.error,
                color:
                    success ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
              ),
              SizedBox(width: 8.w),
              Text(
                success ? 'تم الاستيراد بنجاح!' : 'حدثت أخطاء',
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: success
                      ? const Color(0xFF166534)
                      : const Color(0xFF991B1B),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            'تم استيراد $imported من $totalRows منتج',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              color: const Color(0xFF475569),
            ),
          ),
          if (errors.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Text(
              'أخطاء:',
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF991B1B),
              ),
            ),
            ...errors.map((e) => Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Text(
                    '• $e',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: const Color(0xFF991B1B),
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

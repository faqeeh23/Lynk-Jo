// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/models/order_model.dart';
import '../../core/theme/app_colors.dart';

class OrderReceiptScreen extends StatelessWidget {
  final Order order;
  const OrderReceiptScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios_new, color: AppColors.neutral900),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'فاتورة الطلب',
          style: GoogleFonts.cairo(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.neutral900,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.primary500),
            tooltip: 'مشاركة / طباعة',
            onPressed: () => _shareAsPdf(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 20.h),
        child: Column(
          children: [
            _buildReceiptCard(context),
            SizedBox(height: 20.h),
            _buildShareButton(context),
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── Main receipt card ─────────────────────────────
  Widget _buildReceiptCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          const _DashedDivider(),
          _buildOrderMeta(),
          const _DashedDivider(),
          _buildItemsTable(),
          const _DashedDivider(),
          _buildPriceSummary(),
          const _DashedDivider(),
          _buildShippingInfo(),
          const _DashedDivider(),
          _buildPaymentMethod(),
          _buildFooter(),
        ],
      ),
    );
  }

  // ───────────────── Header ─────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary600, AppColors.primary400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: const Icon(Icons.receipt_long,
                    color: Colors.white, size: 28),
              ),
              SizedBox(width: 12.w),
              Text(
                'Lynk',
                style: GoogleFonts.cairo(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            'فاتورة شراء',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── Order meta ──────────────────────────────────────────────
  Widget _buildOrderMeta() {
    final dateStr = order.createdAt != null
        ? DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(order.createdAt!)
        : 'غير معروف';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        children: [
          _MetaRow(
              label: 'رقم الطلب',
              value: '#${order.id.substring(0, 8).toUpperCase()}'),
          SizedBox(height: 6.h),
          _MetaRow(label: 'التاريخ', value: dateStr),
          if (order.storeName != null && order.storeName!.isNotEmpty) ...[
            SizedBox(height: 6.h),
            _MetaRow(label: 'المتجر', value: order.storeName!),
          ],
          SizedBox(height: 6.h),
          _MetaRow(
              label: 'الحالة',
              value: order.statusDisplayAr,
              valueColor: _parseStatusColor(order.statusColor)),
        ],
      ),
    );
  }

  Color _parseStatusColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return AppColors.neutral600;
    }
  }

  // ───────────────── Items table ─────────────────────────────────────────────
  Widget _buildItemsTable() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المنتجات',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral700,
            ),
          ),
          SizedBox(height: 10.h),
          // Table header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: const Row(
              children: [
                _TableHeader('المنتج', flex: 4),
                _TableHeader('الكمية', flex: 1),
                _TableHeader('السعر', flex: 2),
                _TableHeader('الإجمالي', flex: 2),
              ],
            ),
          ),
          SizedBox(height: 6.h),
          ...order.items.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color:
                    idx.isEven ? Colors.transparent : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.color != null || item.size != null)
                          Text(
                            [
                              if (item.color != null) item.color!,
                              if (item.size != null) item.size!,
                            ].join(' / '),
                            style: GoogleFonts.cairo(
                              fontSize: 10.sp,
                              color: AppColors.neutral500,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      '${item.quantity}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 12.sp),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      item.price.toStringAsFixed(2),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 12.sp),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      item.total.toStringAsFixed(2),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ───────────────── Price summary ───────────────────────────────────────────
  Widget _buildPriceSummary() {
    final itemsTotal = order.subTotal ??
        (order.itemsSubtotal > 0
            ? order.itemsSubtotal
            : order.items.fold<double>(0.0, (s, i) => s + i.total));
    final deliveryFee = order.deliveryFee;
    final discount = order.discountAmount ?? 0.0;
    final tax = order.taxAmount ?? 0.0;
    final grand = order.grandTotal ?? order.totalPrice;
    final currency = order.currency;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        children: [
          _PriceRow(
              label: 'المجموع الفرعي',
              value: '${itemsTotal.toStringAsFixed(2)} $currency'),
          if (deliveryFee > 0) ...[
            SizedBox(height: 6.h),
            _PriceRow(
                label: 'رسوم التوصيل',
                value: '${deliveryFee.toStringAsFixed(2)} $currency'),
          ],
          if (discount > 0) ...[
            SizedBox(height: 6.h),
            _PriceRow(
              label: order.couponCode != null
                  ? 'خصم (${order.couponCode})'
                  : 'الخصم',
              value: '- ${discount.toStringAsFixed(2)} $currency',
              valueColor: const Color(0xFF10B981),
            ),
          ],
          if (tax > 0) ...[
            SizedBox(height: 6.h),
            _PriceRow(
                label: 'الضريبة', value: '${tax.toStringAsFixed(2)} $currency'),
          ],
          SizedBox(height: 10.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary600, AppColors.primary400],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${grand.toStringAsFixed(2)} $currency',
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'الإجمالي الكلي',
                  style: GoogleFonts.cairo(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── Shipping info ──────────────────────────────────────────
  Widget _buildShippingInfo() {
    final s = order.shippingDetails;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'معلومات التوصيل',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral700,
            ),
          ),
          SizedBox(height: 8.h),
          _MetaRow(label: 'الاسم', value: s.fullName),
          SizedBox(height: 4.h),
          _MetaRow(label: 'الهاتف', value: s.phoneNumber),
          SizedBox(height: 4.h),
          _MetaRow(label: 'المحافظة', value: s.governorate),
          SizedBox(height: 4.h),
          _MetaRow(label: 'العنوان', value: s.detailedAddress),
        ],
      ),
    );
  }

  // ───────────────── Payment method ─────────────────────────────────────────
  Widget _buildPaymentMethod() {
    String payLabel;
    IconData payIcon;
    switch (order.paymentMethod.toLowerCase()) {
      case 'zaincash':
        payLabel = 'زين كاش';
        payIcon = Icons.phone_android;
        break;
      case 'cliq':
        payLabel = 'CliQ';
        payIcon = Icons.account_balance;
        break;
      default:
        payLabel = 'دفع عند الاستلام';
        payIcon = Icons.payments_outlined;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(payIcon, size: 18, color: AppColors.primary500),
              SizedBox(width: 8.w),
              Text(
                payLabel,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Text(
            'طريقة الدفع',
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── Footer ─────────────────────────────────────────────────
  Widget _buildFooter() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20.r)),
      ),
      child: Column(
        children: [
          // Barcode-style decoration
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              28,
              (i) => Container(
                width: i.isEven ? 2.w : 1.w,
                height: 28.h,
                margin: EdgeInsets.symmetric(horizontal: 0.8.w),
                color: AppColors.neutral900
                    .withValues(alpha: i.isEven ? 0.8 : 0.3),
              ),
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'شكراً لتسوّقك معنا!',
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: AppColors.neutral500,
            ),
          ),
          Text(
            'Lynk © ${DateTime.now().year}',
            style: GoogleFonts.cairo(
              fontSize: 11.sp,
              color: AppColors.neutral400,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── Share button ───────────────────────────────────────────
  Widget _buildShareButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _shareAsPdf(context),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(
          'مشاركة / تحميل الفاتورة PDF',
          style: GoogleFonts.cairo(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary600,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 14.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  // ───────────────── PDF Generation ─────────────────────────────────────────
  Future<void> _shareAsPdf(BuildContext context) async {
    try {
      final pdfBytes = await _generatePdf();
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'Lynk-receipt-${order.id.substring(0, 8)}.pdf',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل إنشاء الفاتورة: $e',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }

  Future<Uint8List> _generatePdf() async {
    final doc = pw.Document();

    // Load Arabic-compatible font (use Helvetica as fallback – pdf package built-in)
    final ttf = await _loadArabicFont();

    final double itemsTotal = order.subTotal ??
        (order.itemsSubtotal > 0
            ? order.itemsSubtotal
            : order.items.fold<double>(0.0, (s, i) => s + i.total));
    final grand = order.grandTotal ?? order.totalPrice;
    final currency = order.currency;

    final dateStr = order.createdAt != null
        ? DateFormat('yyyy/MM/dd').format(order.createdAt!)
        : '';

    pw.TextStyle cairoStyle({
      double fontSize = 12,
      pw.FontWeight weight = pw.FontWeight.normal,
      PdfColor color = PdfColors.black,
    }) =>
        pw.TextStyle(
          font: ttf,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
        );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF2563EB),
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('#${order.id.substring(0, 8).toUpperCase()}',
                            style: cairoStyle(
                                fontSize: 11,
                                color: const PdfColor(1, 1, 1, 0.7))),
                        pw.Text(dateStr,
                            style: cairoStyle(
                                fontSize: 11,
                                color: const PdfColor(1, 1, 1, 0.7))),
                      ],
                    ),
                    pw.Text('Lynk',
                        style: cairoStyle(
                            fontSize: 24,
                            weight: pw.FontWeight.bold,
                            color: PdfColors.white)),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Items table
              pw.Text('المنتجات',
                  style: cairoStyle(fontSize: 14, weight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(
                    color: const PdfColor.fromInt(0xFFE2E8F0), width: 0.5),
                children: [
                  // Header row
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFFF1F5F9)),
                    children: [
                      _pdfCell(
                          'المنتج', cairoStyle(weight: pw.FontWeight.bold)),
                      _pdfCell(
                          'الكمية', cairoStyle(weight: pw.FontWeight.bold)),
                      _pdfCell('السعر', cairoStyle(weight: pw.FontWeight.bold)),
                      _pdfCell(
                          'الإجمالي', cairoStyle(weight: pw.FontWeight.bold)),
                    ],
                  ),
                  ...order.items.map(
                    (item) => pw.TableRow(
                      children: [
                        _pdfCell(item.name, cairoStyle()),
                        _pdfCell('${item.quantity}', cairoStyle()),
                        _pdfCell('${item.price.toStringAsFixed(2)} $currency',
                            cairoStyle()),
                        _pdfCell('${item.total.toStringAsFixed(2)} $currency',
                            cairoStyle(weight: pw.FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // Price summary
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
                pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      _pdfSummaryRow(
                          'المجموع الفرعي',
                          '${itemsTotal.toStringAsFixed(2)} $currency',
                          cairoStyle()),
                      if (order.deliveryFee > 0)
                        _pdfSummaryRow(
                            'التوصيل',
                            '${order.deliveryFee.toStringAsFixed(2)} $currency',
                            cairoStyle()),
                      if ((order.discountAmount ?? 0) > 0)
                        _pdfSummaryRow(
                            'الخصم',
                            '- ${order.discountAmount!.toStringAsFixed(2)} $currency',
                            cairoStyle(
                                color: const PdfColor.fromInt(0xFF10B981))),
                      pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
                      _pdfSummaryRow(
                        'الإجمالي الكلي',
                        '${grand.toStringAsFixed(2)} $currency',
                        cairoStyle(
                            fontSize: 16,
                            weight: pw.FontWeight.bold,
                            color: const PdfColor.fromInt(0xFF2563EB)),
                      ),
                    ]),
              ]),
              pw.SizedBox(height: 16),

              // Shipping info
              pw.Text('معلومات التوصيل',
                  style: cairoStyle(fontSize: 14, weight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text(
                  '${order.shippingDetails.fullName}  |  ${order.shippingDetails.phoneNumber}',
                  style: cairoStyle()),
              pw.Text(
                  '${order.shippingDetails.governorate} - ${order.shippingDetails.detailedAddress}',
                  style: cairoStyle()),
              pw.SizedBox(height: 20),

              // Footer
              pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
              pw.Center(
                child: pw.Text(
                  'شكراً لتسوّقك معنا! | Lynk © ${DateTime.now().year}',
                  style: cairoStyle(
                      fontSize: 10, color: const PdfColor.fromInt(0xFF94A3B8)),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfCell(String text, pw.TextStyle style) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: style, textAlign: pw.TextAlign.right),
    );
  }

  pw.Widget _pdfSummaryRow(String label, String value, pw.TextStyle style) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(children: [
        pw.Text(value, style: style),
        pw.SizedBox(width: 40),
        pw.Text(label, style: style),
      ]),
    );
  }

  Future<pw.Font> _loadArabicFont() async {
    try {
      // Try to load Cairo font from assets if available
      final fontData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      return pw.Font.ttf(fontData.buffer.asByteData());
    } catch (_) {
      // Fallback to built-in Helvetica (no Arabic shaping but renders)
      return pw.Font.helvetica();
    }
  }
}

// ─────────────────────────────── Helper Widgets ────────────────────────────

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: LayoutBuilder(builder: (ctx, constraints) {
        const dashWidth = 6.0;
        const dashSpace = 4.0;
        final count =
            (constraints.constrainWidth() / (dashWidth + dashSpace)).floor();
        return Row(
          children: List.generate(count, (_) {
            return Container(
              width: dashWidth,
              height: 1,
              margin: const EdgeInsets.only(right: dashSpace),
              color: const Color(0xFFE2E8F0),
            );
          }),
        );
      }),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _MetaRow({required this.label, required this.value, this.valueColor});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.neutral900,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 13.sp,
            color: AppColors.neutral500,
          ),
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _PriceRow({required this.label, required this.value, this.valueColor});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.neutral800,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 13.sp,
            color: AppColors.neutral600,
          ),
        ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  final String text;
  final int flex;
  const _TableHeader(this.text, {required this.flex});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.cairo(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.neutral600,
        ),
      ),
    );
  }
}

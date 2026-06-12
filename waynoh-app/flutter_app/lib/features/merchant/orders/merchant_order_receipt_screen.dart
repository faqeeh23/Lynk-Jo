// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

/// Merchant-side receipt screen that works with raw order map data (string keys).
class MerchantOrderReceiptScreen extends StatelessWidget {
  final Map<String, dynamic> order;
  const MerchantOrderReceiptScreen({super.key, required this.order});

  // ── helpers ───────────────────────────────────────────────────────────────
  String get _orderId => (order['id'] ?? '').toString();
  String get _shortId => _orderId.length >= 8
      ? _orderId.substring(0, 8).toUpperCase()
      : _orderId.toUpperCase();
  DateTime? get _date => order['created_at'] != null
      ? DateTime.tryParse(order['created_at'].toString())
      : null;
  List<dynamic> get _items => (order['items'] as List?) ?? [];
  Map<String, dynamic> get _shipping =>
      (order['shipping_details'] as Map<String, dynamic>?) ?? {};
  double get _itemsTotal {
    final sub = order['items_subtotal'] ?? order['sub_total'];
    if (sub != null) return (sub as num).toDouble();
    return _items.fold(
        0.0,
        (sum, i) =>
            sum +
            ((i['price'] as num?)?.toDouble() ?? 0) *
                ((i['quantity'] as num?)?.toInt() ?? 1));
  }

  double get _deliveryFee => (order['delivery_fee'] as num?)?.toDouble() ?? 0.0;
  double get _discount => (order['discount_amount'] as num?)?.toDouble() ?? 0.0;
  double get _tax => (order['tax_amount'] as num?)?.toDouble() ?? 0.0;
  double get _grand =>
      (order['grand_total'] as num?)?.toDouble() ??
      (order['total_price'] as num?)?.toDouble() ??
      0.0;
  String get _currency => order['currency']?.toString() ?? 'JOD';
  String get _paymentMethod => order['payment_method']?.toString() ?? 'cash';
  String get _statusLabel {
    switch ((order['status'] ?? '').toString().toLowerCase()) {
      case 'pending':
        return 'قيد الانتظار';
      case 'processing':
        return 'جاري التجهيز';
      case 'shipped':
        return 'تم الشحن';
      case 'delivered':
        return 'تم التوصيل';
      case 'cancelled':
        return 'ملغي';
      default:
        return order['status']?.toString() ?? '';
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────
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
            tooltip: 'طباعة / مشاركة',
            onPressed: () => _shareAsPdf(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 20.h),
        child: Column(
          children: [
            _buildReceiptCard(),
            SizedBox(height: 20.h),
            _buildPrintButton(context),
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard() {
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
          _buildDash(),
          _buildMeta(),
          _buildDash(),
          _buildItemsTable(),
          _buildDash(),
          _buildPriceSummary(),
          _buildDash(),
          _buildShippingInfo(),
          _buildDash(),
          _buildPaymentRow(),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildDash() => Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: LayoutBuilder(builder: (_, c) {
          final count = (c.constrainWidth() / 10).floor();
          return Row(
            children: List.generate(
                count,
                (_) => Container(
                    width: 6,
                    height: 1,
                    margin: const EdgeInsets.only(right: 4),
                    color: const Color(0xFFE2E8F0))),
          );
        }),
      );

  Widget _buildHeader() {
    final dateStr = _date != null
        ? DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(_date!)
        : '';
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
              Text('Lynk',
                  style: GoogleFonts.cairo(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 1.5)),
            ],
          ),
          SizedBox(height: 4.h),
          Text('فاتورة شراء للتاجر',
              style: GoogleFonts.cairo(
                  fontSize: 13.sp,
                  color: Colors.white.withValues(alpha: 0.85))),
          if (dateStr.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Text(dateStr,
                style: GoogleFonts.cairo(
                    fontSize: 11.sp,
                    color: Colors.white.withValues(alpha: 0.7))),
          ],
        ],
      ),
    );
  }

  Widget _buildMeta() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        children: [
          _row('رقم الطلب', '#$_shortId'),
          SizedBox(height: 6.h),
          _row('الحالة', _statusLabel, valueColor: const Color(0xFF2563EB)),
          if ((order['store_name'] ?? '').toString().isNotEmpty) ...[
            SizedBox(height: 6.h),
            _row('المتجر', order['store_name'].toString()),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsTable() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('المنتجات',
              style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral700)),
          SizedBox(height: 10.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8.r)),
            child: Row(
              children: [
                _th('المنتج', 4),
                _th('الكمية', 1),
                _th('السعر', 2),
                _th('الإجمالي', 2),
              ],
            ),
          ),
          SizedBox(height: 6.h),
          ..._items.asMap().entries.map((e) {
            final idx = e.key;
            final item = e.value as Map;
            final name = item['name'] ?? item['name_ar'] ?? '';
            final qty = (item['quantity'] as num?)?.toInt() ?? 1;
            final price = (item['price'] as num?)?.toDouble() ?? 0.0;
            final total = price * qty;
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              color: idx.isEven ? Colors.transparent : const Color(0xFFF8FAFC),
              child: Row(
                children: [
                  Expanded(
                      flex: 4,
                      child: Text(name.toString(),
                          style: GoogleFonts.cairo(
                              fontSize: 12.sp, fontWeight: FontWeight.w600),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis)),
                  Expanded(
                      flex: 1,
                      child: Text('$qty',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(fontSize: 12.sp))),
                  Expanded(
                      flex: 2,
                      child: Text(price.toStringAsFixed(2),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(fontSize: 12.sp))),
                  Expanded(
                      flex: 2,
                      child: Text(total.toStringAsFixed(2),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                              fontSize: 12.sp, fontWeight: FontWeight.w700))),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPriceSummary() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        children: [
          _row(
              'المجموع الفرعي', '${_itemsTotal.toStringAsFixed(2)} $_currency'),
          if (_deliveryFee > 0) ...[
            SizedBox(height: 6.h),
            _row('رسوم التوصيل',
                '${_deliveryFee.toStringAsFixed(2)} $_currency'),
          ],
          if (_discount > 0) ...[
            SizedBox(height: 6.h),
            _row('الخصم', '- ${_discount.toStringAsFixed(2)} $_currency',
                valueColor: const Color(0xFF10B981)),
          ],
          if (_tax > 0) ...[
            SizedBox(height: 6.h),
            _row('الضريبة', '${_tax.toStringAsFixed(2)} $_currency'),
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
                Text('${_grand.toStringAsFixed(2)} $_currency',
                    style: GoogleFonts.cairo(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                Text('الإجمالي الكلي',
                    style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShippingInfo() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('معلومات العميل والتوصيل',
              style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral700)),
          SizedBox(height: 8.h),
          if (_shipping['full_name'] != null)
            _row('الاسم', _shipping['full_name'].toString()),
          if (_shipping['phone_number'] != null) ...[
            SizedBox(height: 4.h),
            _row('الهاتف', _shipping['phone_number'].toString()),
          ],
          if (_shipping['governorate'] != null) ...[
            SizedBox(height: 4.h),
            _row('المحافظة', _shipping['governorate'].toString()),
          ],
          if (_shipping['detailed_address'] != null) ...[
            SizedBox(height: 4.h),
            _row('العنوان', _shipping['detailed_address'].toString()),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentRow() {
    String label;
    IconData icon;
    switch (_paymentMethod.toLowerCase()) {
      case 'zaincash':
        label = 'زين كاش';
        icon = Icons.phone_android;
        break;
      case 'cliq':
        label = 'CliQ';
        icon = Icons.account_balance;
        break;
      default:
        label = 'دفع عند الاستلام';
        icon = Icons.payments_outlined;
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary500),
              SizedBox(width: 8.w),
              Text(label,
                  style: GoogleFonts.cairo(
                      fontSize: 14.sp, fontWeight: FontWeight.w600)),
            ],
          ),
          Text('طريقة الدفع',
              style: GoogleFonts.cairo(
                  fontSize: 13.sp, color: AppColors.neutral500)),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20.r)),
      ),
      child: Column(
        children: [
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
          Text('شكراً لتسوّقك معنا!',
              style: GoogleFonts.cairo(
                  fontSize: 13.sp, color: AppColors.neutral500)),
          Text('Lynk © ${DateTime.now().year}',
              style: GoogleFonts.cairo(
                  fontSize: 11.sp, color: AppColors.neutral400)),
        ],
      ),
    );
  }

  Widget _buildPrintButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _shareAsPdf(context),
        icon: const Icon(Icons.print_outlined),
        label: Text('طباعة / مشاركة الفاتورة PDF',
            style: GoogleFonts.cairo(
                fontSize: 15.sp, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary600,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 14.h),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
          elevation: 0,
        ),
      ),
    );
  }

  // ── helpers ───────────────────────────────────────────────────────────────
  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(value,
              textAlign: TextAlign.left,
              style: GoogleFonts.cairo(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.neutral900)),
        ),
        SizedBox(width: 8.w),
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 13.sp, color: AppColors.neutral500)),
      ],
    );
  }

  Widget _th(String text, int flex) {
    return Expanded(
      flex: flex,
      child: Text(text,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral600)),
    );
  }

  // ── PDF ───────────────────────────────────────────────────────────────────
  Future<void> _shareAsPdf(BuildContext ctx) async {
    try {
      final bytes = await _buildPdf();
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Lynk-merchant-receipt-$_shortId.pdf',
      );
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
          content: Text('فشل إنشاء الفاتورة: $e', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.errorColor,
        ));
      }
    }
  }

  Future<Uint8List> _buildPdf() async {
    final doc = pw.Document();
    pw.Font font;
    try {
      final data = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      font = pw.Font.ttf(data.buffer.asByteData());
    } catch (_) {
      font = pw.Font.helvetica();
    }

    pw.TextStyle ts({
      double fs = 12,
      pw.FontWeight w = pw.FontWeight.normal,
      PdfColor c = PdfColors.black,
    }) =>
        pw.TextStyle(font: font, fontSize: fs, fontWeight: w, color: c);

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      build: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF2563EB),
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(8))),
              child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('#$_shortId',
                              style:
                                  ts(fs: 11, c: const PdfColor(1, 1, 1, 0.7))),
                          if (_date != null)
                            pw.Text(DateFormat('yyyy/MM/dd').format(_date!),
                                style: ts(
                                    fs: 11, c: const PdfColor(1, 1, 1, 0.7))),
                        ]),
                    pw.Text('Lynk',
                        style: ts(
                            fs: 24, w: pw.FontWeight.bold, c: PdfColors.white)),
                  ]),
            ),
            pw.SizedBox(height: 20),
            pw.Text('المنتجات', style: ts(fs: 14, w: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(
                  color: const PdfColor.fromInt(0xFFE2E8F0), width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF1F5F9)),
                  children: [
                    _pCell('المنتج', ts(w: pw.FontWeight.bold)),
                    _pCell('الكمية', ts(w: pw.FontWeight.bold)),
                    _pCell('السعر', ts(w: pw.FontWeight.bold)),
                    _pCell('الإجمالي', ts(w: pw.FontWeight.bold)),
                  ],
                ),
                ..._items.map((item) {
                  final i = item as Map;
                  final n = i['name'] ?? i['name_ar'] ?? '';
                  final q = (i['quantity'] as num?)?.toInt() ?? 1;
                  final p = (i['price'] as num?)?.toDouble() ?? 0;
                  return pw.TableRow(children: [
                    _pCell(n.toString(), ts()),
                    _pCell('$q', ts()),
                    _pCell('${p.toStringAsFixed(2)} $_currency', ts()),
                    _pCell('${(p * q).toStringAsFixed(2)} $_currency',
                        ts(w: pw.FontWeight.bold)),
                  ]);
                }),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _pSum('المجموع الفرعي',
                        '${_itemsTotal.toStringAsFixed(2)} $_currency', ts()),
                    if (_deliveryFee > 0)
                      _pSum(
                          'التوصيل',
                          '${_deliveryFee.toStringAsFixed(2)} $_currency',
                          ts()),
                    if (_discount > 0)
                      _pSum(
                          'الخصم',
                          '- ${_discount.toStringAsFixed(2)} $_currency',
                          ts(c: const PdfColor.fromInt(0xFF10B981))),
                    pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
                    _pSum(
                        'الإجمالي',
                        '${_grand.toStringAsFixed(2)} $_currency',
                        ts(
                            fs: 16,
                            w: pw.FontWeight.bold,
                            c: const PdfColor.fromInt(0xFF2563EB))),
                  ]),
            ]),
            pw.SizedBox(height: 16),
            pw.Text('معلومات العميل', style: ts(fs: 14, w: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            if (_shipping['full_name'] != null)
              pw.Text(
                  '${_shipping['full_name']}  |  ${_shipping['phone_number'] ?? ''}',
                  style: ts()),
            if (_shipping['governorate'] != null)
              pw.Text(
                  '${_shipping['governorate']} - ${_shipping['detailed_address'] ?? ''}',
                  style: ts()),
            pw.SizedBox(height: 20),
            pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
            pw.Center(
                child: pw.Text('Lynk © ${DateTime.now().year}',
                    style: ts(fs: 10, c: const PdfColor.fromInt(0xFF94A3B8)))),
          ],
        ),
      ),
    ));
    return doc.save();
  }

  pw.Widget _pCell(String text, pw.TextStyle style) => pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: style, textAlign: pw.TextAlign.right));

  pw.Widget _pSum(String label, String value, pw.TextStyle style) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(children: [
          pw.Text(value, style: style),
          pw.SizedBox(width: 40),
          pw.Text(label, style: style),
        ]),
      );
}

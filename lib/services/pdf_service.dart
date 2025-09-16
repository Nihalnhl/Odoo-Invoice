import 'dart:io';
import 'dart:typed_data';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:pdf/pdf.dart';

import 'package:pdf/widgets.dart' as pw;


import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'odoo_api_service.dart';

class PdfService {
  static final PdfService _instance = PdfService._internal();
  factory PdfService() => _instance;
  PdfService._internal();

  final OdooApiService _apiService = OdooApiService();

  // Generate invoice PDF with Odoo layout settings
  Future<Uint8List> generateInvoicePdf(Map<String, dynamic> invoice) async {
    final pdf = pw.Document();
    
    // Get company information and layout settings from Odoo
    final companyInfo = await _getCompanyInfo();
    
    // Get current layout from Odoo
    final currentLayout = await _apiService.getCurrentDocumentLayout();
    final layoutName = currentLayout?['name'] ?? 'external_layout_standard';
    
    print('PDF Generation - Using layout: $layoutName (ID: ${currentLayout?['id']})');
    
    // Get invoice lines
    final lines = invoice['invoice_lines'] as List<dynamic>? ?? [];
    
    // Calculate totals
    final subtotal = lines.fold<double>(0.0, (sum, line) => 
        sum + (_safeDouble(line['price_subtotal'])));
    final total = _safeDouble(invoice['amount_total']);
    final taxAmount = total - subtotal;

    // Generate PDF based on selected layout
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _getLayoutMargins(layoutName),
        build: (pw.Context context) {
          return _buildLayoutContent(invoice, companyInfo, lines, subtotal, taxAmount, total, layoutName);
        },
      ),
    );

    return pdf.save();
  }

  // Get margins based on layout
  pw.EdgeInsets _getLayoutMargins(String layoutName) {
    switch (layoutName) {
      case 'external_layout_boxed':
        return const pw.EdgeInsets.all(40);
      case 'external_layout_clean':
        return const pw.EdgeInsets.all(24);
      case 'external_layout_bold':
        return const pw.EdgeInsets.all(36);
      case 'external_layout_bubble':
        return const pw.EdgeInsets.all(28);
      default: // standard
        return const pw.EdgeInsets.all(32);
    }
  }

  // Build layout-specific content
  List<pw.Widget> _buildLayoutContent(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
    String layoutName,
  ) {
    print('Building PDF content with layout: $layoutName');
    
    switch (layoutName) {
      case 'external_layout_boxed':
        print('Using BOXED layout');
        return _buildBoxedLayout(invoice, companyInfo, lines, subtotal, taxAmount, total);
      case 'external_layout_clean':
        print('Using CLEAN layout');
        return _buildCleanLayout(invoice, companyInfo, lines, subtotal, taxAmount, total);
      case 'external_layout_bold':
        print('Using BOLD layout');
        return _buildBoldLayout(invoice, companyInfo, lines, subtotal, taxAmount, total);
      case 'external_layout_bubble':
        print('Using BUBBLE layout');
        return _buildBubbleLayout(invoice, companyInfo, lines, subtotal, taxAmount, total);
      default: // standard
        print('Using STANDARD layout (default)');
        return _buildStandardLayout(invoice, companyInfo, lines, subtotal, taxAmount, total);
    }
  }

  // Standard layout (default)
  List<pw.Widget> _buildStandardLayout(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    return [
      _buildHeader(invoice, companyInfo),
      pw.SizedBox(height: 20),
      _buildInvoiceInfo(invoice),
      pw.SizedBox(height: 30),
      _buildInvoiceTable(lines, companyInfo),
      pw.SizedBox(height: 20),
      _buildTotalsSection(subtotal, taxAmount, total, companyInfo),
      pw.SizedBox(height: 30),
      _buildFooterNotes(invoice, companyInfo),
    ];
  }

  // Boxed layout with borders
  List<pw.Widget> _buildBoxedLayout(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    return [
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400, width: 2),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        padding: const pw.EdgeInsets.all(20),
        child: pw.Column(
          children: [
            _buildHeader(invoice, companyInfo),
            pw.SizedBox(height: 20),
            _buildInvoiceInfo(invoice),
          ],
        ),
      ),
      pw.SizedBox(height: 30),
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400, width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: _buildInvoiceTable(lines, companyInfo),
      ),
      pw.SizedBox(height: 20),
      _buildTotalsSection(subtotal, taxAmount, total, companyInfo),
      pw.SizedBox(height: 30),
      _buildFooterNotes(invoice, companyInfo),
    ];
  }

  // Clean layout with minimal styling
  List<pw.Widget> _buildCleanLayout(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                _safeString(companyInfo['company_name'], 'Your Company'),
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                _safeString(companyInfo['company_informations'], ''),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Text(
            _getDocumentTitle(invoice),
            style: pw.TextStyle(fontSize: 32, fontWeight: pw.FontWeight.normal, color: PdfColors.grey800),
          ),
        ],
      ),
      pw.Divider(thickness: 0.5, color: PdfColors.grey300),
      pw.SizedBox(height: 20),
      _buildInvoiceInfo(invoice),
      pw.SizedBox(height: 30),
      _buildInvoiceTable(lines, companyInfo),
      pw.SizedBox(height: 20),
      _buildTotalsSection(subtotal, taxAmount, total, companyInfo),
      pw.SizedBox(height: 30),
      _buildFooterNotes(invoice, companyInfo),
    ];
  }

  // Bold layout with strong typography
  List<pw.Widget> _buildBoldLayout(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    final primaryColor = _parseColor(companyInfo['email_primary_color'], PdfColors.blue800);
    return [
      pw.Container(
        width: double.infinity,
        color: primaryColor,
        padding: const pw.EdgeInsets.all(20),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _safeString(companyInfo['company_name'], 'Your Company'),
              style: pw.TextStyle(
                fontSize: 28,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              _getDocumentTitle(invoice),
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 30),
      _buildInvoiceInfo(invoice),
      pw.SizedBox(height: 30),
      _buildInvoiceTable(lines, companyInfo),
      pw.SizedBox(height: 20),
      _buildTotalsSection(subtotal, taxAmount, total, companyInfo),
      pw.SizedBox(height: 30),
      _buildFooterNotes(invoice, companyInfo),
    ];
  }

  // Bubble layout with rounded elements
  List<pw.Widget> _buildBubbleLayout(
    Map<String, dynamic> invoice,
    Map<String, dynamic> companyInfo,
    List<dynamic> lines,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    final primaryColor = _parseColor(companyInfo['email_primary_color'], PdfColors.blue800);
    return [
      pw.Container(
        decoration: pw.BoxDecoration(
          color: primaryColor.shade(0.1),
          borderRadius: pw.BorderRadius.circular(20),
        ),
        padding: const pw.EdgeInsets.all(24),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _safeString(companyInfo['company_name'], 'Your Company'),
                  style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  _safeString(companyInfo['company_informations'], ''),
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
            pw.Container(
              decoration: pw.BoxDecoration(
                color: primaryColor,
                borderRadius: pw.BorderRadius.circular(15),
              ),
              padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: pw.Text(
                _getDocumentTitle(invoice),
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 30),
      _buildInvoiceInfo(invoice),
      pw.SizedBox(height: 30),
      _buildInvoiceTable(lines, companyInfo),
      pw.SizedBox(height: 20),
      _buildTotalsSection(subtotal, taxAmount, total, companyInfo),
      pw.SizedBox(height: 30),
      _buildFooterNotes(invoice, companyInfo),
    ];
  }

  // Get company information from Odoo with robust fallback
  Future<Map<String, dynamic>> _getCompanyInfo() async {
    try {
      final companyInfo = await _apiService.getCompanyInfo();
      
      // Validate and ensure all required fields exist
      return {
        'company_name': companyInfo['company_name']?.toString() ?? 'Your Company',
        'company_informations': companyInfo['company_informations']?.toString() ?? 
            '123 Business Street\nCity, State 12345\nCountry',
        'email_primary_color': companyInfo['email_primary_color']?.toString() ?? '#875A7B',
        'email_secondary_color': companyInfo['email_secondary_color']?.toString() ?? '#010101',
        'external_report_layout_id': companyInfo['external_report_layout_id'],
      };
    } catch (e) {
      print('Error getting company info, using defaults: $e');
      return _getDefaultCompanyInfo();
    }
  }

  // Get default company information as fallback
  Map<String, dynamic> _getDefaultCompanyInfo() {
    return {
      'company_name': 'Your Company',
      'company_informations': '123 Business Street\nCity, State 12345\nCountry',
      'email_primary_color': '#875A7B',
      'email_secondary_color': '#010101',
      'external_report_layout_id': null,
    };
  }

  // Safe string conversion helper
  String _safeString(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    if (value is List && value.isNotEmpty) {
      // Handle Odoo's [id, name] format
      return value.length > 1 ? value[1].toString() : value[0].toString();
    }
    return value.toString();
  }

  // Safe color string conversion
  String _safeColorString(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    return value.toString();
  }

  // Safe double conversion helper
  double _safeDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    if (value is num) return value.toDouble();
    return 0.0;
  }

  // Parse color from hex string
  PdfColor _parseColor(dynamic colorHex, PdfColor defaultColor) {
    final colorString = _safeColorString(colorHex, '');
    if (colorString.isEmpty) return defaultColor;
    try {
      final hex = colorString.replaceAll('#', '');
      if (hex.length == 6) {
        final r = int.parse(hex.substring(0, 2), radix: 16);
        final g = int.parse(hex.substring(2, 4), radix: 16);
        final b = int.parse(hex.substring(4, 6), radix: 16);
        return PdfColor.fromInt(0xFF000000 | (r << 16) | (g << 8) | b);
      }
    } catch (e) {
      print('Error parsing color $colorString: $e');
    }
    return defaultColor;
  }

  // Build PDF header with company information
  pw.Widget _buildHeader(Map<String, dynamic> invoice, Map<String, dynamic> companyInfo) {
    final primaryColor = _parseColor(companyInfo['email_primary_color'], PdfColors.blue800);
    final companyName = _safeString(companyInfo['company_name'], 'Your Company');
    final companyAddress = _safeString(companyInfo['company_informations'], '');
    
    // Parse company address lines
    final addressLines = companyAddress.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              companyName,
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: primaryColor,
              ),
            ),
            pw.SizedBox(height: 5),
            ...addressLines.take(4).map((line) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(
                _safeString(line, '').trim(),
                style: const pw.TextStyle(fontSize: 12),
              ),
            )),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              _getDocumentTitle(invoice),
              style: pw.TextStyle(
                fontSize: 28,
                fontWeight: pw.FontWeight.bold,
                color: primaryColor,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                _safeString(invoice['name'], 'N/A'),
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Build invoice information section
  pw.Widget _buildInvoiceInfo(Map<String, dynamic> invoice) {
    final customer = invoice['partner_id'];
    final customerName = _safeString(customer, 'Unknown Customer');

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Customer information
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Bill To:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      customerName,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text('Customer Address'),
                    pw.Text('City, State ZIP'),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 40),
        
        // Invoice details
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Invoice Details:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800,
                ),
              ),
              pw.SizedBox(height: 8),
              _buildDetailRow('Invoice Date:', _formatDate(invoice['invoice_date'])),
              _buildDetailRow('Due Date:', _formatDate(invoice['invoice_date_due'])),
              _buildDetailRow('Status:', _getStatusText(invoice['state'])),
              if (invoice['ref'] != null)
                _buildDetailRow('Reference:', _safeString(invoice['ref'], '')),
            ],
          ),
        ),
      ],
    );
  }

  // Build invoice lines table with company colors
  pw.Widget _buildInvoiceTable(List<dynamic> lines, Map<String, dynamic> companyInfo) {
    final primaryColor = _parseColor(companyInfo['email_primary_color'], PdfColors.blue800);
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(1.5),
        3: const pw.FlexColumnWidth(1.5),
      },
      children: [
        // Header row
        pw.TableRow(
          decoration: pw.BoxDecoration(color: primaryColor),
          children: [
            _buildTableHeader('Description', primaryColor),
            _buildTableHeader('Qty', primaryColor),
            _buildTableHeader('Unit Price', primaryColor),
            _buildTableHeader('Amount', primaryColor),
          ],
        ),
        
        // Data rows
        ...lines.map((line) => pw.TableRow(
          children: [
            _buildTableCell(_safeString(line['name'], '')),
            _buildTableCell(_safeString(line['quantity'], '0')),
            _buildTableCell('\$${_safeDouble(line['price_unit']).toStringAsFixed(2)}'),
            _buildTableCell('\$${_safeDouble(line['price_subtotal']).toStringAsFixed(2)}'),
          ],
        )).toList(),
      ],
    );
  }

  // Build totals section with company colors
  pw.Widget _buildTotalsSection(double subtotal, double taxAmount, double total, Map<String, dynamic> companyInfo) {
    return pw.Row(
      children: [
        pw.Expanded(child: pw.Container()),
        pw.Container(
          width: 200,
          child: pw.Column(
            children: [
              _buildTotalRow('Subtotal:', '\$${subtotal.toStringAsFixed(2)}'),
              if (taxAmount > 0)
                _buildTotalRow('Tax:', '\$${taxAmount.toStringAsFixed(2)}'),
              pw.Divider(color: PdfColors.grey400),
              _buildTotalRow(
                'Total:', 
                '\$${total.toStringAsFixed(2)}',
                isTotal: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Build footer notes with company colors
  pw.Widget _buildFooterNotes(Map<String, dynamic> invoice, Map<String, dynamic> companyInfo) {
    final primaryColor = _parseColor(companyInfo['email_primary_color'], PdfColors.blue800);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (invoice['narration'] != null && _safeString(invoice['narration'], '').isNotEmpty) ...[
          pw.Text(
            'Notes:',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(_safeString(invoice['narration'], '')),
          ),
          pw.SizedBox(height: 20),
        ],
        
        // Payment terms
        pw.Text(
          'Payment Terms:',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: primaryColor,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text('Payment is due within 30 days of invoice date.'),
        pw.Text('Late payments may incur additional charges.'),
        
        pw.SizedBox(height: 30),
        pw.Center(
          child: pw.Text(
            'Thank you for your business!',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  // Helper methods
  pw.Widget _buildDetailRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(value),
        ],
      ),
    );
  }

  pw.Widget _buildTableHeader(String text, [PdfColor? color]) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: pw.FontWeight.bold,
          color: color ?? PdfColors.blue800,
        ),
      ),
    );
  }

  pw.Widget _buildTableCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text),
    );
  }

  pw.Widget _buildTotalRow(String label, String value, {bool isTotal = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  // String _getDocumentTitle(Map<String, dynamic> invoice) {
  //   final moveType = invoice['move_type']?.toString() ?? 'out_invoice';
  //   switch (moveType) {
  //     case 'out_refund':
  //       return 'CREDIT NOTE';
  //     case 'out_invoice':
  //     default:
  //       return 'INVOICE';
  //   }
  // }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dateString = _safeString(date, '');
      if (dateString.isEmpty) return 'N/A';
      final dateTime = DateTime.parse(dateString);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } catch (e) {
      return _safeString(date, 'N/A');
    }
  }

  String _getStatusText(dynamic state) {
    final stateString = _safeString(state, 'unknown');
    switch (stateString.toLowerCase()) {
      case 'draft':
        return 'Draft';
      case 'posted':
        return 'Posted';
      case 'cancel':
        return 'Cancelled';
      default:
        return stateString.isEmpty ? 'Unknown' : stateString;
    }
  }

  String _getDocumentTitle(Map<String, dynamic> invoice) {
    final moveType = _safeString(invoice['move_type'], 'out_invoice');
    switch (moveType) {
      case 'out_refund':
        return 'CREDIT NOTE';
      case 'out_invoice':
      default:
        return 'INVOICE';
    }
  }

  // Print invoice
  Future<void> printInvoice(Map<String, dynamic> invoice) async {
    try {
      // Force fresh layout fetch for printing
      final currentLayout = await _apiService.getCurrentDocumentLayout();
      print('Print Invoice - Current layout: ${currentLayout?['name']} (ID: ${currentLayout?['id']})');
      
      final pdfData = await generateInvoicePdf(invoice);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfData,
        name: 'Invoice_${_safeString(invoice['name'], 'Unknown')}',
      );
    } catch (e) {
      throw Exception('Failed to print invoice: $e');
    }
  }

  // Share invoice PDF
  Future<void> shareInvoice(Map<String, dynamic> invoice) async {
    try {
      final pdfData = await generateInvoicePdf(invoice);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Invoice_${_safeString(invoice['name'], 'Unknown')}.pdf');
      await file.writeAsBytes(pdfData);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice ${_safeString(invoice['name'], 'Unknown')}',
        subject: 'Invoice ${_safeString(invoice['name'], 'Unknown')}',
      );
    } catch (e) {
      throw Exception('Failed to share invoice: $e');
    }
  }

  // Send invoice by email
  Future<void> sendInvoiceByEmail({
    required Map<String, dynamic> invoice,
    required String recipientEmail,
    required String senderEmail,
    required String senderPassword,
    String? smtpHost,
    int? smtpPort,
    String? customMessage,
  }) async {
    try {
      // Generate PDF
      final pdfData = await generateInvoicePdf(invoice);
      final tempDir = await getTemporaryDirectory();
      final pdfFile = File('${tempDir.path}/Invoice_${_safeString(invoice['name'], 'Unknown')}.pdf');
      await pdfFile.writeAsBytes(pdfData);

      // Configure SMTP
      final smtpServer = SmtpServer(
        smtpHost ?? 'smtp.gmail.com',
        port: smtpPort ?? 587,
        username: senderEmail,
        password: senderPassword,
        allowInsecure: false,
        ssl: false,
        ignoreBadCertificate: false,
      );

      // Create message
      final message = Message()
        ..from = Address(senderEmail)
        ..recipients.add(recipientEmail)
        ..subject = 'Invoice ${_safeString(invoice['name'], 'Unknown')}'
        ..html = _buildEmailTemplate(invoice, customMessage)
        ..attachments = [
          FileAttachment(pdfFile)
            ..location = Location.attachment
            ..cid = 'invoice-pdf'
        ];

      // Send email
      final sendReport = await send(message, smtpServer);
      print('Email sent: ${sendReport.toString()}');

      // Clean up temp file
      await pdfFile.delete();
    } catch (e) {
      throw Exception('Failed to send email: $e');
    }
  }

  // Build email template
  String _buildEmailTemplate(Map<String, dynamic> invoice, String? customMessage) {
    final customerName = _safeString(invoice['partner_id'], 'Valued Customer');
    final invoiceNumber = _safeString(invoice['name'], 'Unknown');
    final total = _safeDouble(invoice['amount_total']);

    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="utf-8">
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
            .header { background-color: #f8f9fa; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
            .invoice-details { background-color: #e3f2fd; padding: 15px; border-radius: 5px; margin: 20px 0; }
            .footer { margin-top: 30px; padding-top: 20px; border-top: 1px solid #ddd; font-size: 12px; color: #666; }
        </style>
    </head>
    <body>
        <div class="header">
            <h2 style="color: #1976d2; margin: 0;">Invoice ${invoiceNumber}</h2>
        </div>
        
        <p>Dear ${customerName},</p>
        
        <p>${customMessage ?? 'Please find attached your invoice for review and payment.'}</p>
        
        <div class="invoice-details">
            <h3 style="margin-top: 0; color: #1976d2;">Invoice Details:</h3>
            <p><strong>Invoice Number:</strong> ${invoiceNumber}</p>
            <p><strong>Invoice Date:</strong> ${_formatDate(invoice['invoice_date'])}</p>
            <p><strong>Due Date:</strong> ${_formatDate(invoice['invoice_date_due'])}</p>
            <p><strong>Total Amount:</strong> \$${total.toStringAsFixed(2)}</p>
        </div>
        
        <p>Please review the attached invoice and process payment by the due date. If you have any questions or concerns, please don't hesitate to contact us.</p>
        
        <p>Thank you for your business!</p>
        
        <div class="footer">
            <p>Best regards,<br>
            Your Company Name<br>
            Phone: (555) 123-4567<br>
            Email: info@company.com</p>
        </div>
    </body>
    </html>
    ''';
  }

  // Preview invoice PDF
  Future<void> previewInvoice(Map<String, dynamic> invoice) async {
    try {
      final pdfData = await generateInvoicePdf(invoice);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfData,
        name: 'Invoice_${_safeString(invoice['name'], 'Unknown')}_Preview',
      );
    } catch (e) {
      throw Exception('Failed to preview invoice: $e');
    }
  }
}
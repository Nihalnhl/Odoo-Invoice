import 'package:flutter/material.dart';
import '../models/invoice_template.dart';

class TemplatePreviewScreen extends StatelessWidget {
  final InvoiceTemplate template;

  const TemplatePreviewScreen({
    Key? key,
    required this.template,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Preview: ${template.name}'),
        backgroundColor: template.config.colorScheme.primaryColorValue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareTemplate(context),
          ),
        ],
      ),
      body: Container(
        color: Colors.grey.shade100,
        child: Center(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: template.config.colorScheme.backgroundColorValue,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: _buildInvoicePreview(),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _useTemplate(context),
        backgroundColor: template.config.colorScheme.primaryColorValue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.check),
        label: const Text('Use Template'),
      ),
    );
  }

  Widget _buildInvoicePreview() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final layout = config.layout;
    final branding = config.companyBranding;

    return Padding(
      padding: layout.margins,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          _buildHeader(),
          SizedBox(height: layout.spacing),

          // Invoice Info Section
          _buildInvoiceInfo(),
          SizedBox(height: layout.spacing),

          // Bill To Section
          _buildBillToSection(),
          SizedBox(height: layout.spacing),

          // Line Items Section
          _buildLineItemsSection(),
          SizedBox(height: layout.spacing),

          // Totals Section
          _buildTotalsSection(),
          SizedBox(height: layout.spacing),

          // Footer Section
          if (config.footer.showFooter) _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final config = template.config;
    final branding = config.companyBranding;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      height: config.layout.headerHeight,
      decoration: BoxDecoration(
        color: config.layout.showBackground 
            ? colorScheme.primaryColorValue.withOpacity(0.1)
            : null,
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo and Company Info
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: branding.logoPosition == LogoPosition.topCenter 
                  ? CrossAxisAlignment.center
                  : branding.logoPosition == LogoPosition.topRight
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
              children: [
                if (branding.showLogo) ...[
                  Container(
                    width: 80,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryColorValue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Center(
                      child: Text(
                        'LOGO',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (branding.showCompanyName) ...[
                  Text(
                    'Your Company Name',
                    style: TextStyle(
                      fontSize: typography.headerSize,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.textColorValue,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                if (branding.showAddress) ...[
                  Text(
                    '123 Business Street\nCity, State 12345',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue.withOpacity(0.8),
                      height: typography.lineHeight,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                if (branding.showContact) ...[
                  Text(
                    'Phone: (555) 123-4567\nEmail: info@company.com',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue.withOpacity(0.8),
                      height: typography.lineHeight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          // Invoice Title
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'INVOICE',
                  style: TextStyle(
                    fontSize: typography.headerSize + 4,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primaryColorValue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceInfo() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      decoration: BoxDecoration(
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Invoice #:', 'INV-2024-001'),
                _buildInfoRow('Date:', '2024-01-15'),
                _buildInfoRow('Due Date:', '2024-02-15'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillToSection() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      decoration: BoxDecoration(
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill To:',
            style: TextStyle(
              fontSize: typography.bodySize + 2,
              fontWeight: FontWeight.bold,
              color: colorScheme.textColorValue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Customer Name\n456 Customer Avenue\nCustomer City, State 67890',
            style: TextStyle(
              fontSize: typography.bodySize,
              color: colorScheme.textColorValue,
              height: typography.lineHeight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineItemsSection() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      decoration: BoxDecoration(
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primaryColorValue.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Description',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.textColorValue,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Qty',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Rate',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Amount',
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
          
          // Sample Items
          ...[
            ['Web Development Services', '1', '\$2,500.00', '\$2,500.00'],
            ['UI/UX Design', '1', '\$1,200.00', '\$1,200.00'],
            ['Project Management', '40', '\$75.00', '\$3,000.00'],
          ].map((item) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colorScheme.borderColorValue.withOpacity(0.3),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    item[0],
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    item[1],
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Text(
                    item[2],
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  child: Text(
                    item[3],
                    style: TextStyle(
                      fontSize: typography.bodySize,
                      color: colorScheme.textColorValue,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildTotalsSection() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      decoration: BoxDecoration(
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                width: 200,
                child: Column(
                  children: [
                    _buildTotalRow('Subtotal:', '\$6,700.00'),
                    _buildTotalRow('Tax (8.5%):', '\$569.50'),
                    Divider(color: colorScheme.borderColorValue),
                    _buildTotalRow(
                      'Total:',
                      '\$7,269.50',
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Container(
      decoration: BoxDecoration(
        color: config.layout.showBackground 
            ? colorScheme.primaryColorValue.withOpacity(0.05)
            : null,
        border: config.layout.showBorders 
            ? Border.all(color: colorScheme.borderColorValue)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (config.footer.footerText.isNotEmpty) ...[
            Text(
              config.footer.footerText,
              style: TextStyle(
                fontSize: typography.bodySize,
                color: colorScheme.textColorValue.withOpacity(0.8),
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (config.footer.showTerms) ...[
            Text(
              'Terms & Conditions:',
              style: TextStyle(
                fontSize: typography.bodySize,
                fontWeight: FontWeight.bold,
                color: colorScheme.textColorValue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Payment is due within 30 days of invoice date. Late payments may incur additional charges.',
              style: TextStyle(
                fontSize: typography.bodySize - 1,
                color: colorScheme.textColorValue.withOpacity(0.7),
                height: typography.lineHeight,
              ),
            ),
          ],
          if (config.footer.showPaymentInfo) ...[
            const SizedBox(height: 8),
            Text(
              'Payment Information:',
              style: TextStyle(
                fontSize: typography.bodySize,
                fontWeight: FontWeight.bold,
                color: colorScheme.textColorValue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bank: Example Bank\nAccount: 1234567890\nRouting: 987654321',
              style: TextStyle(
                fontSize: typography.bodySize - 1,
                color: colorScheme.textColorValue.withOpacity(0.7),
                height: typography.lineHeight,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: typography.bodySize,
                fontWeight: FontWeight.w600,
                color: colorScheme.textColorValue,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: typography.bodySize,
              color: colorScheme.textColorValue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String label, String value, {bool isTotal = false}) {
    final config = template.config;
    final colorScheme = config.colorScheme;
    final typography = config.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: typography.bodySize,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal 
                  ? colorScheme.primaryColorValue
                  : colorScheme.textColorValue,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: typography.bodySize,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal 
                  ? colorScheme.primaryColorValue
                  : colorScheme.textColorValue,
            ),
          ),
        ],
      ),
    );
  }

  void _shareTemplate(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Template'),
        content: const Text('Template sharing functionality would be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _useTemplate(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Use Template'),
        content: Text('Set "${template.name}" as your default invoice template?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Template "${template.name}" set as default'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Set as Default'),
          ),
        ],
      ),
    );
  }
}

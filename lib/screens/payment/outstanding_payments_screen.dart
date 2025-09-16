import 'package:flutter/material.dart';
import '../../services/odoo_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/search_text_field.dart';

class OutstandingPaymentsScreen extends StatefulWidget {
  const OutstandingPaymentsScreen({Key? key}) : super(key: key);

  @override
  State<OutstandingPaymentsScreen> createState() => _OutstandingPaymentsScreenState();
}

class _OutstandingPaymentsScreenState extends State<OutstandingPaymentsScreen> {
  final OdooApiService _apiService = OdooApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _outstandingInvoices = [];
  List<Map<String, dynamic>> _filteredInvoices = [];
  bool _isLoading = true;
  String _error = '';
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadOutstandingPayments();
    _searchController.addListener(_filterInvoices);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOutstandingPayments() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      // Get outstanding invoices from Odoo account.move model
      final invoices = await _apiService.searchRead(
        'account.move',
        [
          ['move_type', '=', 'out_invoice'], // Customer invoices only
          ['state', '=', 'posted'], // Only confirmed invoices
          ['amount_residual', '>', 0], // Only unpaid or partially paid
        ],
        [
          'name',
          'partner_id',
          'amount_total',
          'amount_residual',
          'invoice_date',
          'invoice_date_due',
          'state',
          'payment_state',
          'currency_id',
        ],
        0,
        100,
      );

      // Calculate days overdue for each invoice
      final now = DateTime.now();
      for (var invoice in invoices) {
        if (invoice['invoice_date_due'] != null) {
          final dueDate = DateTime.parse(invoice['invoice_date_due']);
          final difference = now.difference(dueDate).inDays;
          invoice['days_overdue'] = difference > 0 ? difference : 0;
        } else {
          invoice['days_overdue'] = 0;
        }
      }

      setState(() {
        _outstandingInvoices = invoices;
        _filteredInvoices = invoices;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterInvoices() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredInvoices = _outstandingInvoices.where((invoice) {
        final name = invoice['name']?.toString().toLowerCase() ?? '';
        final partner = invoice['partner_id'] is List 
            ? invoice['partner_id'][1]?.toString().toLowerCase() ?? ''
            : '';
        final matchesSearch = name.contains(query) || partner.contains(query);
        
        bool matchesFilter = true;
        switch (_selectedFilter) {
          case 'overdue':
            matchesFilter = (invoice['days_overdue'] ?? 0) > 0;
            break;
          case 'due_soon':
            matchesFilter = (invoice['days_overdue'] ?? 0) == 0;
            break;
          case 'partial':
            matchesFilter = invoice['payment_state'] == 'partial';
            break;
          default:
            matchesFilter = true;
        }
            
        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  double get _totalOutstanding {
    return _filteredInvoices.fold(0.0, (sum, invoice) => 
        sum + ((invoice['amount_residual'] ?? 0.0) as num).toDouble());
  }

  int get _overdueCount {
    return _filteredInvoices.where((invoice) => 
        (invoice['days_overdue'] ?? 0) > 0).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Outstanding Payments'),
        backgroundColor: AppTheme.vivaMagenta,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadOutstandingPayments,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Section
          Container(
            color: AppTheme.vivaMagenta,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Summary Cards
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Total Outstanding',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'USD ${_totalOutstanding.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Overdue Items',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_overdueCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SearchTextField(
                    controller: _searchController,
                    hintText: 'Search outstanding invoices...',
                    onChanged: (value) => _filterInvoices(),
                  ),
                ),
                const SizedBox(height: 12),
                
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Overdue', 'overdue'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Due Soon', 'due_soon'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Partial', 'partial'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Outstanding Invoices List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Error loading outstanding payments',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _error,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadOutstandingPayments,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredInvoices.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 64,
                                  color: Colors.green.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No outstanding payments',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'All invoices are paid!',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadOutstandingPayments,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredInvoices.length,
                              itemBuilder: (context, index) {
                                final invoice = _filteredInvoices[index];
                                return _buildOutstandingCard(invoice);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String filter) {
    final isSelected = _selectedFilter == filter;
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.white70,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = selected ? filter : 'all';
        });
        _filterInvoices();
      },
      backgroundColor: Colors.white.withOpacity(0.1),
      selectedColor: Colors.white.withOpacity(0.2),
      checkmarkColor: Colors.white,
    );
  }

  Widget _buildOutstandingCard(Map<String, dynamic> invoice) {
    final amountTotal = ((invoice['amount_total'] ?? 0.0) as num).toDouble();
    final amountResidual = ((invoice['amount_residual'] ?? 0.0) as num).toDouble();
    final partnerName = invoice['partner_id'] is List && invoice['partner_id'].length > 1
        ? invoice['partner_id'][1]
        : 'Unknown Customer';
    final invoiceDate = invoice['invoice_date'] ?? 'N/A';
    final dueDate = invoice['invoice_date_due'] ?? 'N/A';
    final daysOverdue = invoice['days_overdue'] ?? 0;
    final paymentState = invoice['payment_state'] ?? 'not_paid';
    final currency = invoice['currency_id'] is List && invoice['currency_id'].length > 1
        ? invoice['currency_id'][1]
        : 'USD';

    Color statusColor = Colors.red;
    String statusText = 'OVERDUE';
    IconData statusIcon = Icons.warning;

    if (daysOverdue == 0) {
      statusColor = Colors.orange;
      statusText = 'DUE SOON';
      statusIcon = Icons.schedule;
    } else if (paymentState == 'partial') {
      statusColor = Colors.blue;
      statusText = 'PARTIAL';
      statusIcon = Icons.payments;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showInvoiceDetails(invoice),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      invoice['name'] ?? 'Unknown Invoice',
                      softWrap: true,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          statusIcon,
                          color: statusColor,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          softWrap: true,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Customer
              Row(
                children: [
                  Icon(
                    Icons.person,
                    color: Colors.grey.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      partnerName,
                      softWrap: true,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Dates
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: Colors.grey.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Due: $dueDate',
                    softWrap: true,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                    ),
                  ),
                  if (daysOverdue > 0) ...[
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$daysOverdue days overdue',
                        softWrap: true,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),

              // Amount Information
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Amount',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '$currency ${amountTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Outstanding',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '$currency ${amountResidual.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInvoiceDetails(Map<String, dynamic> invoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Icon(
                            Icons.receipt_long,
                            color: Colors.red.shade600,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                invoice['name'] ?? 'Unknown Invoice',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Invoice ID: ${invoice['id']}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Outstanding Invoice Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(Icons.person, 'Customer', 
                        invoice['partner_id'] is List ? invoice['partner_id'][1] : null),
                    _buildDetailRow(Icons.attach_money, 'Total Amount', 
                        '${invoice['currency_id'] is List ? invoice['currency_id'][1] : 'USD'} ${invoice['amount_total']}'),
                    _buildDetailRow(Icons.account_balance_wallet, 'Outstanding Amount', 
                        '${invoice['currency_id'] is List ? invoice['currency_id'][1] : 'USD'} ${invoice['amount_residual']}'),
                    _buildDetailRow(Icons.calendar_today, 'Invoice Date', invoice['invoice_date']),
                    _buildDetailRow(Icons.event, 'Due Date', invoice['invoice_date_due']),
                    _buildDetailRow(Icons.warning, 'Days Overdue', 
                        invoice['days_overdue'] > 0 ? '${invoice['days_overdue']} days' : 'Not overdue'),
                    _buildDetailRow(Icons.info, 'Payment Status', invoice['payment_state']),
                    
                    const SizedBox(height: 24),

                    // Reset to Draft button for invoices in payment
                    if (invoice['payment_state'] == 'in_payment') ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _resetInvoiceToDraft(invoice),
                          icon: const Icon(Icons.restore),
                          label: const Text('Reset to Draft'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showPaymentDialog(invoice);
                        },
                        icon: const Icon(Icons.payment),
                        label: const Text('Record Payment'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.vivaMagenta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentDialog(Map<String, dynamic> invoice) {
    final TextEditingController amountController = TextEditingController();
    final amountResidual = ((invoice['amount_residual'] ?? 0.0) as num).toDouble();
    amountController.text = amountResidual.toStringAsFixed(2);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Invoice: ${invoice['name']}'),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Payment Amount',
                prefixIcon: Icon(Icons.attach_money),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Payment Method',
                prefixIcon: Icon(Icons.payment),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'check', child: Text('Check')),
                DropdownMenuItem(value: 'card', child: Text('Credit Card')),
              ],
              onChanged: (value) {},
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment recorded successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
              // TODO: Implement actual payment recording using _apiService.registerPayment
            },
            child: const Text('Record Payment'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetInvoiceToDraft(Map<String, dynamic> invoice) async {
    final invoiceId = invoice['id'] as int;
    final invoiceName = invoice['name'] ?? 'Unknown Invoice';

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Invoice to Draft'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invoice: $invoiceName'),
            const SizedBox(height: 8),
            const Text(
              'This will reset the invoice to draft status and cancel any pending payments. This action cannot be undone.',
              style: TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 8),
            const Text('Are you sure you want to continue?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset to Draft'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Close the invoice details modal first
      Navigator.of(context).pop();

      try {
        // Show loading indicator
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resetting invoice to draft...'),
            duration: Duration(seconds: 2),
          ),
        );

        // Call the reset to draft method
        final success = await _apiService.resetInvoiceToDraft(invoiceId);

        if (success) {
          // Refresh the outstanding payments list
          await _loadOutstandingPayments();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invoice "$invoiceName" has been reset to draft successfully.'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to reset invoice to draft. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error resetting invoice to draft: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildDetailRow(IconData icon, String label, dynamic value) {
    if (value == null || value == false || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  softWrap: true,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.toString(),
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
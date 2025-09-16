import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart';
import '../../providers/invoice_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/shimmer_loading.dart';
import '../../widgets/search_text_field.dart';
import 'invoice_detail_screen.dart';
import 'create_invoice_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  final String? initialFilter;

  const InvoiceListScreen({Key? key, this.initialFilter}) : super(key: key);

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _currentFilter;
  final ScrollController _scrollController = ScrollController();
  
  // Advanced filtering
  DateTime? _startDate;
  DateTime? _endDate;
  double? _minAmount;
  double? _maxAmount;
  int? _selectedCustomerId;
  String _selectedCustomerName = '';
  bool _showAdvancedFilters = false;
  // New-style filter state (Flipkart/Odoo-like)
  Set<String> _selectedStatuses = {};
  Set<String> _selectedMoveTypes = {'out_invoice', 'out_refund'}; // Customer invoices, Credit notes
  bool _overdueOnly = false;

  @override
  void initState() {
    super.initState();
    _currentFilter = widget.initialFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InvoiceProvider>(context, listen: false)
          .loadInvoices(filter: _currentFilter);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      appBar: AppBar(
        title: Text(
          _getScreenTitle(),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const CreateInvoiceScreen(),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton( onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const CreateInvoiceScreen(),
          ),
        );
      },child: HugeIcon(
        icon: HugeIcons.strokeRoundedAddInvoice,
        color: Colors.white,
        size: 30.0,
      ),),
      body: Column(
        children: [
          // Modern Search and Filter Section
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar with Modern Design
                Row(
                  children: [
                    Expanded(
                      child: SearchTextField(
                        controller: _searchController,
                        hintText: 'Search invoices...',
                        onChanged: (value) => _performSearch(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.mediumGrey.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.vivaMagenta.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.filter_list,
                          color: AppTheme.vivaMagenta,
                          size: 24,
                        ),
                        onPressed: _openFilterSheet,
                        tooltip: 'Filter invoices',
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Applied Filters Summary (modern chips)
                _buildAppliedFiltersBar(),
              ],
            ),
          ),

          // Divider
          Divider(height: 1, color: Colors.grey.shade200),

          // Invoice List
          Expanded(
            child: Consumer<InvoiceProvider>(
              builder: (context, invoiceProvider, child) {
                if (invoiceProvider.isLoading) {
                  return const InvoiceListShimmerLoading();
                }

                if (invoiceProvider.error != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.error_outline,
                              size: 48,
                              color: Colors.red.shade400,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading invoices',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.red.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            invoiceProvider.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () {
                              invoiceProvider.clearError();
                              invoiceProvider.loadInvoices(filter: _currentFilter);
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.vivaMagenta,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (invoiceProvider.invoices.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No invoices found',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _getEmptyMessage(),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const CreateInvoiceScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Create Invoice'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.vivaMagenta,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => invoiceProvider.loadInvoices(filter: _currentFilter),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: invoiceProvider.invoices.length,
                    itemBuilder: (context, index) {
                      final invoice = invoiceProvider.invoices[index];
                      return _buildInvoiceCard(context, invoice);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildInvoiceCard(BuildContext context, Map<String, dynamic> invoice) {
    final status = invoice['state'] ?? 'draft';
    final paymentState = invoice['payment_state'] ?? 'not_paid';
    final amount = (invoice['amount_total'] ?? 0.0).toDouble();
    final residualAmount = (invoice['amount_residual'] ?? 0.0).toDouble();
    
    // Handle name field safely
    final displayName = invoice['name'] is String && invoice['name'].isNotEmpty
        ? invoice['name']
        : 'Draft Invoice';
    // Handle partner name safely
    final partnerName = invoice['partner_id'] is List && invoice['partner_id'].length > 1
        ? invoice['partner_id'][1]
        : 'Unknown Customer';
    // Handle invoice date safely
    final invoiceDate = invoice['invoice_date'] is String ? invoice['invoice_date'] : 'N/A';
    final dueDateRaw = invoice['invoice_date_due'] is String ? invoice['invoice_date_due'] : 'N/A';

    // Status configuration
    Color statusColor = Colors.grey;
    String statusText = 'Draft';
    
    if (status == 'posted') {
      switch (paymentState) {
        case 'paid':
          statusColor = const Color(0xFF10B981); // Green
          statusText = 'Paid';
          break;
        case 'in_payment':
          statusColor = const Color(0xFF3B82F6); // Blue
          statusText = 'In Payment';
          break;
        case 'partial':
          statusColor = const Color(0xFFF59E0B); // Yellow
          statusText = 'Partial';
          break;
        case 'not_paid':
          statusColor = const Color(0xFFEF4444); // Red
          statusText = 'Not Paid';
          break;
        default:
          statusColor = const Color(0xFFEF4444);
          statusText = 'Posted';
      }
    } else if (status == 'draft') {
      statusColor = const Color(0xFFF59E0B); // Yellow
      statusText = 'Draft';
    } else if (status == 'cancel') {
      statusColor = const Color(0xFF6B7280); // Gray
      statusText = 'Cancelled';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => InvoiceDetailScreen(
                invoiceId: invoice['id'],
                invoice: invoice,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row with Invoice Number and Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      color: Color(0xFFB91C5C), // Pink color like in image
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      statusText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Customer Name
              Text(
                partnerName,
                style: const TextStyle(
                  color: Color(0xFF374151), // Dark gray
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 12),
              
              // Date Row
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: Color(0xFF9CA3AF),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    invoiceDate,
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 20),
                  const Icon(
                    Icons.event_outlined,
                    size: 16,
                    color: Color(0xFF9CA3AF),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    dueDateRaw,
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Total Amount Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Amount',
                    style: TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '\$ ${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getScreenTitle() {
    switch (_currentFilter) {
      case 'draft':
        return 'Draft Invoices';
      case 'posted':
        return 'Pending Invoices';
      case 'paid':
        return 'Paid Invoices';
      case 'cancelled':
        return 'Cancelled Invoices';
      default:
        return 'All Invoices';
    }
  }

  String _getEmptyMessage() {
    switch (_currentFilter) {
      case 'draft':
        return 'No draft invoices found.\nCreate a new invoice to get started.';
      case 'posted':
        return 'No pending invoices found.\nAll invoices are either draft or paid.';
      case 'paid':
        return 'No paid invoices found.\nProcess payments to see them here.';
      case 'cancelled':
        return 'No cancelled invoices found.';
      default:
        return 'No invoices found.\nCreate your first invoice to get started.';
    }
  }

  Widget _buildAdvancedFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Advanced Filters',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          
          // Date Range
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(true),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          _startDate != null 
                            ? 'From: ${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                            : 'Start Date',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(false),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          _endDate != null 
                            ? 'To: ${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                            : 'End Date',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Amount Range
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Min Amount',
                    hintStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.attach_money, color: Colors.white),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _minAmount = double.tryParse(value);
                    _performSearch();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Max Amount',
                    hintStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.attach_money, color: Colors.white),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _maxAmount = double.tryParse(value);
                    _performSearch();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Clear Filters Button
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _clearFilters,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.2),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Clear Filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
      _performSearch();
    }
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _minAmount = null;
      _maxAmount = null;
      _selectedCustomerId = null;
      _selectedCustomerName = '';
      _searchController.clear();
    });
    Provider.of<InvoiceProvider>(context, listen: false)
        .loadInvoices(filter: _currentFilter);
  }

  void _performSearch() {
    final searchQuery = _searchController.text.trim();
    
    // Build advanced search parameters
    final searchParams = <String, dynamic>{
      if (searchQuery.isNotEmpty) 'query': searchQuery,
      if (_startDate != null) 'start_date': _startDate!.toIso8601String().split('T')[0],
      if (_endDate != null) 'end_date': _endDate!.toIso8601String().split('T')[0],
      if (_minAmount != null) 'min_amount': _minAmount,
      if (_maxAmount != null) 'max_amount': _maxAmount,
      if (_selectedCustomerId != null) 'customer_id': _selectedCustomerId,
      if (_selectedStatuses.isNotEmpty) 'statuses': _selectedStatuses.toList(),
      if (_selectedMoveTypes.length < 2) 'move_types': _selectedMoveTypes.toList(),
      if (_overdueOnly) 'overdue': true,
     };
    
    if (searchParams.isEmpty) {
      Provider.of<InvoiceProvider>(context, listen: false)
          .loadInvoices(filter: _currentFilter);
    } else {
      Provider.of<InvoiceProvider>(context, listen: false)
          .searchInvoicesAdvanced(searchParams);
    }
  }

  Widget _buildAppliedFiltersBar() {
    final chips = <Widget>[];

    // Status chips with modern styling
    const statusLabels = {
      'draft': 'Draft',
      'posted': 'Posted',
      'paid': 'Paid',
      'cancel': 'Cancelled',
    };
    for (final s in _selectedStatuses) {
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            statusLabels[s] ?? s,
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _selectedStatuses.remove(s);
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Move type chips (only show when not all selected)
    if (_selectedMoveTypes.length == 1) {
      final label = _selectedMoveTypes.contains('out_refund') ? 'Credit Notes' : 'Invoices';
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            label,
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _selectedMoveTypes = {'out_invoice', 'out_refund'};
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Overdue chip
    if (_overdueOnly) {
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            'Overdue',
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _overdueOnly = false;
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Date range chip
    if (_startDate != null || _endDate != null) {
      final from = _startDate != null
          ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
          : '';
      final to = _endDate != null
          ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
          : '';
      final label = 'Date: ${from.isEmpty ? '...' : from} - ${to.isEmpty ? '...' : to}';
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            label,
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _startDate = null;
              _endDate = null;
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Amount chip
    if (_minAmount != null || _maxAmount != null) {
      final min = _minAmount?.toStringAsFixed(0) ?? '';
      final max = _maxAmount?.toStringAsFixed(0) ?? '';
      final label = 'Amount: ${min.isEmpty ? '0' : min} - ${max.isEmpty ? '∞' : max}';
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            label,
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _minAmount = null;
              _maxAmount = null;
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Customer chip (optional if selected)
    if (_selectedCustomerId != null && _selectedCustomerName.isNotEmpty) {
      chips.add(Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text(
            'Customer: $_selectedCustomerName',
            style: TextStyle(
              color: AppTheme.vivaMagenta,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.vivaMagenta.withOpacity(0.1),
          deleteIconColor: AppTheme.vivaMagenta,
          onDeleted: () {
            setState(() {
              _selectedCustomerId = null;
              _selectedCustomerName = '';
            });
            _applyFilters();
          },
        ),
      ));
    }

    // Clear all button with modern styling
    if (chips.isNotEmpty) {
      chips.add(
        TextButton(
          onPressed: () {
            setState(() {
              _selectedStatuses.clear();
              _selectedMoveTypes = {'out_invoice', 'out_refund'};
              _overdueOnly = false;
              _startDate = null;
              _endDate = null;
              _minAmount = null;
              _maxAmount = null;
              _selectedCustomerId = null;
              _selectedCustomerName = '';
            });
            _applyFilters();
          },
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.vivaMagenta,
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          child: const Text('Clear all'),
        ),
      );
    }

    return chips.isEmpty
        ? const SizedBox.shrink()
        : Container(
            margin: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: chips),
              ),
            ),
          );
  }

  void _applyFilters() {
    final searchQuery = _searchController.text.trim();
    final params = <String, dynamic>{
      if (searchQuery.isNotEmpty) 'query': searchQuery,
      if (_startDate != null) 'start_date': _startDate!.toIso8601String().split('T')[0],
      if (_endDate != null) 'end_date': _endDate!.toIso8601String().split('T')[0],
      if (_minAmount != null) 'min_amount': _minAmount,
      if (_maxAmount != null) 'max_amount': _maxAmount,
      if (_selectedCustomerId != null) 'customer_id': _selectedCustomerId,
      if (_selectedStatuses.isNotEmpty) 'statuses': _selectedStatuses.toList(),
      if (_selectedMoveTypes.length < 2) 'move_types': _selectedMoveTypes.toList(),
      if (_overdueOnly) 'overdue': true,
    };

    if (params.isEmpty) {
      Provider.of<InvoiceProvider>(context, listen: false)
          .loadInvoices(filter: _currentFilter);
    } else {
      Provider.of<InvoiceProvider>(context, listen: false)
          .searchInvoicesAdvanced(params);
    }
  }

  void _openFilterSheet() {
    final tempStatuses = Set<String>.from(_selectedStatuses);
    final tempMoveTypes = Set<String>.from(_selectedMoveTypes);
    bool tempOverdue = _overdueOnly;
    DateTime? tempStart = _startDate;
    DateTime? tempEnd = _endDate;
    double? tempMin = _minAmount;
    double? tempMax = _maxAmount;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                  left: 16,
                  right: 16,
                  top: 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Filters',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                tempStatuses.clear();
                                tempMoveTypes
                                  ..clear()
                                  ..addAll({'out_invoice', 'out_refund'});
                                tempOverdue = false;
                                tempStart = null;
                                tempEnd = null;
                                tempMin = null;
                                tempMax = null;
                              });
                            },
                            child: Text(
                              'Reset',
                              style: TextStyle(
                                color: AppTheme.vivaMagenta,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Statuses section
                      const Text(
                        'Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilterChip(
                            label: const Text(
                              'Draft',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempStatuses.contains('draft'),
                            onSelected: (v) => setModalState(() {
                              v ? tempStatuses.add('draft') : tempStatuses.remove('draft');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                          FilterChip(
                            label: const Text(
                              'Posted',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempStatuses.contains('posted'),
                            onSelected: (v) => setModalState(() {
                              v ? tempStatuses.add('posted') : tempStatuses.remove('posted');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                          FilterChip(
                            label: const Text(
                              'Paid',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempStatuses.contains('paid'),
                            onSelected: (v) => setModalState(() {
                              v ? tempStatuses.add('paid') : tempStatuses.remove('paid');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                          FilterChip(
                            label: const Text(
                              'Cancelled',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempStatuses.contains('cancel'),
                            onSelected: (v) => setModalState(() {
                              v ? tempStatuses.add('cancel') : tempStatuses.remove('cancel');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Move types section
                      const Text(
                        'Type',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilterChip(
                            label: const Text(
                              'Invoices',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempMoveTypes.contains('out_invoice'),
                            onSelected: (v) => setModalState(() {
                              v ? tempMoveTypes.add('out_invoice') : tempMoveTypes.remove('out_invoice');
                              if (tempMoveTypes.isEmpty) tempMoveTypes.add('out_invoice');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                          FilterChip(
                            label: const Text(
                              'Credit Notes',
                              style: TextStyle(color: Colors.black87),
                            ),
                            selected: tempMoveTypes.contains('out_refund'),
                            onSelected: (v) => setModalState(() {
                              v ? tempMoveTypes.add('out_refund') : tempMoveTypes.remove('out_refund');
                              if (tempMoveTypes.isEmpty) tempMoveTypes.add('out_refund');
                            }),
                            backgroundColor: Colors.grey.shade100,
                            selectedColor: AppTheme.vivaMagenta.withOpacity(0.2),
                            checkmarkColor: AppTheme.vivaMagenta,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Overdue
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Overdue only',
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        value: tempOverdue,
                        onChanged: (v) => setModalState(() => tempOverdue = v),
                        activeColor: AppTheme.vivaMagenta,
                      ),
                      const SizedBox(height: 8),

                      // Date range
                      const Text(
                        'Date range',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: tempStart ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
                                );
                                if (picked != null) setModalState(() => tempStart = picked);
                              },
                              icon: const Icon(Icons.calendar_today),
                              label: Text(tempStart == null
                                  ? 'Start date'
                                  : '${tempStart!.day}/${tempStart!.month}/${tempStart!.year}'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: tempEnd ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
                                );
                                if (picked != null) setModalState(() => tempEnd = picked);
                              },
                              icon: const Icon(Icons.calendar_today),
                              label: Text(tempEnd == null
                                  ? 'End date'
                                  : '${tempEnd!.day}/${tempEnd!.month}/${tempEnd!.year}'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Amount range
                      const Text(
                        'Amount range',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: tempMin?.toString() ?? '',
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.black87),
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.attach_money,
                                  color: Colors.grey.shade600,
                                ),
                                hintText: 'Min',
                                hintStyle: TextStyle(color: Colors.grey.shade500),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: AppTheme.vivaMagenta),
                                ),
                              ),
                              onChanged: (v) => setModalState(() => tempMin = double.tryParse(v)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              initialValue: tempMax?.toString() ?? '',
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.black87),
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.attach_money,
                                  color: Colors.grey.shade600,
                                ),
                                hintText: 'Max',
                                hintStyle: TextStyle(color: Colors.grey.shade500),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: AppTheme.vivaMagenta),
                                ),
                              ),
                              onChanged: (v) => setModalState(() => tempMax = double.tryParse(v)),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedStatuses.clear();
                                  _selectedMoveTypes = {'out_invoice', 'out_refund'};
                                  _overdueOnly = false;
                                  _startDate = null;
                                  _endDate = null;
                                  _minAmount = null;
                                  _maxAmount = null;
                                });
                                Navigator.of(ctx).pop();
                                _applyFilters();
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: AppTheme.vivaMagenta),
                                foregroundColor: AppTheme.vivaMagenta,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text(
                                'Clear',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedStatuses = tempStatuses;
                                  _selectedMoveTypes = tempMoveTypes;
                                  _overdueOnly = tempOverdue;
                                  _startDate = tempStart;
                                  _endDate = tempEnd;
                                  _minAmount = tempMin;
                                  _maxAmount = tempMax;
                                });
                                Navigator.of(ctx).pop();
                                _applyFilters();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.vivaMagenta,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text(
                                'Apply',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
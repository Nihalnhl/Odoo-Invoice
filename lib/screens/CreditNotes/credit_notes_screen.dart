import 'package:billingapp/theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../../services/odoo_api_service.dart';
import '../../widgets/shimmer_loading.dart';
import '../../widgets/search_text_field.dart';


class CreditNotesScreen extends StatefulWidget {
  const CreditNotesScreen({Key? key}) : super(key: key);

  @override
  State<CreditNotesScreen> createState() => _CreditNotesScreenState();
}

class _CreditNotesScreenState extends State<CreditNotesScreen> {
  final OdooApiService _apiService = OdooApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _creditNotes = [];
  List<Map<String, dynamic>> _filteredCreditNotes = [];
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadCreditNotes();
    _searchController.addListener(_filterCreditNotes);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCreditNotes() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _error = '';
        });
      }

      final creditNotes = await _apiService.getCreditNotes(limit: 100);
      if (mounted) {
        setState(() {
          _creditNotes = creditNotes;
          _filteredCreditNotes = creditNotes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _filterCreditNotes() {
    final query = _searchController.text.toLowerCase();
    if (mounted) {
      setState(() {
        _filteredCreditNotes = _creditNotes.where((creditNote) {
          final name = creditNote['name']?.toString().toLowerCase() ?? '';
          final partner = creditNote['partner_id'] is List
              ? creditNote['partner_id'][1]?.toString().toLowerCase() ?? ''
              : '';
          return name.contains(query) || partner.contains(query);
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Credit Notes',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        // backgroundColor: Theme.of(context).primaryColor,
        // foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCreditNotes,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            child: SearchTextField(
              controller: _searchController,
              hintText: 'Search credit notes...',
              onChanged: (value) => _filterCreditNotes(),
            ),
          ),
          
          // Content
          Expanded(
            child: _isLoading
                ? const CreditNotesShimmerLoading()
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
                              'Error loading credit notes',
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
                              onPressed: _loadCreditNotes,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredCreditNotes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No credit notes found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadCreditNotes,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _filteredCreditNotes.length,
                              itemBuilder: (context, index) {
                                final creditNote = _filteredCreditNotes[index];
                                return _buildCreditNoteCard(creditNote);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditNoteCard(Map<String, dynamic> creditNote) {
    final customerName = creditNote['partner_id'] is List 
        ? creditNote['partner_id'][1]?.toString() ?? 'Unknown Customer'
        : 'Unknown Customer';
    
    final amount = creditNote['amount_total']?.toString() ?? '0.0';
    final currency = creditNote['currency_id'] is List 
        ? creditNote['currency_id'][1]?.toString() ?? ''
        : '';
    
    final state = creditNote['state']?.toString() ?? 'draft';
    final paymentState = creditNote['payment_state']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(
            Icons.receipt_long,
            color: AppTheme.vivaMagenta,
            size: 24,
          ),
        ),
        title: Text(
          creditNote['name']?.toString() ?? 'Unknown Credit Note',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              customerName,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  creditNote['invoice_date']?.toString() ?? 'No date',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const Spacer(),
                _buildStatusChip(state, paymentState),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              amount,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.red,
              ),
            ),
            if (currency.isNotEmpty)
              Text(
                currency,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        onTap: () {
          _showCreditNoteDetails(creditNote);
        },
      ),
    );
  }

  Widget _buildStatusChip(String state, String paymentState) {
    Color chipColor;
    String displayText;

    switch (state) {
      case 'draft':
        chipColor = Colors.grey;
        displayText = 'Draft';
        break;
      case 'posted':
        chipColor = paymentState == 'paid' ? Colors.green : Colors.orange;
        displayText = paymentState == 'paid' ? 'Paid' : 'Posted';
        break;
      case 'cancel':
        chipColor = Colors.red;
        displayText = 'Cancelled';
        break;
      default:
        chipColor = Colors.grey;
        displayText = state.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chipColor.withOpacity(0.3)),
      ),
      child: Text(
        displayText,
        style: TextStyle(
          color: chipColor,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showCreditNoteDetails(Map<String, dynamic> creditNote) {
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
                                creditNote['name']?.toString() ?? 'Unknown Credit Note',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Credit Note ID: ${creditNote['id']}',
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
                      'Credit Note Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(Icons.person, 'Customer', 
                        creditNote['partner_id'] is List ? creditNote['partner_id'][1] : null),
                    _buildDetailRow(Icons.calendar_today, 'Date', creditNote['invoice_date']),
                    _buildDetailRow(Icons.calendar_month, 'Due Date', creditNote['invoice_date_due']),
                    _buildDetailRow(Icons.attach_money, 'Total Amount', 
                        '${creditNote['amount_total']} ${creditNote['currency_id'] is List ? creditNote['currency_id'][1] : ''}'),
                    _buildDetailRow(Icons.account_balance_wallet, 'Residual Amount', 
                        '${creditNote['amount_residual']} ${creditNote['currency_id'] is List ? creditNote['currency_id'][1] : ''}'),
                    _buildDetailRow(Icons.info, 'State', creditNote['state']),
                    _buildDetailRow(Icons.payment, 'Payment State', creditNote['payment_state']),
                    _buildDetailRow(Icons.description, 'Reference', creditNote['ref']),
                    _buildDetailRow(Icons.link, 'Origin', creditNote['invoice_origin']),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.toString(),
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

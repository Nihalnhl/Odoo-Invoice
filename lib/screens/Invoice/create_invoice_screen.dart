import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import '../../providers/invoice_provider.dart';
import '../../services/odoo_api_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../theme/app_theme.dart';

class CreateInvoiceScreen extends StatefulWidget {
  final int? invoiceId;
  final Map<String, dynamic>? invoice;

  const CreateInvoiceScreen({
    Key? key,
    this.invoiceId,
    this.invoice,
  }) : super(key: key);

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormBuilderState>();
  final OdooApiService _apiService = OdooApiService();
  
  late TabController _tabController;
  
  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _journals = [];
  List<Map<String, dynamic>> _accounts = [];
  // Note: _uoms removed as UoM is not needed for invoice lines
  List<Map<String, dynamic>> _taxes = [];
  List<Map<String, dynamic>> _invoiceLines = [];
  int? _selectedPartnerId;
  String _selectedPartnerName = '';
  int? _selectedJournalId;
  
  bool _isLoading = false;
  bool _isLoadingCustomers = false;
  bool _isLoadingProducts = false;
  bool _isLoadingJournals = false;
  bool _isLoadingAccounts = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadInitialData();
    if (widget.invoice != null) {
      _loadInvoiceData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadCustomers(),
      _loadProducts(),
      _loadJournals(),
      _loadAccounts(),
      // Note: _loadUoms() removed as UoM is not needed for invoice lines
      _loadTaxes(),
    ]);
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _isLoadingCustomers = true;
    });

    try {
      _customers = await _apiService.getAllCustomers(pageSize: 200);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading customers: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    setState(() {
      _isLoadingCustomers = false;
    });
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoadingProducts = true;
    });

    try {
      _products = await _apiService.getProducts();
    } catch (e) {
      _showError('Error loading products: $e');
    }

    setState(() {
      _isLoadingProducts = false;
    });
  }

  Future<void> _loadJournals() async {
    setState(() => _isLoadingJournals = true);
    try {
      _journals = await _apiService.getJournals(journalType: 'sale');
      // Set default journal if available and none selected
      if (_journals.isNotEmpty && _selectedJournalId == null) {
        _selectedJournalId = _journals.first['id'];
      }
    } catch (e) {
      _showError('Error loading journals: $e');
    }
    setState(() => _isLoadingJournals = false);
  }

  Future<void> _loadAccounts() async {
    setState(() => _isLoadingAccounts = true);
    try {
      _accounts = await _apiService.getAccounts();
    } catch (e) {
      _showError('Error loading accounts: $e');
    }
    setState(() => _isLoadingAccounts = false);
  }


  Future<void> _loadTaxes() async {
    try {
      _taxes = await _apiService.getTaxes(taxType: 'sale');
    } catch (e) {
      _showError('Error loading taxes: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _loadInvoiceData() {
    if (widget.invoice != null) {
      final partner = widget.invoice!['partner_id'];
      if (partner is List && partner.isNotEmpty) {
        _selectedPartnerId = partner[0] as int?;
        _selectedPartnerName = (partner.length > 1 ? partner[1] : '')?.toString() ?? '';
      }
      
      final journal = widget.invoice!['journal_id'];
      if (journal is List && journal.isNotEmpty) {
        _selectedJournalId = journal[0] as int?;
      }
      
      _invoiceLines = [];
      _addInvoiceLine();
    } else {
      _addInvoiceLine();
    }
  }

  void _addInvoiceLine() {
    setState(() {
      _invoiceLines.add({
        'product_id': null,
        'name': '',
        'quantity': 1.0,
        'price_unit': 0.0,
        'price_subtotal': 0.0,
        'account_id': null,
        // Note: uom_id removed as it's not needed for account.move.line
        'tax_ids': [],
        'discount': 0.0,
      });
    });
  }

  void _removeInvoiceLine(int index) {
    setState(() {
      _invoiceLines.removeAt(index);
    });
  }

  void _updateLineSubtotal(int index) {
    setState(() {
      final line = _invoiceLines[index];
      final quantity = line['quantity'] ?? 0.0;
      final priceUnit = line['price_unit'] ?? 0.0;
      final discount = line['discount'] ?? 0.0;
      final subtotal = quantity * priceUnit;
      line['price_subtotal'] = subtotal - (subtotal * discount / 100);
    });
  }

  void _onProductSelected(int index, int? productId) {
    if (productId != null) {
      final product = _products.firstWhere((p) => p['id'] == productId, orElse: () => {});
      if (product.isNotEmpty) {
        setState(() {
          final line = _invoiceLines[index];
          line['product_id'] = productId;

          // Safe string conversion for product name
          final descriptionSale = product['description_sale'];
          final productName = product['name'];
          String productDescription = '';

          if (descriptionSale != null && descriptionSale is String && descriptionSale.isNotEmpty) {
            productDescription = descriptionSale;
          } else if (productName != null && productName is String && productName.isNotEmpty) {
            productDescription = productName;
          }

          line['name'] = productDescription;

          // Safe number conversion for price
          final listPrice = product['list_price'];
          line['price_unit'] = (listPrice != null && listPrice is num) ? listPrice.toDouble() : 0.0;

          // Note: uom_id is not stored on invoice line as it's not a valid field
          // The UoM is automatically determined from the product in Odoo

          // Set default account from product if available
          if (product['property_account_income_id'] is List && product['property_account_income_id'].isNotEmpty) {
            line['account_id'] = product['property_account_income_id'][0];
          } else if (line['account_id'] == null && _accounts.isNotEmpty) {
            // Fallback to first available account if no product-specific account
            line['account_id'] = _accounts.first['id'];
          }

          if (product['taxes_id'] is List) {
            line['tax_ids'] = List.from(product['taxes_id']);
          }

          _updateLineSubtotal(index);
        });
      }
    }
  }

  double get _totalAmount {
    return _invoiceLines.fold(0.0, (sum, line) => sum + (line['price_subtotal'] ?? 0.0));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.invoiceId != null;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create Invoice',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        // foregroundColor: AppTheme.vivaMagenta,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.vivaMagenta,
          labelColor: AppTheme.vivaMagenta,
          unselectedLabelColor: AppTheme.vivaMagenta,
          tabs: const [
            Tab(text: 'Invoice Lines', icon: Icon(Icons.list_alt)),
            Tab(text: 'Journal Details', icon: Icon(Icons.account_balance)),
            Tab(text: 'Other Info', icon: Icon(Icons.info_outline)),
          ],
        ),
      ),
      body: FormBuilder(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildInvoiceLinesTab(),
                  _buildJournalDetailsTab(),
                  _buildOtherInfoTab(),
                ],
              ),
            ),
            _buildBottomActionBar(isEditing),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceLinesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer Selection
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Information',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FormBuilderField<int>(
                    name: 'partner_id',
                    validator: FormBuilderValidators.required(),
                    initialValue: _selectedPartnerId,
                    builder: (field) {
                      return InkWell(
                        onTap: _isLoadingCustomers ? null : () => _openCustomerPicker(onSelected: (id, name) {
                              setState(() {
                                _selectedPartnerId = id;
                                _selectedPartnerName = name;
                              });
                              field.didChange(id);
                            }),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.person),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            errorText: field.errorText,
                          ),
                          isEmpty: _selectedPartnerId == null,
                          child: Text(
                            _selectedPartnerId == null
                                ? 'Select a customer'
                                : (_selectedPartnerName.isNotEmpty
                                    ? _selectedPartnerName
                                    : 'Customer #$_selectedPartnerId'),
                            style: TextStyle(
                              color: _selectedPartnerId == null ? Colors.grey : Colors.black,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (_isLoadingCustomers)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),


          // Invoice Lines
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Invoice Lines',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: _addInvoiceLine,
                        icon: const Icon(Icons.add_circle),
                        color: AppTheme.vivaMagenta,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ..._invoiceLines.asMap().entries.map((entry) {
                    final index = entry.key;
                    final line = entry.value;
                    return _buildEnhancedInvoiceLineCard(index, line);
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Total Amount
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Amount',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '\$${_totalAmount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.vivaMagenta,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJournalDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Journal & Accounting Details',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 16),
          
          // Journal Selection
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Journal',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                 SizedBox(
                   width: double.infinity,
                   child: DropdownButtonFormField<int>(
                     value: _selectedJournalId,
                     isExpanded: true,
                     decoration: InputDecoration(
                       labelText: 'Select Journal',
                       prefixIcon: const Icon(Icons.account_balance),
                       border: OutlineInputBorder(
                         borderRadius: BorderRadius.circular(12),
                       ),
                     ),
                     items: _journals.map((journal) {
                       return DropdownMenuItem<int>(
                         value: journal['id'],
                         child: Container(
                           constraints: const BoxConstraints(maxWidth: 200),
                           child: Text(
                             '${(journal['name'] != null && journal['name'] is String) ? journal['name'] : 'Unknown'} (${(journal['code'] != null && journal['code'] is String) ? journal['code'] : 'N/A'})',
                             overflow: TextOverflow.ellipsis,
                             maxLines: 1,
                           ),
                         ),
                       );
                     }).toList(),
                     onChanged: (value) {
                       setState(() {
                         _selectedJournalId = value;
                       });
                     },
                     validator: (value) => value == null ? 'Please select a journal' : null,
                   ),
                 ),
                 if (_selectedJournalId != null)
                   Padding(
                     padding: const EdgeInsets.only(top: 8),
                     child: Text(
                       'Selected: ${_journals.firstWhere((j) => j['id'] == _selectedJournalId, orElse: () => {'name': 'Unknown'})['name'] ?? 'Unknown'}',
                       style: TextStyle(
                         color: AppTheme.textMedium,
                         fontSize: 12,
                       ),
                     ),
                   ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Invoice Dates
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dates',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FormBuilderDateTimePicker(
                          name: 'invoice_date',
                          inputType: InputType.date,
                          decoration: InputDecoration(
                            labelText: 'Invoice Date',
                            prefixIcon: const Icon(Icons.calendar_today),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          initialValue: DateTime.now(),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FormBuilderDateTimePicker(
                          name: 'invoice_date_due',
                          inputType: InputType.date,
                          decoration: InputDecoration(
                            labelText: 'Due Date',
                            prefixIcon: const Icon(Icons.event),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          initialValue: DateTime.now().add(const Duration(days: 30)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Additional Information',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 16),
          
          // Reference and Payment Terms
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reference & Terms',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    name: 'ref',
                    labelText: 'Reference',
                    hintText: 'Enter reference number (optional)',
                    prefixIcon: Icons.tag,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    name: 'payment_reference',
                    labelText: 'Payment Reference',
                    hintText: 'Enter payment reference (optional)',
                    prefixIcon: Icons.payment,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Notes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notes',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    name: 'narration',
                    labelText: 'Internal Notes',
                    hintText: 'Add any internal notes (optional)',
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildBottomActionBar(bool isEditing) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: CustomButton(
              onPressed: () => Navigator.of(context).pop(),
              text: 'Cancel',
              outlined: true,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Consumer<InvoiceProvider>(
              builder: (context, invoiceProvider, child) {
                return CustomButton(
                  onPressed: invoiceProvider.isLoading ? null : _saveInvoice,
                  text: isEditing ? 'Update Invoice' : 'Create Invoice',
                  isLoading: invoiceProvider.isLoading,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedInvoiceLineCard(int index, Map<String, dynamic> line) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Line ${index + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (_invoiceLines.length > 1)
                  IconButton(
                    onPressed: () => _removeInvoiceLine(index),
                    icon: const Icon(Icons.delete),
                    color: Colors.red,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Product Selection
            SizedBox(
              width: double.infinity,
              child: DropdownButtonFormField<int>(
                value: line['product_id'],
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Product/Service',
                  prefixIcon: const Icon(Icons.inventory),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _products.map((product) {
                  return DropdownMenuItem<int>(
                    value: product['id'],
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        (product['name'] != null && product['name'] is String && product['name'].isNotEmpty)
                            ? product['name']
                            : 'Unknown Product',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) => _onProductSelected(index, value),
              ),
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              initialValue: (line['name'] != null && line['name'] is String) ? line['name'] : '',
              decoration: InputDecoration(
                labelText: 'Description',
                prefixIcon: const Icon(Icons.description),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
              onChanged: (value) {
                line['name'] = value ?? '';
              },
            ),
            const SizedBox(height: 16),

            // Account Selection
            SizedBox(
              width: double.infinity,
              child: DropdownButtonFormField<int>(
                value: line['account_id'],
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Account',
                  prefixIcon: const Icon(Icons.account_balance_wallet),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _accounts.map((account) {
                  return DropdownMenuItem<int>(
                    value: account['id'],
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        '${(account['code'] != null && account['code'] is String) ? account['code'] : 'N/A'} - ${(account['name'] != null && account['name'] is String) ? account['name'] : 'Unknown Account'}',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    line['account_id'] = value;
                  });
                },
              ),
            ),
            const SizedBox(height: 16),

            // Quantity and Price Row
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: line['quantity'].toString(),
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      prefixIcon: const Icon(Icons.numbers),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      line['quantity'] = double.tryParse(value) ?? 0.0;
                      _updateLineSubtotal(index);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: line['price_unit'].toString(),
                    decoration: InputDecoration(
                      labelText: 'Unit Price',
                      prefixIcon: const Icon(Icons.attach_money),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      line['price_unit'] = double.tryParse(value) ?? 0.0;
                      _updateLineSubtotal(index);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),


            // Discount and Taxes
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: line['discount'].toString(),
                    decoration: InputDecoration(
                      labelText: 'Discount (%)',
                      prefixIcon: const Icon(Icons.percent),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      line['discount'] = double.tryParse(value) ?? 0.0;
                      _updateLineSubtotal(index);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Taxes: ${(line['tax_ids'] as List).length} selected',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Subtotal
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.vivaMagenta.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Subtotal',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '\$${(line['price_subtotal'] ?? 0.0).toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.vivaMagenta,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCustomerPicker({required void Function(int id, String name) onSelected}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final TextEditingController searchCtrl = TextEditingController();
        List<Map<String, dynamic>> filtered = List.from(_customers);
        void applyFilter(String q) {
          q = q.toLowerCase();
          filtered = _customers.where((c) {
            final dn = (c['display_name'] ?? c['name'] ?? '').toString().toLowerCase();
            final email = (c['email'] ?? '').toString().toLowerCase();
            final phone = (c['phone'] ?? '').toString().toLowerCase();
            return dn.contains(q) || email.contains(q) || phone.contains(q);
          }).toList();
          // ignore: invalid_use_of_protected_member
          (ctx as Element).markNeedsBuild();
        }

        return DraggableScrollableSheet(
          expand: false,
          maxChildSize: 0.9,
          initialChildSize: 0.8,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Search customers...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: applyFilter,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () async {
                          setState(() => _isLoadingCustomers = true);
                          try {
                            final all = await _apiService.getAllCustomers(pageSize: 500);
                            setState(() => _customers = all);
                            applyFilter(searchCtrl.text);
                          } finally {
                            setState(() => _isLoadingCustomers = false);
                          }
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _isLoadingCustomers
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final c = filtered[index];
                              final dn = (c['display_name'] ?? c['name'] ?? 'Unknown').toString();
                              final subtitle = [c['email'], c['phone']]
                                  .where((e) => (e?.toString().isNotEmpty ?? false))
                                  .join(' · ');
                              return ListTile(
                                leading: const CircleAvatar(child: Icon(Icons.person)),
                                title: Text(dn),
                                subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  onSelected(c['id'] as int, dn);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveInvoice() async {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      // Validate customer selection
      if (_selectedPartnerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a customer'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Validate journal selection
      if (_selectedJournalId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a journal'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Validate invoice lines have required fields
      final invalidLines = _invoiceLines.where((line) =>
        line['name']?.isNotEmpty == true &&
        (line['quantity'] ?? 0.0) > 0 &&
        (line['price_unit'] ?? 0.0) > 0 &&
        line['account_id'] == null
      ).toList();

      if (invalidLines.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an account for all invoice lines'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_invoiceLines.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least one invoice line'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final formData = _formKey.currentState!.value;
      final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);

      // Prepare invoice data
      final invoiceData = {
        'move_type': 'out_invoice',
        'partner_id': _selectedPartnerId ?? formData['partner_id'], // Use _selectedPartnerId directly
        'invoice_date': formData['invoice_date']?.toIso8601String().split('T')[0],
        'invoice_date_due': formData['invoice_date_due']?.toIso8601String().split('T')[0],
        'ref': formData['ref'],
        'narration': formData['narration'],
        'journal_id': _selectedJournalId,
        'invoice_line_ids': _invoiceLines.where((line) =>
          line['name']?.isNotEmpty == true &&
          (line['quantity'] ?? 0.0) > 0 &&
          (line['price_unit'] ?? 0.0) > 0 &&
          line['account_id'] != null
        ).map((line) => [0, 0, {
          'product_id': line['product_id'],
          'name': line['name'],
          'quantity': line['quantity'],
          'price_unit': line['price_unit'],
          'account_id': line['account_id'],
          // Note: uom_id is not included as it's not a valid field on account.move.line
          // The UoM is automatically determined from the selected product
          'tax_ids': line['tax_ids'] is List ? [[6, 0, line['tax_ids']]] : [],
          'discount': line['discount'] ?? 0.0,
        }]).toList(),
      };

      bool success;
      if (widget.invoiceId != null) {
        success = await invoiceProvider.updateInvoice(widget.invoiceId!, invoiceData);
      } else {
        success = await invoiceProvider.createInvoice(invoiceData);
      }

      if (success) {
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.invoiceId != null 
                ? 'Invoice updated successfully' 
                : 'Invoice created successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(invoiceProvider.error ?? 'Failed to save invoice'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}

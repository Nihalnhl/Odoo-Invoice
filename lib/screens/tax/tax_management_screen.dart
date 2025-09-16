import 'package:flutter/material.dart';
import '../../services/odoo_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/search_text_field.dart';

class TaxManagementScreen extends StatefulWidget {
  const TaxManagementScreen({Key? key}) : super(key: key);

  @override
  State<TaxManagementScreen> createState() => _TaxManagementScreenState();
}

class _TaxManagementScreenState extends State<TaxManagementScreen> {
  final OdooApiService _apiService = OdooApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _taxes = [];
  List<Map<String, dynamic>> _filteredTaxes = [];
  bool _isLoading = true;
  String _error = '';
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadTaxes();
    _searchController.addListener(_filterTaxes);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTaxes() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      // Get taxes from Odoo account.tax model
      final taxes = await _apiService.searchRead(
        'account.tax',
        [], // No domain filter - get all taxes
        [
          'name',
          'amount',
          'amount_type',
          'type_tax_use',
          'active',
          'description',
          'tax_group_id',
          'price_include',
          'include_base_amount',
        ],
        0,
        200,
      );

      setState(() {
        _taxes = taxes;
        _filteredTaxes = taxes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterTaxes() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredTaxes = _taxes.where((tax) {
        final name = tax['name']?.toString().toLowerCase() ?? '';
        final description = (tax['description'] != null && tax['description'] != false)
            ? tax['description'].toString().toLowerCase()
            : '';
        final matchesSearch = name.contains(query) || description.contains(query);
        
        bool matchesFilter = true;
        switch (_selectedFilter) {
          case 'sale':
            matchesFilter = tax['type_tax_use'] == 'sale';
            break;
          case 'purchase':
            matchesFilter = tax['type_tax_use'] == 'purchase';
            break;
          case 'active':
            matchesFilter = tax['active'] == true;
            break;
          case 'inactive':
            matchesFilter = tax['active'] == false;
            break;
          default:
            matchesFilter = true;
        }
            
        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tax Management'),
        backgroundColor: AppTheme.vivaMagenta,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showTaxDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTaxes,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            color: AppTheme.vivaMagenta,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SearchTextField(
                    controller: _searchController,
                    hintText: 'Search taxes...',
                    onChanged: (value) => _filterTaxes(),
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
                      _buildFilterChip('Sales', 'sale'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Purchase', 'purchase'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Active', 'active'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Inactive', 'inactive'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tax List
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
                              'Error loading taxes',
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
                              onPressed: _loadTaxes,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredTaxes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.calculate_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No taxes found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _showTaxDialog(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Tax'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadTaxes,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredTaxes.length,
                              itemBuilder: (context, index) {
                                final tax = _filteredTaxes[index];
                                return _buildTaxCard(tax);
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
        _filterTaxes();
      },
      backgroundColor: Colors.white.withOpacity(0.1),
      selectedColor: Colors.white.withOpacity(0.2),
      checkmarkColor: Colors.white,
    );
  }

  Widget _buildTaxCard(Map<String, dynamic> tax) {
    final amount = ((tax['amount'] ?? 0.0) as num).toDouble();
    final amountType = tax['amount_type'] ?? 'percent';
    final taxUse = tax['type_tax_use'] ?? 'sale';
    final isActive = tax['active'] ?? true;
    final description = (tax['description'] != null && tax['description'] != false)
        ? tax['description'].toString()
        : '';
    final taxGroup = tax['tax_group_id'] is List && tax['tax_group_id'].length > 1
        ? tax['tax_group_id'][1]
        : 'No Group';

    String displayAmount = amountType == 'percent' 
        ? '${amount.toStringAsFixed(1)}%'
        : '\$${amount.toStringAsFixed(2)}';

    Color statusColor = isActive ? Colors.green : Colors.grey;
    Color typeColor = taxUse == 'sale' ? Colors.blue : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showTaxDialog(tax: tax),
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
                      tax['name'] ?? 'Unknown Tax',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          taxUse.toUpperCase(),
                          style: TextStyle(
                            color: typeColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isActive ? 'ACTIVE' : 'INACTIVE',
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Tax Rate
              Row(
                children: [
                  Icon(
                    Icons.calculate,
                    color: Colors.grey.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Rate: $displayAmount',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Tax Group
              Row(
                children: [
                  Icon(
                    Icons.category,
                    color: Colors.grey.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Group: $taxGroup',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.description,
                      color: Colors.grey.shade600,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        description,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showTaxDialog({Map<String, dynamic>? tax}) {
    final isEditing = tax != null;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Tax Details' : 'Create New Tax'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isEditing) ...[
                _buildInfoRow('Name', tax['name']),
                _buildInfoRow('Amount', '${tax['amount']} ${tax['amount_type'] == 'percent' ? '%' : 'Fixed'}'),
                _buildInfoRow('Type', tax['type_tax_use']),
                _buildInfoRow('Status', tax['active'] ? 'Active' : 'Inactive'),
                _buildInfoRow('Group', tax['tax_group_id'] is List ? tax['tax_group_id'][1] : 'No Group'),
                if (tax['description'] != null && tax['description'] != false && tax['description'].toString().isNotEmpty)
                  _buildInfoRow('Description', tax['description']),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tax configuration is managed in Odoo. Use the web interface to modify tax settings.',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tax creation should be done through the Odoo web interface to ensure proper configuration and compliance.',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (isEditing)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please use Odoo web interface to edit taxes'),
                    backgroundColor: Colors.blue,
                  ),
                );
              },
              child: const Text('Edit in Odoo'),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, dynamic value) {
    if (value == null || value == false || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
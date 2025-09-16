import 'package:flutter/foundation.dart';
import 'odoo_api_service.dart';

class ReportingService {
  static final ReportingService _instance = ReportingService._internal();
  factory ReportingService() => _instance;
  ReportingService._internal();

  final OdooApiService _odooApi = OdooApiService();

  // Profit & Loss Statement Data
  Future<Map<String, dynamic>> getProfitLossData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime(DateTime.now().year, 1, 1);
      final end = endDate ?? DateTime.now();
      
      // Get revenue data (sales invoices)
      final revenueInvoices = await _odooApi.searchRead(
        'account.move',
        [
          ['move_type', '=', 'out_invoice'],
          ['state', '=', 'posted'],
          ['invoice_date', '>=', _formatDate(start)],
          ['invoice_date', '<=', _formatDate(end)],
        ],
        ['amount_total_signed', 'invoice_date', 'partner_id', 'invoice_line_ids'],
        0,
        1000,
      );

      // Get expense data (vendor bills)
      final expenseInvoices = await _odooApi.searchRead(
        'account.move',
        [
          ['move_type', '=', 'in_invoice'],
          ['state', '=', 'posted'],
          ['invoice_date', '>=', _formatDate(start)],
          ['invoice_date', '<=', _formatDate(end)],
        ],
        ['amount_total_signed', 'invoice_date', 'partner_id'],
        0,
        1000,
      );

      // Calculate totals
      double totalRevenue = 0;
      double totalExpenses = 0;
      
      for (var invoice in revenueInvoices) {
        totalRevenue += (invoice['amount_total_signed'] ?? 0).toDouble();
      }
      
      for (var expense in expenseInvoices) {
        totalExpenses += (expense['amount_total_signed'] ?? 0).toDouble().abs();
      }

      // Get detailed revenue breakdown by product categories
      final revenueByCategory = await _getRevenueByCategory(revenueInvoices);
      
      // Get expense breakdown by categories
      final expensesByCategory = await _getExpensesByCategory(expenseInvoices);

      return {
        'total_revenue': totalRevenue,
        'total_expenses': totalExpenses,
        'gross_profit': totalRevenue - totalExpenses,
        'profit_margin': totalRevenue > 0 ? ((totalRevenue - totalExpenses) / totalRevenue * 100) : 0,
        'revenue_by_category': revenueByCategory,
        'expenses_by_category': expensesByCategory,
        'revenue_invoices': revenueInvoices,
        'expense_invoices': expenseInvoices,
        'period_start': start.toIso8601String(),
        'period_end': end.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting P&L data: $e');
      return {
        'total_revenue': 0.0,
        'total_expenses': 0.0,
        'gross_profit': 0.0,
        'profit_margin': 0.0,
        'revenue_by_category': <String, double>{},
        'expenses_by_category': <String, double>{},
        'revenue_invoices': <Map<String, dynamic>>[],
        'expense_invoices': <Map<String, dynamic>>[],
        'error': e.toString(),
      };
    }
  }

  // Balance Sheet Data
  Future<Map<String, dynamic>> getBalanceSheetData({DateTime? asOfDate}) async {
    try {
      final date = asOfDate ?? DateTime.now();
      
      // Get account balances
      final accounts = await _odooApi.searchRead(
        'account.account',
        [['active', '=', true]],
        ['name', 'code', 'user_type_id', 'current_balance'],
        0,
        1000,
      );

      // Get account types for classification
      final accountTypes = await _odooApi.searchRead(
        'account.account.type',
        [],
        ['name', 'type', 'include_initial_balance'],
        0,
        100,
      );

      // Classify accounts
      double totalAssets = 0;
      double totalLiabilities = 0;
      double totalEquity = 0;
      
      Map<String, List<Map<String, dynamic>>> assetAccounts = {};
      Map<String, List<Map<String, dynamic>>> liabilityAccounts = {};
      Map<String, List<Map<String, dynamic>>> equityAccounts = {};

      for (var account in accounts) {
        final balance = (account['current_balance'] ?? 0).toDouble();
        final accountType = account['user_type_id'];
        
        if (accountType != null && accountType is List && accountType.isNotEmpty) {
          final typeId = accountType[0];
          final type = accountTypes.firstWhere(
            (t) => t['id'] == typeId,
            orElse: () => {'type': 'other', 'name': 'Other'},
          );
          
          final typeCategory = type['type'] ?? 'other';
          
          if (typeCategory.contains('asset') || typeCategory.contains('receivable')) {
            totalAssets += balance;
            assetAccounts.putIfAbsent(type['name'] ?? 'Assets', () => []).add({
              ...account,
              'balance': balance,
            });
          } else if (typeCategory.contains('liability') || typeCategory.contains('payable')) {
            totalLiabilities += balance.abs();
            liabilityAccounts.putIfAbsent(type['name'] ?? 'Liabilities', () => []).add({
              ...account,
              'balance': balance.abs(),
            });
          } else if (typeCategory.contains('equity')) {
            totalEquity += balance.abs();
            equityAccounts.putIfAbsent(type['name'] ?? 'Equity', () => []).add({
              ...account,
              'balance': balance.abs(),
            });
          }
        }
      }

      return {
        'total_assets': totalAssets,
        'total_liabilities': totalLiabilities,
        'total_equity': totalEquity,
        'asset_accounts': assetAccounts,
        'liability_accounts': liabilityAccounts,
        'equity_accounts': equityAccounts,
        'as_of_date': date.toIso8601String(),
        'balance_check': (totalAssets - (totalLiabilities + totalEquity)).abs() < 0.01,
      };
    } catch (e) {
      debugPrint('Error getting balance sheet data: $e');
      return {
        'total_assets': 0.0,
        'total_liabilities': 0.0,
        'total_equity': 0.0,
        'asset_accounts': <String, List<Map<String, dynamic>>>{},
        'liability_accounts': <String, List<Map<String, dynamic>>>{},
        'equity_accounts': <String, List<Map<String, dynamic>>>{},
        'error': e.toString(),
      };
    }
  }

  // Cash Flow Analysis
  Future<Map<String, dynamic>> getCashFlowData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime(DateTime.now().year, 1, 1);
      final end = endDate ?? DateTime.now();

      // Get payment data
      final payments = await _odooApi.searchRead(
        'account.payment',
        [
          ['date', '>=', _formatDate(start)],
          ['date', '<=', _formatDate(end)],
          ['state', '=', 'posted'],
        ],
        ['date', 'amount', 'payment_type', 'partner_id', 'communication'],
        0,
        1000,
      );

      // Get bank statement lines for cash movements
      final bankLines = await _odooApi.searchRead(
        'account.bank.statement.line',
        [
          ['date', '>=', _formatDate(start)],
          ['date', '<=', _formatDate(end)],
        ],
        ['date', 'amount', 'payment_ref', 'partner_id'],
        0,
        1000,
      );

      double cashInflows = 0;
      double cashOutflows = 0;
      List<Map<String, dynamic>> inflows = [];
      List<Map<String, dynamic>> outflows = [];

      // Process payments
      for (var payment in payments) {
        final amount = (payment['amount'] ?? 0).toDouble();
        final paymentType = payment['payment_type'];
        
        if (paymentType == 'inbound') {
          cashInflows += amount;
          inflows.add(payment);
        } else if (paymentType == 'outbound') {
          cashOutflows += amount;
          outflows.add(payment);
        }
      }

      // Process bank statement lines
      for (var line in bankLines) {
        final amount = (line['amount'] ?? 0).toDouble();
        if (amount > 0) {
          cashInflows += amount;
          inflows.add({...line, 'payment_type': 'inbound'});
        } else {
          cashOutflows += amount.abs();
          outflows.add({...line, 'payment_type': 'outbound'});
        }
      }

      // Calculate monthly breakdown
      final monthlyBreakdown = _calculateMonthlyCashFlow(payments, bankLines);

      return {
        'total_inflows': cashInflows,
        'total_outflows': cashOutflows,
        'net_cash_flow': cashInflows - cashOutflows,
        'inflow_transactions': inflows,
        'outflow_transactions': outflows,
        'monthly_breakdown': monthlyBreakdown,
        'period_start': start.toIso8601String(),
        'period_end': end.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting cash flow data: $e');
      return {
        'total_inflows': 0.0,
        'total_outflows': 0.0,
        'net_cash_flow': 0.0,
        'inflow_transactions': <Map<String, dynamic>>[],
        'outflow_transactions': <Map<String, dynamic>>[],
        'monthly_breakdown': <String, Map<String, double>>{},
        'error': e.toString(),
      };
    }
  }

  // Customer Profitability Analysis
  Future<Map<String, dynamic>> getCustomerProfitabilityData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime(DateTime.now().year, 1, 1);
      final end = endDate ?? DateTime.now();

      // Get customer invoices
      final invoices = await _odooApi.searchRead(
        'account.move',
        [
          ['move_type', '=', 'out_invoice'],
          ['state', '=', 'posted'],
          ['invoice_date', '>=', _formatDate(start)],
          ['invoice_date', '<=', _formatDate(end)],
        ],
        ['partner_id', 'amount_total_signed', 'invoice_date', 'invoice_line_ids'],
        0,
        1000,
      );

      // Group by customer
      Map<String, Map<String, dynamic>> customerData = {};
      
      for (var invoice in invoices) {
        final partnerId = invoice['partner_id'];
        if (partnerId != null && partnerId is List && partnerId.isNotEmpty) {
          final customerKey = partnerId[1]; // Customer name
          final amount = (invoice['amount_total_signed'] ?? 0).toDouble();
          
          if (!customerData.containsKey(customerKey)) {
            customerData[customerKey] = {
              'customer_name': customerKey,
              'total_revenue': 0.0,
              'invoice_count': 0,
              'average_invoice_value': 0.0,
              'invoices': <Map<String, dynamic>>[],
            };
          }
          
          customerData[customerKey]!['total_revenue'] = 
              (customerData[customerKey]!['total_revenue'] as double) + amount;
          customerData[customerKey]!['invoice_count'] = 
              (customerData[customerKey]!['invoice_count'] as int) + 1;
          (customerData[customerKey]!['invoices'] as List).add(invoice);
        }
      }

      // Calculate averages and sort by profitability
      final customerList = customerData.values.map((customer) {
        final totalRevenue = customer['total_revenue'] as double;
        final invoiceCount = customer['invoice_count'] as int;
        customer['average_invoice_value'] = invoiceCount > 0 ? totalRevenue / invoiceCount : 0;
        return customer;
      }).toList();

      customerList.sort((a, b) => 
          (b['total_revenue'] as double).compareTo(a['total_revenue'] as double));

      return {
        'customer_profitability': customerList,
        'total_customers': customerList.length,
        'top_customer': customerList.isNotEmpty ? customerList.first : null,
        'total_revenue_all_customers': customerList.fold<double>(
          0, (sum, customer) => sum + (customer['total_revenue'] as double)),
        'period_start': start.toIso8601String(),
        'period_end': end.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting customer profitability data: $e');
      return {
        'customer_profitability': <Map<String, dynamic>>[],
        'total_customers': 0,
        'top_customer': null,
        'total_revenue_all_customers': 0.0,
        'error': e.toString(),
      };
    }
  }

  // Product Performance Reports
  Future<Map<String, dynamic>> getProductPerformanceData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime(DateTime.now().year, 1, 1);
      final end = endDate ?? DateTime.now();

      // Get invoice lines for product analysis
      final invoiceLines = await _odooApi.searchRead(
        'account.move.line',
        [
          ['move_id.move_type', '=', 'out_invoice'],
          ['move_id.state', '=', 'posted'],
          ['move_id.invoice_date', '>=', _formatDate(start)],
          ['move_id.invoice_date', '<=', _formatDate(end)],
          ['product_id', '!=', false],
        ],
        ['product_id', 'quantity', 'price_subtotal', 'move_id'],
        0,
        1000,
      );

      // Group by product
      Map<String, Map<String, dynamic>> productData = {};
      
      for (var line in invoiceLines) {
        final productId = line['product_id'];
        if (productId != null && productId is List && productId.isNotEmpty) {
          final productKey = productId[1]; // Product name
          final quantity = (line['quantity'] ?? 0).toDouble();
          final revenue = (line['price_subtotal'] ?? 0).toDouble();
          
          if (!productData.containsKey(productKey)) {
            productData[productKey] = {
              'product_name': productKey,
              'total_quantity_sold': 0.0,
              'total_revenue': 0.0,
              'average_price': 0.0,
              'sales_count': 0,
            };
          }
          
          productData[productKey]!['total_quantity_sold'] = 
              (productData[productKey]!['total_quantity_sold'] as double) + quantity;
          productData[productKey]!['total_revenue'] = 
              (productData[productKey]!['total_revenue'] as double) + revenue;
          productData[productKey]!['sales_count'] = 
              (productData[productKey]!['sales_count'] as int) + 1;
        }
      }

      // Calculate averages and sort by performance
      final productList = productData.values.map((product) {
        final totalRevenue = product['total_revenue'] as double;
        final totalQuantity = product['total_quantity_sold'] as double;
        product['average_price'] = totalQuantity > 0 ? totalRevenue / totalQuantity : 0;
        return product;
      }).toList();

      productList.sort((a, b) => 
          (b['total_revenue'] as double).compareTo(a['total_revenue'] as double));

      return {
        'product_performance': productList,
        'total_products_sold': productList.length,
        'top_product': productList.isNotEmpty ? productList.first : null,
        'total_revenue_all_products': productList.fold<double>(
          0, (sum, product) => sum + (product['total_revenue'] as double)),
        'total_quantity_all_products': productList.fold<double>(
          0, (sum, product) => sum + (product['total_quantity_sold'] as double)),
        'period_start': start.toIso8601String(),
        'period_end': end.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting product performance data: $e');
      return {
        'product_performance': <Map<String, dynamic>>[],
        'total_products_sold': 0,
        'top_product': null,
        'total_revenue_all_products': 0.0,
        'total_quantity_all_products': 0.0,
        'error': e.toString(),
      };
    }
  }

  // Tax Reports and Summaries
  Future<Map<String, dynamic>> getTaxReportData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime(DateTime.now().year, 1, 1);
      final end = endDate ?? DateTime.now();

      // Get tax lines from invoices
      final taxLines = await _odooApi.searchRead(
        'account.move.line',
        [
          ['move_id.move_type', 'in', ['out_invoice', 'in_invoice']],
          ['move_id.state', '=', 'posted'],
          ['move_id.invoice_date', '>=', _formatDate(start)],
          ['move_id.invoice_date', '<=', _formatDate(end)],
          ['tax_line_id', '!=', false],
        ],
        ['tax_line_id', 'balance', 'move_id', 'partner_id'],
        0,
        1000,
      );

      // Get tax information
      final taxes = await _odooApi.searchRead(
        'account.tax',
        [],
        ['name', 'amount', 'type_tax_use'],
        0,
        100,
      );

      // Group tax data
      Map<String, Map<String, dynamic>> taxData = {};
      double totalTaxCollected = 0;
      double totalTaxPaid = 0;

      for (var line in taxLines) {
        final taxId = line['tax_line_id'];
        final balance = (line['balance'] ?? 0).toDouble();
        
        if (taxId != null && taxId is List && taxId.isNotEmpty) {
          final taxKey = taxId[1]; // Tax name
          final tax = taxes.firstWhere(
            (t) => t['id'] == taxId[0],
            orElse: () => {'type_tax_use': 'sale', 'amount': 0},
          );
          
          if (!taxData.containsKey(taxKey)) {
            taxData[taxKey] = {
              'tax_name': taxKey,
              'tax_rate': tax['amount'] ?? 0,
              'tax_type': tax['type_tax_use'] ?? 'sale',
              'total_amount': 0.0,
              'transaction_count': 0,
            };
          }
          
          taxData[taxKey]!['total_amount'] = 
              (taxData[taxKey]!['total_amount'] as double) + balance.abs();
          taxData[taxKey]!['transaction_count'] = 
              (taxData[taxKey]!['transaction_count'] as int) + 1;

          if (tax['type_tax_use'] == 'sale') {
            totalTaxCollected += balance.abs();
          } else {
            totalTaxPaid += balance.abs();
          }
        }
      }

      final taxList = taxData.values.toList();
      taxList.sort((a, b) => 
          (b['total_amount'] as double).compareTo(a['total_amount'] as double));

      return {
        'tax_summary': taxList,
        'total_tax_collected': totalTaxCollected,
        'total_tax_paid': totalTaxPaid,
        'net_tax_liability': totalTaxCollected - totalTaxPaid,
        'period_start': start.toIso8601String(),
        'period_end': end.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting tax report data: $e');
      return {
        'tax_summary': <Map<String, dynamic>>[],
        'total_tax_collected': 0.0,
        'total_tax_paid': 0.0,
        'net_tax_liability': 0.0,
        'error': e.toString(),
      };
    }
  }

  // Helper methods
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<Map<String, double>> _getRevenueByCategory(List<Map<String, dynamic>> invoices) async {
    Map<String, double> categoryRevenue = {};
    
    for (var invoice in invoices) {
      final lineIds = invoice['invoice_line_ids'];
      if (lineIds != null && lineIds is List && lineIds.isNotEmpty) {
        try {
          final lines = await _odooApi.read(
            'account.move.line',
            List<int>.from(lineIds),
            ['product_id', 'price_subtotal'],
          );
          
          for (var line in lines) {
            final productId = line['product_id'];
            final amount = (line['price_subtotal'] ?? 0).toDouble();
            
            if (productId != null && productId is List && productId.isNotEmpty) {
              try {
                final product = await _odooApi.read(
                  'product.product',
                  [productId[0]],
                  ['categ_id'],
                );
                
                if (product.isNotEmpty) {
                  final categoryId = product.first['categ_id'];
                  final categoryName = categoryId != null && categoryId is List && categoryId.isNotEmpty
                      ? categoryId[1]
                      : 'Uncategorized';
                  
                  categoryRevenue[categoryName] = (categoryRevenue[categoryName] ?? 0) + amount;
                }
              } catch (e) {
                categoryRevenue['Uncategorized'] = (categoryRevenue['Uncategorized'] ?? 0) + amount;
              }
            } else {
              categoryRevenue['Services'] = (categoryRevenue['Services'] ?? 0) + amount;
            }
          }
        } catch (e) {
          debugPrint('Error processing invoice lines: $e');
        }
      }
    }
    
    return categoryRevenue;
  }

  Future<Map<String, double>> _getExpensesByCategory(List<Map<String, dynamic>> expenses) async {
    Map<String, double> categoryExpenses = {};
    
    for (var expense in expenses) {
      final amount = (expense['amount_total_signed'] ?? 0).toDouble().abs();
      final partnerId = expense['partner_id'];
      
      if (partnerId != null && partnerId is List && partnerId.isNotEmpty) {
        final vendorName = partnerId[1];
        categoryExpenses[vendorName] = (categoryExpenses[vendorName] ?? 0) + amount;
      } else {
        categoryExpenses['Other Expenses'] = (categoryExpenses['Other Expenses'] ?? 0) + amount;
      }
    }
    
    return categoryExpenses;
  }

  Map<String, Map<String, double>> _calculateMonthlyCashFlow(
    List<Map<String, dynamic>> payments,
    List<Map<String, dynamic>> bankLines,
  ) {
    Map<String, Map<String, double>> monthlyData = {};
    
    // Process payments
    for (var payment in payments) {
      final date = DateTime.tryParse(payment['date'] ?? '');
      if (date != null) {
        final monthKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
        final amount = (payment['amount'] ?? 0).toDouble();
        final paymentType = payment['payment_type'];
        
        monthlyData.putIfAbsent(monthKey, () => {'inflows': 0.0, 'outflows': 0.0});
        
        if (paymentType == 'inbound') {
          monthlyData[monthKey]!['inflows'] = 
              (monthlyData[monthKey]!['inflows'] ?? 0) + amount;
        } else if (paymentType == 'outbound') {
          monthlyData[monthKey]!['outflows'] = 
              (monthlyData[monthKey]!['outflows'] ?? 0) + amount;
        }
      }
    }
    
    // Process bank lines
    for (var line in bankLines) {
      final date = DateTime.tryParse(line['date'] ?? '');
      if (date != null) {
        final monthKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
        final amount = (line['amount'] ?? 0).toDouble();
        
        monthlyData.putIfAbsent(monthKey, () => {'inflows': 0.0, 'outflows': 0.0});
        
        if (amount > 0) {
          monthlyData[monthKey]!['inflows'] = 
              (monthlyData[monthKey]!['inflows'] ?? 0) + amount;
        } else {
          monthlyData[monthKey]!['outflows'] = 
              (monthlyData[monthKey]!['outflows'] ?? 0) + amount.abs();
        }
      }
    }
    
    return monthlyData;
  }
}

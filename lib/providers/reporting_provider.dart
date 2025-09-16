import 'package:flutter/foundation.dart';
import '../services/reporting_service.dart';

class ReportingProvider extends ChangeNotifier {
  final ReportingService _reportingService = ReportingService();

  bool _isLoading = false;
  String? _error;

  // Profit & Loss data
  Map<String, dynamic>? _profitLossData;
  
  // Balance Sheet data
  Map<String, dynamic>? _balanceSheetData;
  
  // Cash Flow data
  Map<String, dynamic>? _cashFlowData;
  
  // Customer Profitability data
  Map<String, dynamic>? _customerProfitabilityData;
  
  // Product Performance data
  Map<String, dynamic>? _productPerformanceData;
  
  // Tax Report data
  Map<String, dynamic>? _taxReportData;

  // Date range for reports
  DateTime _startDate = DateTime(DateTime.now().year, 1, 1);
  DateTime _endDate = DateTime.now();

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get profitLossData => _profitLossData;
  Map<String, dynamic>? get balanceSheetData => _balanceSheetData;
  Map<String, dynamic>? get cashFlowData => _cashFlowData;
  Map<String, dynamic>? get customerProfitabilityData => _customerProfitabilityData;
  Map<String, dynamic>? get productPerformanceData => _productPerformanceData;
  Map<String, dynamic>? get taxReportData => _taxReportData;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;

  // Set date range
  void setDateRange(DateTime start, DateTime end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  // Load Profit & Loss data
  Future<void> loadProfitLossData() async {
    _setLoading(true);
    try {
      _profitLossData = await _reportingService.getProfitLossData(
        startDate: _startDate,
        endDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load P&L data: ${e.toString()}';
      _profitLossData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load Balance Sheet data
  Future<void> loadBalanceSheetData() async {
    _setLoading(true);
    try {
      _balanceSheetData = await _reportingService.getBalanceSheetData(
        asOfDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load Balance Sheet data: ${e.toString()}';
      _balanceSheetData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load Cash Flow data
  Future<void> loadCashFlowData() async {
    _setLoading(true);
    try {
      _cashFlowData = await _reportingService.getCashFlowData(
        startDate: _startDate,
        endDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load Cash Flow data: ${e.toString()}';
      _cashFlowData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load Customer Profitability data
  Future<void> loadCustomerProfitabilityData() async {
    _setLoading(true);
    try {
      _customerProfitabilityData = await _reportingService.getCustomerProfitabilityData(
        startDate: _startDate,
        endDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load Customer Profitability data: ${e.toString()}';
      _customerProfitabilityData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load Product Performance data
  Future<void> loadProductPerformanceData() async {
    _setLoading(true);
    try {
      _productPerformanceData = await _reportingService.getProductPerformanceData(
        startDate: _startDate,
        endDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load Product Performance data: ${e.toString()}';
      _productPerformanceData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load Tax Report data
  Future<void> loadTaxReportData() async {
    _setLoading(true);
    try {
      _taxReportData = await _reportingService.getTaxReportData(
        startDate: _startDate,
        endDate: _endDate,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed to load Tax Report data: ${e.toString()}';
      _taxReportData = null;
    } finally {
      _setLoading(false);
    }
  }

  // Load all reports data
  Future<void> loadAllReportsData() async {
    _setLoading(true);
    try {
      await Future.wait([
        loadProfitLossData(),
        loadBalanceSheetData(),
        loadCashFlowData(),
        loadCustomerProfitabilityData(),
        loadProductPerformanceData(),
        loadTaxReportData(),
      ]);
    } catch (e) {
      _error = 'Failed to load reports data: ${e.toString()}';
    } finally {
      _setLoading(false);
    }
  }

  // Refresh all data
  Future<void> refreshAllData() async {
    await loadAllReportsData();
  }

  // Clear all data
  void clearAllData() {
    _profitLossData = null;
    _balanceSheetData = null;
    _cashFlowData = null;
    _customerProfitabilityData = null;
    _productPerformanceData = null;
    _taxReportData = null;
    _error = null;
    notifyListeners();
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Get formatted currency
  String formatCurrency(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }

  // Get formatted percentage
  String formatPercentage(double percentage) {
    return '${percentage.toStringAsFixed(1)}%';
  }

  // Get formatted date
  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Get date range string
  String get dateRangeString {
    return '${formatDate(_startDate)} - ${formatDate(_endDate)}';
  }

  // Quick access methods for dashboard
  double get totalRevenue {
    return _profitLossData?['total_revenue']?.toDouble() ?? 0.0;
  }

  double get totalExpenses {
    return _profitLossData?['total_expenses']?.toDouble() ?? 0.0;
  }

  double get grossProfit {
    return _profitLossData?['gross_profit']?.toDouble() ?? 0.0;
  }

  double get profitMargin {
    return _profitLossData?['profit_margin']?.toDouble() ?? 0.0;
  }

  double get totalAssets {
    return _balanceSheetData?['total_assets']?.toDouble() ?? 0.0;
  }

  double get totalLiabilities {
    return _balanceSheetData?['total_liabilities']?.toDouble() ?? 0.0;
  }

  double get netCashFlow {
    return _cashFlowData?['net_cash_flow']?.toDouble() ?? 0.0;
  }

  int get totalCustomers {
    return _customerProfitabilityData?['total_customers']?.toInt() ?? 0;
  }

  Map<String, dynamic>? get topCustomer {
    return _customerProfitabilityData?['top_customer'];
  }

  Map<String, dynamic>? get topProduct {
    return _productPerformanceData?['top_product'];
  }

  double get totalTaxLiability {
    return _taxReportData?['net_tax_liability']?.toDouble() ?? 0.0;
  }

  // Check if data is available
  bool get hasProfitLossData => _profitLossData != null;
  bool get hasBalanceSheetData => _balanceSheetData != null;
  bool get hasCashFlowData => _cashFlowData != null;
  bool get hasCustomerData => _customerProfitabilityData != null;
  bool get hasProductData => _productPerformanceData != null;
  bool get hasTaxData => _taxReportData != null;

  // Get summary stats for dashboard
  Map<String, dynamic> get summaryStats {
    return {
      'total_revenue': totalRevenue,
      'total_expenses': totalExpenses,
      'gross_profit': grossProfit,
      'profit_margin': profitMargin,
      'total_assets': totalAssets,
      'net_cash_flow': netCashFlow,
      'total_customers': totalCustomers,
      'top_customer_name': topCustomer?['customer_name'] ?? 'N/A',
      'top_product_name': topProduct?['product_name'] ?? 'N/A',
      'tax_liability': totalTaxLiability,
    };
  }
}

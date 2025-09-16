import 'package:flutter/foundation.dart';
import '../services/odoo_api_service.dart';

class InvoiceProvider with ChangeNotifier {
  final OdooApiService _apiService = OdooApiService();
  
  List<Map<String, dynamic>> _invoices = [];
  List<Map<String, dynamic>> _recentInvoices = [];
  bool _isLoading = false;
  String? _error;
  
  // Dashboard statistics
  int _totalInvoices = 0;
  int _draftInvoices = 0;
  int _pendingPaymentInvoices = 0;
  int _paidInvoices = 0;
  int _overdueInvoices = 0;
  int _totalCustomers = 0;
  double _totalRevenue = 0.0;
  double _pendingRevenue = 0.0;
  double _overdueAmount = 0.0;

  // Getters
  List<Map<String, dynamic>> get invoices => _invoices;
  List<Map<String, dynamic>> get recentInvoices => _recentInvoices;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  int get totalInvoices => _totalInvoices;
  int get draftInvoices => _draftInvoices;
  int get pendingPaymentInvoices => _pendingPaymentInvoices;
  int get paidInvoices => _paidInvoices;
  int get overdueInvoices => _overdueInvoices;
  int get totalCustomers => _totalCustomers;
  double get totalRevenue => _totalRevenue;
  double get pendingRevenue => _pendingRevenue;
  double get overdueAmount => _overdueAmount;

  // Load dashboard data
  Future<void> loadDashboardData() async {
    _setLoading(true);
    _setError(null);

    try {
      // Load recent invoices
      _recentInvoices = await _apiService.getInvoices(limit: 5);
      
      // Calculate statistics
      await _calculateStatistics();
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      print('Dashboard load error: $e');
      _setError('Failed to load dashboard data. Please check your connection and permissions.');
      _recentInvoices = [];
      _totalInvoices = 0;
      _draftInvoices = 0;
      _pendingPaymentInvoices = 0;
      _paidInvoices = 0;
      _overdueInvoices = 0;
      _totalCustomers = 0;
      _totalRevenue = 0.0;
      _pendingRevenue = 0.0;
      _overdueAmount = 0.0;
      _setLoading(false);
    }
  }

  // Load invoices with optional filter
  Future<void> loadInvoices({String? filter, int offset = 0, int limit = 20}) async {
    _setLoading(true);
    _setError(null);

    try {
      List domain = [['move_type', 'in', ['out_invoice', 'out_refund']]];
      
      if (filter != null) {
        switch (filter) {
          case 'draft':
            // Draft invoices: state = 'draft'
            domain.add(['state', '=', 'draft']);
            break;
          case 'posted':
            // Posted but not paid: state = 'posted' AND payment_state != 'paid'
            domain.add(['state', '=', 'posted']);
            domain.add(['payment_state', 'in', ['not_paid', 'in_payment', 'partial']]);
            break;
          case 'paid':
            // Fully paid invoices: state = 'posted' AND payment_state = 'paid'
            domain.add(['state', '=', 'posted']);
            domain.add(['payment_state', '=', 'paid']);
            break;
          case 'cancelled':
            // Cancelled invoices: state = 'cancel'
            domain.add(['state', '=', 'cancel']);
            break;
          case 'all':
            // All invoices - no additional filter needed
            break;
        }
      }

      _invoices = await _apiService.getInvoices(
        domain: domain,
        offset: offset,
        limit: limit,
      );
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // Search invoices
  // Future<void> searchInvoices(String query) async {
  //   _setLoading(true);
  //   _setError(null);
  //
  //   try {
  //     final domain = [
  //       '|',
  //       ['name', 'ilike', query],
  //       ['partner_id', 'ilike', query],
  //     ];
  //
  //     _invoices = await _apiService.getInvoices(domain: domain);
  //     _setLoading(false);
  //     notifyListeners();
  //   } catch (e) {
  //     _setError(e.toString());
  //     _setLoading(false);
  //   }
  // }

  // Advanced search with multiple filters
  Future<void> searchInvoicesAdvanced(Map<String, dynamic> searchParams) async {
    _setLoading(true);
    _setError(null);

    try {
      final domain = <dynamic>[];
      // Always filter by selected move types if provided; default to out_invoice+out_refund
      final moveTypes = (searchParams['move_types'] as List?)?.cast<String>() ?? ['out_invoice', 'out_refund'];
      domain.add(['move_type', 'in', moveTypes]);
      
      // Text search
      if (searchParams['query'] != null && searchParams['query'].toString().isNotEmpty) {
        final query = searchParams['query'].toString();
        domain.addAll([
          '|',
          ['name', 'ilike', query],
          ['partner_id', 'ilike', query],
        ]);
      }
      
      // Date range
      if (searchParams['start_date'] != null) {
        domain.add(['invoice_date', '>=', searchParams['start_date']]);
      }
      if (searchParams['end_date'] != null) {
        domain.add(['invoice_date', '<=', searchParams['end_date']]);
      }
      
      // Amount range
      if (searchParams['min_amount'] != null) {
        domain.add(['amount_total', '>=', searchParams['min_amount']]);
      }
      if (searchParams['max_amount'] != null) {
        domain.add(['amount_total', '<=', searchParams['max_amount']]);
      }
      
      // Customer filter
      if (searchParams['customer_id'] != null) {
        domain.add(['partner_id', '=', searchParams['customer_id']]);
      }
      
      // Status filter (single from top chips)
      if (searchParams['status'] != null) {
        switch (searchParams['status']) {
          case 'draft':
            domain.add(['state', '=', 'draft']);
            break;
          case 'posted':
            domain.add(['state', '=', 'posted']);
            break;
          case 'paid':
            domain.addAll([
              ['state', '=', 'posted'],
              ['payment_state', '=', 'paid'],
            ]);
            break;
          case 'cancel':
            domain.add(['state', '=', 'cancel']);
            break;
        }
      }

      // Multiple statuses (from bottom sheet) - Simplified and reliable approach
      if (searchParams['statuses'] is List && (searchParams['statuses'] as List).isNotEmpty) {
        final statuses = (searchParams['statuses'] as List).cast<String>();
        print('🔍 Multiple Status Debug - Selected statuses: $statuses');
        final statusConditions = <dynamic>[];

        // Create complete condition sets for each status
        for (final status in statuses) {
          switch (status) {
            case 'draft':
              // Draft invoices: state = 'draft'
              statusConditions.add([['state', '=', 'draft']]);
              break;
            case 'posted':
              // Posted invoices: state = 'posted' (any payment state)
              statusConditions.add([['state', '=', 'posted']]);
              break;
            case 'paid':
              // Paid invoices: posted AND fully paid
              statusConditions.add([
                ['&'],
                ['state', '=', 'posted'],
                ['payment_state', '=', 'paid']
              ]);
              break;
            case 'cancel':
              // Cancelled invoices: state = 'cancel'
              statusConditions.add([['state', '=', 'cancel']]);
              break;
          }
        }

        // Combine all status conditions with OR
        if (statusConditions.length == 1) {
          // Single status - add the condition directly
          domain.addAll(statusConditions[0]);
          print('🔍 Multiple Status Debug - Single condition: ${statusConditions[0]}');
        } else if (statusConditions.length == 2) {
          // Two statuses - combine with OR
          final combined = ['|', ...statusConditions[0], ...statusConditions[1]];
          domain.add(combined);
          print('🔍 Multiple Status Debug - Two conditions combined: $combined');
        } else {
          // Multiple statuses - build OR chain
          final orChain = <dynamic>['|'];
          for (final condition in statusConditions) {
            orChain.addAll(condition);
          }
          domain.add(orChain);
          print('🔍 Multiple Status Debug - Multiple conditions OR chain: $orChain');
        }
      }

      // Overdue
      if (searchParams['overdue'] == true) {
        final today = DateTime.now().toIso8601String().split('T')[0];
        domain.addAll([
          ['state', '=', 'posted'],
          ['payment_state', '!=', 'paid'],
          ['invoice_date_due', '<', today],
        ]);
      }
      
      // Debug logging for domain construction
      print('🔍 Filter Debug - Domain: $domain');
      print('🔍 Filter Debug - Statuses: ${searchParams['statuses']}');

      // No extra conjunction insertion; domain already built with clauses

      _invoices = await _apiService.getInvoices(domain: domain.isNotEmpty ? domain : null);
      print('🔍 Filter Debug - Results count: ${_invoices.length}');
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // Get invoice details
  Future<Map<String, dynamic>?> getInvoiceDetails(int invoiceId) async {
    try {
      return await _apiService.getInvoiceDetails(invoiceId);
    } catch (e) {
      _setError(e.toString());
      return null;
    }
  }

  // Create new invoice
  Future<bool> createInvoice(Map<String, dynamic> invoiceData) async {
    _setLoading(true);
    _setError(null);

    try {
      final invoiceId = await _apiService.createInvoice(invoiceData);
      
      // Refresh invoices list
      await loadInvoices();
      await loadDashboardData();
      
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Update invoice
  Future<bool> updateInvoice(int invoiceId, Map<String, dynamic> invoiceData) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _apiService.updateInvoice(invoiceId, invoiceData);
      
      if (success) {
        // Refresh invoices list
        await loadInvoices();
        await loadDashboardData();
      }
      
      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Confirm invoice
  Future<bool> confirmInvoice(int invoiceId) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _apiService.confirmInvoice(invoiceId);
      
      if (success) {
        // Refresh invoices list
        await loadInvoices();
        await loadDashboardData();
      }
      
      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Register payment
  Future<bool> registerPayment(
    int invoiceId, 
    double amount, 
    dynamic paymentMethod, {
    String? paymentReference,
    DateTime? paymentDate,
    String? notes,
    int? journalId,
    int? paymentMethodLineId,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _apiService.registerPayment(
        invoiceId, 
        amount, 
        paymentMethod,
        paymentReference: paymentReference,
        paymentDate: paymentDate,
        notes: notes,
        journalId: journalId,
        paymentMethodLineId: paymentMethodLineId,
      );
      
      if (success) {
        // Refresh invoices list
        await loadInvoices();
        await loadDashboardData();
      }
      
      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Calculate dashboard statistics
  Future<void> _calculateStatistics() async {
    try {
      // Get all invoices for statistics
      final allInvoices = await _apiService.getInvoices(limit: 1000);

      _totalInvoices = allInvoices.length;
      _draftInvoices = allInvoices.where((inv) => inv['state'] == 'draft').length;
      _paidInvoices = allInvoices.where((inv) =>
        inv['state'] == 'posted' && inv['payment_state'] == 'paid'
      ).length;
      _pendingPaymentInvoices = allInvoices.where((inv) =>
        inv['state'] == 'posted' && inv['payment_state'] != 'paid'
      ).length;

      // Calculate overdue invoices
      final today = DateTime.now();
      _overdueInvoices = allInvoices.where((inv) {
        if (inv['state'] != 'posted' || inv['payment_state'] == 'paid') return false;
        final dueDateStr = inv['invoice_date_due'];
        if (dueDateStr == null) return false;
        try {
          final dueDate = DateTime.parse(dueDateStr);
          return dueDate.isBefore(today);
        } catch (e) {
          return false;
        }
      }).length;

      // Calculate financial statistics
      _totalRevenue = allInvoices
          .where((inv) => inv['state'] == 'posted')
          .fold(0.0, (sum, inv) => sum + (inv['amount_total'] ?? 0.0));

      _pendingRevenue = allInvoices
          .where((inv) => inv['state'] == 'posted' && inv['payment_state'] != 'paid')
          .fold(0.0, (sum, inv) => sum + (inv['amount_residual'] ?? 0.0));

      _overdueAmount = allInvoices.where((inv) {
        if (inv['state'] != 'posted' || inv['payment_state'] == 'paid') return false;
        final dueDateStr = inv['invoice_date_due'];
        if (dueDateStr == null) return false;
        try {
          final dueDate = DateTime.parse(dueDateStr);
          return dueDate.isBefore(today);
        } catch (e) {
          return false;
        }
      }).fold(0.0, (sum, inv) => sum + (inv['amount_residual'] ?? 0.0));

      // Get customer count
      try {
        final customers = await _apiService.getCustomers(limit: 1000);
        _totalCustomers = customers.length;
      } catch (e) {
        print('Error fetching customer count: $e');
        _totalCustomers = 0;
      }

    } catch (e) {
      print('Error calculating statistics: $e');
    }
  }

  // Search invoices
  Future<void> searchInvoices(String query) async {
    if (query.isEmpty) {
      await loadInvoices();
      return;
    }

    _setLoading(true);
    _setError(null);

    try {
      List domain = [
        ['move_type', 'in', ['out_invoice', 'out_refund']],
        '|',
        ['name', 'ilike', query],
        ['partner_id', 'ilike', query],
      ];

      _invoices = await _apiService.searchRead(
        'account.move',
        domain,
        [
          'name',
          'partner_id',
          'invoice_date',
          'invoice_date_due',
          'amount_total',
          'amount_residual',
          'state',
          'payment_state',
          'move_type',
          'currency_id',
        ],
      );
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Cancel invoice
  Future<bool> cancelInvoice(int invoiceId) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _apiService.cancelInvoice(invoiceId);
      
      if (success) {
        // Refresh invoices list
        await loadInvoices();
        await loadDashboardData();
      }
      
      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Reset invoice to draft
  Future<bool> resetToDraft(int invoiceId) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _apiService.resetInvoiceToDraft(invoiceId);
      
      if (success) {
        // Refresh invoices list
        await loadInvoices();
        await loadDashboardData();
      }
      
      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Fetch payment journals (bank/cash)
  Future<List<Map<String, dynamic>>> getPaymentJournals() async {
    try {
      return await _apiService.getPaymentJournals();
    } catch (e) {
      _setError(e.toString());
      return [];
    }
  }

  // Fetch inbound payment method lines for a journal
  Future<List<Map<String, dynamic>>> getPaymentMethodLines(int journalId) async {
    try {
      return await _apiService.getPaymentMethodLines(journalId);
    } catch (e) {
      _setError(e.toString());
      return [];
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

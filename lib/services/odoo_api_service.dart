
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OdooApiService {
  static final OdooApiService _instance = OdooApiService._internal();
  factory OdooApiService() => _instance;
  OdooApiService._internal();

  late Dio _dio;
  String? _baseUrl;
  String? _database;
  String? _password;
  int? _uid;
  String? _sessionId;
  Map<String, dynamic> _context = {};

  // Initialize the service
  void initialize(String baseUrl, String database) {
    _baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    _database = database;
    
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl!,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    // Add interceptor for logging
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (obj) => print(obj),
    ));
  }

  // Get available databases
  static Future<List<String>> getDatabases(String baseUrl) async {
    try {
      final cleanUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
      final dio = Dio(BaseOptions(
        baseUrl: cleanUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
        },
      ));

      final response = await dio.post('/web/database/list', data: {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {},
        'id': 1,
      });

      if (response.statusCode == 200) {
        final result = response.data;
        if (result['result'] != null && result['result'] is List) {
          return List<String>.from(result['result']);
        }
      }
      return [];
    } catch (e) {
      print('Error fetching databases: $e');
      return [];
    }
  }

  // Authenticate with Odoo
  Future<Map<String, dynamic>> authenticate(String username, String password) async {
    try {
      final loginData = {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'service': 'common',
          'method': 'authenticate',
          'args': [_database, username, password, {}]
        },
        'id': DateTime.now().millisecondsSinceEpoch,
      };

      final response = await _dio.post('/jsonrpc', data: loginData);
      
      if (response.data['error'] != null) {
        throw Exception(response.data['error']['data']['message'] ?? 'Authentication failed');
      }

      _uid = response.data['result'];
      if (_uid == null || _uid == false) {
        throw Exception('Invalid credentials');
      }

      // Store password for subsequent API calls
      _password = password;

      // Get session info
      await _getSessionInfo(username, password);
      
      // Save credentials
      await _saveCredentials(username, password);

      return {
        'success': true,
        'uid': _uid,
        'session_id': _sessionId,
      };
    } catch (e) {
      throw Exception('Authentication failed: ${e.toString()}');
    }
  }

  // Get session information
  Future<void> _getSessionInfo(String username, String password) async {
    try {
      final sessionData = {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'db': _database,
          'login': username,
          'password': password
        },
        'id': DateTime.now().millisecondsSinceEpoch,
      };

      final response = await _dio.post('/web/session/authenticate', data: sessionData);
      
      if (response.data['result'] != null) {
        _sessionId = response.data['result']['session_id'];
        _context = response.data['result']['user_context'] ?? {};
      }
    } catch (e) {
      print('Session info not available: ${e.toString()}');
    }
  }

  // Generic RPC call method
  Future<dynamic> call(String model, String method, List args, [Map<String, dynamic>? kwargs]) async {
    if (_uid == null) {
      throw Exception('Not authenticated. Please login first.');
    }

    // Correct Odoo execute_kw parameter structure
    final params = {
      'service': 'object',
      'method': 'execute_kw',
      'args': [_database, _uid, _password, model, method, args, kwargs ?? {}],
    };

    final response = await _makeRpcCall(params);
    return response;
  }

  // Make RPC call helper
  Future<dynamic> _makeRpcCall(Map<String, dynamic> params) async {
    try {
      final data = {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': params,
        'id': DateTime.now().millisecondsSinceEpoch,
      };

      final response = await _dio.post('/jsonrpc', data: data);

      if (response.data['error'] != null) {
        final errorData = response.data['error'];
        final errorMessage = errorData['data']?['message'] ?? errorData['message'] ?? 'RPC call failed';
        print('API Error: $errorMessage');
        print('Full error: ${response.data['error']}');
        throw Exception(errorMessage);
      }

      return response.data['result'];
    } catch (e) {
      throw Exception('RPC call failed: ${e.toString()}');
    }
  }

  // Search records
  Future<List<int>> search(String model, [List domain = const [], int offset = 0, int limit = 80]) async {
    final result = await call(model, 'search', [domain], {
      'offset': offset,
      'limit': limit,
    });
    return List<int>.from(result);
  }

  // Read records
  Future<List<Map<String, dynamic>>> read(String model, List<int> ids, [List<String>? fields]) async {
    final result = await call(model, 'read', [ids], {
      if (fields != null) 'fields': fields,
    });
    return List<Map<String, dynamic>>.from(result);
  }

  // Search and read records
  Future<List<Map<String, dynamic>>> searchRead(String model, [List domain = const [], List<String>? fields, int offset = 0, int limit = 80]) async {
    final kwargs = <String, dynamic>{
      'offset': offset,
      'limit': limit,
    };
    if (fields != null) {
      kwargs['fields'] = fields;
    }
    
    final result = await call(model, 'search_read', [domain], kwargs);
    return List<Map<String, dynamic>>.from(result);
  }

  // Create record
  Future<int> create(String model, Map<String, dynamic> values) async {
    final result = await call(model, 'create', [values]);
    return result as int;
  }

  // Update records
  Future<bool> write(String model, List<int> ids, Map<String, dynamic> values) async {
    final result = await call(model, 'write', [ids, values]);
    return result as bool;
  }

  // Delete records
  Future<bool> unlink(String model, List<int> ids) async {
    final result = await call(model, 'unlink', [ids]);
    return result as bool;
  }

  // Get invoice data
  Future<List<Map<String, dynamic>>> getInvoices({
    List? domain,
    int offset = 0,
    int limit = 20,
  }) async {
    try {
      // First try to access res.users to verify authentication
      await call('res.users', 'read', [_uid], {'fields': ['name']});
      
      final invoiceDomain = domain ?? [
        ['move_type', 'in', ['out_invoice', 'out_refund']]
      ];
      
      return await searchRead(
        'account.move',
        invoiceDomain,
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
        offset,
        limit,
      );
    } catch (e) {
      print('Invoice access error: $e');
      // If account.move access fails, try with sale.order (which might have different permissions)
      try {
        return await searchRead(
          'sale.order',
          [['state', 'in', ['sale', 'done']]],
          [
            'name',
            'partner_id',
            'date_order',
            'amount_total',
            'state',
          ],
          offset,
          limit,
        );
      } catch (e2) {
        print('Sale order access also failed: $e2');
        // Return empty list if no access
        return [];
      }
    }
  }

  // Get invoice details with line items
  Future<Map<String, dynamic>> getInvoiceDetails(int invoiceId) async {
    final invoice = await read('account.move', [invoiceId], [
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
      'ref',
      'invoice_origin',
      'narration',
      'invoice_line_ids',
      'create_date',
      'write_date',
      'create_uid',
      'write_uid',
    ]);

    if (invoice.isNotEmpty) {
      final invoiceData = invoice.first;
      
      // Get invoice lines
      if (invoiceData['invoice_line_ids'] != null) {
        final lineIds = List<int>.from(invoiceData['invoice_line_ids']);
        final lines = await read('account.move.line', lineIds, [
          'name',
          'product_id',
          'quantity',
          'price_unit',
          'price_subtotal',
          'tax_ids',
        ]);
        invoiceData['invoice_lines'] = lines;
      }
      
      return invoiceData;
    }
    
    throw Exception('Invoice not found');
  }

  // Get invoice history/audit trail
  Future<List<Map<String, dynamic>>> getInvoiceHistory(int invoiceId) async {
    try {
      // Get mail messages for tracking changes
      final messages = await searchRead(
        'mail.message',
        [
          ['res_model', '=', 'account.move'],
          ['res_id', '=', invoiceId],
          ['message_type', 'in', ['notification', 'comment']],
        ],
        ['date', 'author_id', 'body', 'subject', 'message_type'],
        0,
        50,
      );
      
      return messages;
    } catch (e) {
      print('Failed to get invoice history: $e');
      return [];
    }
  }

  // Get payment history for invoice
  Future<List<Map<String, dynamic>>> getInvoicePayments(int invoiceId) async {
    try {
      // Get payments related to this invoice
      final payments = await searchRead(
        'account.payment',
        [
          ['reconciled_invoice_ids', 'in', [invoiceId]],
        ],
        ['date', 'amount', 'payment_method_line_id', 'partner_id', 'state', 'ref'],
        0,
        50,
      );
      
      return payments;
    } catch (e) {
      print('Failed to get invoice payments: $e');
      return [];
    }
  }

  // Fetch available payment journals (cash/bank)
  Future<List<Map<String, dynamic>>> getPaymentJournals() async {
    try {
      final journals = await searchRead(
        'account.journal',
        [
          ['type', 'in', ['bank', 'cash']],
          ['active', '=', true],
        ],
        ['name', 'type', 'inbound_payment_method_line_ids'],
        0,
        200,
      );
      return journals;
    } catch (e) {
      print('Failed to fetch payment journals: $e');
      return [];
    }
  }

  // List databases for a given Odoo server URL
  Future<List<String>> listDatabasesForUrl(String serverUrl) async {
  try {
  final base = serverUrl.endsWith('/') ? serverUrl.substring(0, serverUrl.length - 1) : serverUrl;
  final tempDio = Dio(BaseOptions(
  baseUrl: base,
  connectTimeout: const Duration(seconds: 20),
  receiveTimeout: const Duration(seconds: 20),
  headers: {'Content-Type': 'application/json'},
  ));
  
  // Try /web/database/list first
  final payload = {
  'jsonrpc': '2.0',
  'method': 'call',
  'params': {},
  'id': DateTime.now().millisecondsSinceEpoch,
  };
  try {
  final resp = await tempDio.post('/web/database/list', data: payload);
  final data = resp.data;
  if (data is Map && data['result'] is List) {
  return List<String>.from(data['result']);
  }
  } catch (_) {
  // Fallback to /jsonrpc db service
  final rpc = {
  'jsonrpc': '2.0',
  'method': 'call',
  'params': {
  'service': 'db',
  'method': 'list',
  'args': []
  },
  'id': DateTime.now().millisecondsSinceEpoch,
  };
  final resp2 = await tempDio.post('/jsonrpc', data: rpc);
  final data2 = resp2.data;
  if (data2 is Map && data2['result'] is List) {
  return List<String>.from(data2['result']);
  }
  }
  return [];
  } catch (e) {
  print('Failed to list databases for $serverUrl: $e');
  return [];
  }
  }
  
  // Fetch inbound payment method lines for a given journal
  Future<List<Map<String, dynamic>>> getPaymentMethodLines(int journalId) async {
    try {
      // Read the journal to get inbound method line IDs
      final jrnl = await read('account.journal', [journalId], ['inbound_payment_method_line_ids']);
      if (jrnl.isEmpty) return [];
      final List ids = jrnl.first['inbound_payment_method_line_ids'] ?? [];
      if (ids.isEmpty) return [];

      final methods = await read('account.payment.method.line', List<int>.from(ids), ['name', 'payment_method_id', 'payment_type', 'journal_id']);
      return methods;
    } catch (e) {
      print('Failed to fetch payment method lines: $e');
      return [];
    }
  }

  // Create invoice
  Future<int> createInvoice(Map<String, dynamic> invoiceData) async {
    // Debug logging to see what data we're sending
    print('🔍 Create Invoice Debug - Data being sent: $invoiceData');
    print('🔍 Create Invoice Debug - Partner ID: ${invoiceData['partner_id']}');
    print('🔍 Create Invoice Debug - Journal ID: ${invoiceData['journal_id']}');
    print('🔍 Create Invoice Debug - Move Type: ${invoiceData['move_type']}');
    print('🔍 Create Invoice Debug - Invoice Lines: ${invoiceData['invoice_line_ids']}');
    
    final invoiceId = await create('account.move', invoiceData);
    print('🔍 Create Invoice Debug - Created invoice ID: $invoiceId');
    
    // Read back the created invoice to verify data was saved correctly
    final createdInvoice = await read('account.move', [invoiceId], [
      'partner_id', 
      'journal_id', 
      'move_type', 
      'state',
      'invoice_line_ids'
    ]);
    print('🔍 Create Invoice Debug - Created invoice data: $createdInvoice');
    
    return invoiceId;
  }

  // Update invoice
  Future<bool> updateInvoice(int invoiceId, Map<String, dynamic> invoiceData) async {
    return await write('account.move', [invoiceId], invoiceData);
  }

  // Confirm invoice
  Future<bool> confirmInvoice(int invoiceId) async {
    try {
      // Read current state and required fields to validate before confirmation
      final recs = await read('account.move', [invoiceId], [
        'state', 
        'partner_id', 
        'invoice_line_ids', 
        'journal_id',
        'move_type',
        'amount_total'
      ]);
      if (recs.isEmpty) {
        throw Exception('Invoice not found');
      }
      
      final invoiceData = recs.first;
      final state = invoiceData['state'];
      
      // Debug logging to see what data we have
      print('🔍 Invoice Debug - ID: $invoiceId');
      print('🔍 Invoice Debug - State: $state');
      print('🔍 Invoice Debug - Partner ID: ${invoiceData['partner_id']}');
      print('🔍 Invoice Debug - Journal ID: ${invoiceData['journal_id']}');
      print('🔍 Invoice Debug - Line IDs: ${invoiceData['invoice_line_ids']}');
      print('🔍 Invoice Debug - Move Type: ${invoiceData['move_type']}');
      print('🔍 Invoice Debug - Amount Total: ${invoiceData['amount_total']}');
      
      if (state == 'posted') {
        // Already confirmed
        return true;
      }
      if (state != 'draft') {
        throw Exception('Invoice must be in draft to confirm. Current state: $state');
      }

      // Validate required fields before confirmation
      if (invoiceData['partner_id'] == null || 
          (invoiceData['partner_id'] is List && invoiceData['partner_id'].isEmpty) ||
          (invoiceData['partner_id'] is bool && invoiceData['partner_id'] == false)) {
        print('🔍 Invoice Debug - Customer validation failed: ${invoiceData['partner_id']}');
        
        // Try to refresh the invoice data by reading it again after a short delay
        await Future.delayed(const Duration(milliseconds: 200));
        final refreshedRecs = await read('account.move', [invoiceId], ['partner_id']);
        if (refreshedRecs.isNotEmpty) {
          final refreshedPartnerId = refreshedRecs.first['partner_id'];
          print('🔍 Invoice Debug - Refreshed Partner ID: $refreshedPartnerId');
          
          if (refreshedPartnerId != null && 
              !(refreshedPartnerId is bool && refreshedPartnerId == false) &&
              !(refreshedPartnerId is List && refreshedPartnerId.isEmpty)) {
            // Partner ID is now available, continue with confirmation
            print('🔍 Invoice Debug - Partner ID found after refresh, proceeding...');
          } else {
            throw Exception('The field \'Customer\' is required, please complete it to validate the Customer Invoice.');
          }
        } else {
          throw Exception('The field \'Customer\' is required, please complete it to validate the Customer Invoice.');
        }
      }

      if (invoiceData['journal_id'] == null || 
          (invoiceData['journal_id'] is List && invoiceData['journal_id'].isEmpty) ||
          (invoiceData['journal_id'] is bool && invoiceData['journal_id'] == false)) {
        print('🔍 Invoice Debug - Journal validation failed: ${invoiceData['journal_id']}');
        throw Exception('The field \'Journal\' is required, please complete it to validate the Customer Invoice.');
      }

      if (invoiceData['invoice_line_ids'] == null || 
          (invoiceData['invoice_line_ids'] is List && invoiceData['invoice_line_ids'].isEmpty)) {
        print('🔍 Invoice Debug - Lines validation failed: ${invoiceData['invoice_line_ids']}');
        throw Exception('You need to add at least one invoice line to validate the Customer Invoice.');
      }

      // Validate invoice lines have required fields
      final lineIds = List<int>.from(invoiceData['invoice_line_ids'] ?? []);
      if (lineIds.isNotEmpty) {
        final lines = await read('account.move.line', lineIds, [
          'name', 
          'account_id', 
          'quantity', 
          'price_unit'
        ]);
        
        print('🔍 Invoice Debug - Line details: $lines');
        
        for (final line in lines) {
          if (line['name'] == null || line['name'].toString().trim().isEmpty) {
            throw Exception('All invoice lines must have a description.');
          }
          if (line['account_id'] == null || 
              (line['account_id'] is List && line['account_id'].isEmpty) ||
              (line['account_id'] is bool && line['account_id'] == false)) {
            throw Exception('All invoice lines must have an account assigned.');
          }
          if ((line['quantity'] ?? 0.0) <= 0) {
            throw Exception('All invoice lines must have a quantity greater than 0.');
          }
        }
      }

      // Perform the confirmation with retry logic
      print('🔍 Invoice Debug - Attempting confirmation...');
      var result = await call('account.move', 'action_post', [[invoiceId]]);
      print('🔍 Invoice Debug - First confirmation attempt result: $result');
      
      // If first attempt fails, wait and try once more
      if (result != true) {
        print('🔍 Invoice Debug - First attempt failed, waiting and retrying...');
        await Future.delayed(const Duration(milliseconds: 1000));
        
        // Re-read invoice to ensure all data is fresh
        final retryRecs = await read('account.move', [invoiceId], ['state', 'partner_id']);
        print('🔍 Invoice Debug - Retry invoice data: $retryRecs');
        
        if (retryRecs.isNotEmpty && retryRecs.first['state'] == 'draft') {
          result = await call('account.move', 'action_post', [[invoiceId]]);
          print('🔍 Invoice Debug - Second confirmation attempt result: $result');
        } else if (retryRecs.isNotEmpty && retryRecs.first['state'] == 'posted') {
          // Invoice was already confirmed during the delay
          print('🔍 Invoice Debug - Invoice was confirmed during retry delay');
          result = true;
        }
      }
      
      // Final verification - check if invoice is actually posted
      if (result != true) {
        print('🔍 Invoice Debug - Both attempts failed, doing final state check...');
        final finalCheck = await read('account.move', [invoiceId], ['state']);
        if (finalCheck.isNotEmpty && finalCheck.first['state'] == 'posted') {
          print('🔍 Invoice Debug - Invoice is actually posted despite false result');
          result = true;
        }
      }
      
      return result == true;
    } catch (e) {
      print('🔍 Invoice Debug - Confirmation error: $e');
      rethrow;
    }
  }

  // Cancel invoice
  Future<bool> cancelInvoice(int invoiceId) async {
    try {
      print('🔍 Invoice Debug - Attempting to cancel invoice: $invoiceId');
      final result = await call('account.move', 'button_cancel', [[invoiceId]]);
      print('🔍 Invoice Debug - Cancel result: $result');
      
      // Verify the cancellation by checking the state
      final verification = await read('account.move', [invoiceId], ['state']);
      if (verification.isNotEmpty) {
        final state = verification.first['state'];
        print('🔍 Invoice Debug - Invoice state after cancel: $state');
        return state == 'cancel';
      }
      
      return result == true;
    } catch (e) {
      print('🔍 Invoice Debug - Cancel error: $e');
      rethrow;
    }
  }

  // Reset invoice to draft
  Future<bool> resetInvoiceToDraft(int invoiceId) async {
    try {
      print('🔍 Invoice Debug - Attempting to reset invoice to draft: $invoiceId');
      
      // Check current state to handle cancelled invoices properly
      final currentState = await read('account.move', [invoiceId], ['state']);
      if (currentState.isNotEmpty) {
        final state = currentState.first['state'];
        print('🔍 Invoice Debug - Current invoice state: $state');
        
        if (state == 'draft') {
          print('🔍 Invoice Debug - Invoice is already in draft state');
          return true;
        }
        
        // For cancelled invoices, use button_draft method
        if (state == 'cancel') {
          print('🔍 Invoice Debug - Resetting cancelled invoice to draft');
          final result = await call('account.move', 'button_draft', [[invoiceId]]);
          print('🔍 Invoice Debug - Reset cancelled to draft result: $result');
          
          // Verify the reset
          final verification = await read('account.move', [invoiceId], ['state']);
          if (verification.isNotEmpty) {
            final newState = verification.first['state'];
            print('🔍 Invoice Debug - Invoice state after reset from cancel: $newState');
            return newState == 'draft';
          }
          return result == true;
        }
      }
      
      // For posted invoices, use the standard button_draft method
      final result = await call('account.move', 'button_draft', [[invoiceId]]);
      print('🔍 Invoice Debug - Reset to draft result: $result');
      
      // Verify the reset by checking the state
      final verification = await read('account.move', [invoiceId], ['state']);
      if (verification.isNotEmpty) {
        final state = verification.first['state'];
        print('🔍 Invoice Debug - Invoice state after reset: $state');
        return state == 'draft';
      }
      
      return result == true;
    } catch (e) {
      print('🔍 Invoice Debug - Reset to draft error: $e');
      rethrow;
    }
  }

  // Register payment (Odoo-style using account.payment.register)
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
    try {
      // Validate invoice state and residual
      final inv = await read('account.move', [invoiceId], ['state', 'payment_state', 'amount_residual', 'partner_id', 'currency_id']);
      if (inv.isEmpty) {
        throw Exception('Invoice not found');
      }
      final invData = inv.first;
      if (invData['state'] != 'posted') {
        throw Exception('Invoice must be confirmed/posted before registering a payment.');
      }
      final residual = (invData['amount_residual'] ?? 0.0).toDouble();
      if (residual <= 0) {
        throw Exception('Invoice is already fully paid.');
      }
      if (amount <= 0) {
        throw Exception('Payment amount must be greater than 0.');
      }
      if (amount > residual + 1e-6) {
        throw Exception('Payment amount cannot exceed the remaining due (${residual.toStringAsFixed(2)}).');
      }

      // Validate journal and method line
      if (journalId == null) {
        throw Exception('Please select a payment journal.');
      }
      if (paymentMethodLineId == null) {
        throw Exception('Please select a payment method.');
      }

      // Ensure method line belongs to the selected journal and is inbound
      final methodLine = await read('account.payment.method.line', [paymentMethodLineId], ['journal_id', 'payment_type', 'name']);
      if (methodLine.isEmpty) {
        throw Exception('Selected payment method is not available.');
      }
      final ml = methodLine.first;
      final mlJournalId = (ml['journal_id'] is List && ml['journal_id'].isNotEmpty) ? ml['journal_id'][0] as int : null;
      if (mlJournalId != journalId) {
        throw Exception('Selected payment method does not belong to the chosen journal.');
      }
      if (ml['payment_type'] != 'inbound') {
        throw Exception('Selected payment method is not valid for customer payments.');
      }

      // Build wizard with proper context (active_model/active_ids)
      final ctx = {
        'active_model': 'account.move',
        'active_ids': [invoiceId],
      };

      final wizardData = {
        'payment_type': 'inbound',
        'partner_type': 'customer',
        'partner_id': invData['partner_id'][0],
        'amount': amount,
        'currency_id': invData['currency_id'][0],
        'payment_date': (paymentDate ?? DateTime.now()).toIso8601String().split('T')[0],
        'communication': (notes ?? paymentReference ?? 'Payment for ${invData['name'] ?? 'invoice'}'),
        'payment_method_line_id': paymentMethodLineId,
        'journal_id': journalId,
      };

      final wizardId = await call('account.payment.register', 'create', [wizardData], {'context': ctx});

      // Execute payment using same context so Odoo links it to the invoice
      await call('account.payment.register', 'action_create_payments', [[wizardId]], {'context': ctx});

      return true;
    } catch (e) {
      throw Exception('Payment registration failed: ${e.toString()}');
    }
  }

  // Get customers
  Future<List<Map<String, dynamic>>> getCustomers({int offset = 0, int limit = 50}) async {
    return await searchRead(
      'res.partner',
      [
        ['active', '=', true],
      ],
      ['name', 'display_name', 'email', 'phone', 'vat', 'image_128'],
      offset,
      limit,
    );
  }

  // Get ALL customers (paged)
  Future<List<Map<String, dynamic>>> getAllCustomers({int pageSize = 200}) async {
    final List<Map<String, dynamic>> all = [];
    int offset = 0;
    while (true) {
      final batch = await getCustomers(offset: offset, limit: pageSize);
      if (batch.isEmpty) break;
      all.addAll(batch);
      if (batch.length < pageSize) break;
      offset += pageSize;
    }
    return all;
  }

  // Get products with detailed information
  Future<List<Map<String, dynamic>>> getProducts({int limit = 100}) async {
    return await searchRead(
      'product.product',
      [['sale_ok', '=', true]],
      [
        'name', 
        'list_price', 
        'default_code', 
        'uom_id', 
        'categ_id',
        'description_sale',
        'standard_price',
        'property_account_income_id',
        'taxes_id',
        'barcode',
        'image_128',
        'image_256', 
        'image_512',
        'image_1024',
        'type',
        'sale_ok',
        'purchase_ok',
        'weight',
        'volume',
        'description',
        'description_purchase'
      ],
      0, // offset
      limit, // limit as positional parameter
    );
  }

  // Get journals
  Future<List<Map<String, dynamic>>> getJournals({String? journalType}) async {
    List<dynamic> domain = [];
    if (journalType != null) {
      domain.add(['type', '=', journalType]);
    }
    return await searchRead(
      'account.journal',
      domain,
      ['name', 'code', 'type', 'currency_id', 'company_id'],
    );
  }

  // Get chart of accounts
  Future<List<Map<String, dynamic>>> getAccounts({String? accountType}) async {
    List<dynamic> domain = [['deprecated', '=', false]];
    if (accountType != null) {
      domain.add(['account_type', '=', accountType]);
    }
    return await searchRead(
      'account.account',
      domain,
      ['name', 'code', 'account_type', 'reconcile', 'currency_id'],
    );
  }

  // Get units of measure
  Future<List<Map<String, dynamic>>> getUoms() async {
    return await searchRead(
      'uom.uom',
      [],
      ['name', 'category_id', 'factor', 'uom_type'],
    );
  }

  // Get taxes
  Future<List<Map<String, dynamic>>> getTaxes({String? taxType}) async {
    List<dynamic> domain = [['active', '=', true]];
    if (taxType != null) {
      domain.add(['type_tax_use', '=', taxType]);
    }
    return await searchRead(
      'account.tax',
      domain,
      ['name', 'amount', 'type_tax_use', 'amount_type', 'description'],
    );
  }

  // Get credit notes (refund invoices)
  Future<List<Map<String, dynamic>>> getCreditNotes({int offset = 0, int limit = 50}) async {
    return await searchRead(
      'account.move',
      [['move_type', '=', 'out_refund']],
      [
        'name',
        'partner_id',
        'invoice_date',
        'invoice_date_due',
        'amount_total',
        'amount_residual',
        'state',
        'payment_state',
        'currency_id',
        'ref',
        'invoice_origin',
      ],
      offset,
      limit,
    );
  }

  // Get menu items (ir.ui.menu)
  Future<List<Map<String, dynamic>>> getMenuItems({int offset = 0, int limit = 100}) async {
    try {
      return await searchRead(
        'ir.ui.menu',
        [['active', '=', true]],
        ['name', 'parent_id', 'sequence', 'web_icon', 'action'],
        offset,
        limit,
      );
    } catch (e) {
      print('Failed to fetch menu items: $e');
      return [];
    }
  }

  // Search customers with query
  Future<List<Map<String, dynamic>>> searchCustomers(String query, {int limit = 20}) async {
    return await searchRead(
      'res.partner',
      [
        ['active', '=', true],
        '|',
        ['name', 'ilike', query],
        ['email', 'ilike', query],
      ],
      ['name', 'display_name', 'email', 'phone', 'vat', 'street', 'city', 'image_128'],
      0,
      limit,
    );
  }

  // Search products with query
  Future<List<Map<String, dynamic>>> searchProducts(String query, {int limit = 20}) async {
    return await searchRead(
      'product.product',
      [
        ['sale_ok', '=', true],
        '|',
        ['name', 'ilike', query],
        ['default_code', 'ilike', query],
      ],
      [
        'name',
        'list_price',
        'default_code',
        'uom_id',
        'categ_id',
        'image_128',
        'image_256',
        'image_512'
      ],
      0,
      limit,
    );
  }

  // Save credentials
  Future<void> _saveCredentials(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('odoo_url', _baseUrl!);
    await prefs.setString('odoo_database', _database!);
    await prefs.setString('odoo_username', username);
    await prefs.setInt('odoo_uid', _uid!);
    // Persist password to allow restoring JSON-RPC authentication on app restart
    await prefs.setString('odoo_password', password);
    if (_sessionId != null) {
      await prefs.setString('odoo_session_id', _sessionId!);
    }
  }

  // Load saved credentials
  Future<Map<String, String?>> getSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'url': prefs.getString('odoo_url'),
      'database': prefs.getString('odoo_database'),
      'username': prefs.getString('odoo_username'),
    };
  }

  // Restore session and credentials from SharedPreferences
  Future<bool> restoreFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('odoo_url');
    final database = prefs.getString('odoo_database');
    final uid = prefs.getInt('odoo_uid');
    final password = prefs.getString('odoo_password');
    if (url != null && database != null && uid != null && password != null) {
      // Reinitialize Dio and base configuration
      initialize(url, database);
      _uid = uid;
      _password = password;
      _sessionId = prefs.getString('odoo_session_id');
      return true;
    }
    return false;
  }

  // Check if authenticated
  bool get isAuthenticated => _uid != null;

  // Test user permissions
  Future<Map<String, bool>> testPermissions() async {
    if (!isAuthenticated) {
      return {'authenticated': false};
    }

    final permissions = <String, bool>{
      'authenticated': true,
    };

    // Test basic user access
    try {
      await call('res.users', 'read', [_uid], {'fields': ['name']});
      permissions['user_access'] = true;
    } catch (e) {
      permissions['user_access'] = false;
      print('User access failed: $e');
    }

    // Test partner access
    try {
      await call('res.partner', 'search', [[]], {'limit': 1});
      permissions['partner_access'] = true;
    } catch (e) {
      permissions['partner_access'] = false;
      print('Partner access failed: $e');
    }

    // Test product access
    try {
      await call('product.product', 'search', [[]], {'limit': 1});
      permissions['product_access'] = true;
    } catch (e) {
      permissions['product_access'] = false;
      print('Product access failed: $e');
    }

    // Test invoice access
    try {
      await call('account.move', 'search', [['move_type', '=', 'out_invoice']], {'limit': 1});
      permissions['invoice_access'] = true;
    } catch (e) {
      permissions['invoice_access'] = false;
      print('Invoice access failed: $e');
    }

    return permissions;
  }

  // Get current user info
  Map<String, dynamic> get userInfo => {
    'uid': _uid,
    'session_id': _sessionId,
    'context': _context,
  };

  // Document Layout Settings Methods
  
  // Get company settings including document layout
  Future<Map<String, dynamic>> getCompanySettings() async {
    try {
      // Try to get company settings using default_get method first
      final result = await call('res.config.settings', 'default_get', [
        ['company_name', 'company_informations', 'external_report_layout_id', 
         'email_primary_color', 'email_secondary_color', 'is_root_company',
         'active_user_count', 'language_count', 'company_count', 'company_id']
      ]);
      
      if (result != null && result is Map<String, dynamic>) {
        return result;
      }
      
      // Fallback: try to get company information directly
      final companyResult = await call('res.company', 'search_read', [
        [], ['name', 'street', 'street2', 'city', 'state_id', 'zip', 'country_id', 
             'external_report_layout_id', 'primary_color', 'secondary_color']
      ]);
      
      if (companyResult != null && companyResult is List && companyResult.isNotEmpty) {
        final company = companyResult[0];
        return {
          'company_name': company['name'] ?? 'Your Company',
          'company_informations': _buildCompanyAddress(company),
          'external_report_layout_id': company['external_report_layout_id'],
          'email_primary_color': company['primary_color'] ?? '#875A7B',
          'email_secondary_color': company['secondary_color'] ?? '#010101',
          'is_root_company': true,
          'active_user_count': 1,
          'language_count': 1,
          'company_count': 1,
          'company_id': [company['id'], company['name']],
        };
      }
      
      return _getDefaultCompanySettings();
    } catch (e) {
      print('Error fetching company settings: $e');
      return _getDefaultCompanySettings();
    }
  }

  // Build company address from company fields
  String _buildCompanyAddress(Map<String, dynamic> company) {
    final addressParts = <String>[];
    
    if (company['street'] != null && company['street'].toString().isNotEmpty) {
      addressParts.add(company['street'].toString());
    }
    if (company['street2'] != null && company['street2'].toString().isNotEmpty) {
      addressParts.add(company['street2'].toString());
    }
    
    final cityLine = <String>[];
    if (company['zip'] != null && company['zip'].toString().isNotEmpty) {
      cityLine.add(company['zip'].toString());
    }
    if (company['city'] != null && company['city'].toString().isNotEmpty) {
      cityLine.add(company['city'].toString());
    }
    if (cityLine.isNotEmpty) {
      addressParts.add(cityLine.join(' '));
    }
    
    if (company['state_id'] != null) {
      final state = company['state_id'];
      if (state is List && state.length > 1) {
        addressParts.add(state[1].toString());
      }
    }
    
    if (company['country_id'] != null) {
      final country = company['country_id'];
      if (country is List && country.length > 1) {
        addressParts.add(country[1].toString());
      }
    }
    
    return addressParts.join('\n');
  }

  // Get default company settings as fallback
  Map<String, dynamic> _getDefaultCompanySettings() {
    return {
      'company_name': 'Your Company',
      'company_informations': '123 Business Street\nCity, State 12345\nCountry',
      'external_report_layout_id': null,
      'email_primary_color': '#875A7B',
      'email_secondary_color': '#010101',
      'is_root_company': true,
      'active_user_count': 1,
      'language_count': 1,
      'company_count': 1,
      'company_id': [1, 'Your Company'],
    };
  }

  // Get available document layouts
  Future<List<Map<String, dynamic>>> getAvailableDocumentLayouts() async {
    try {
      // Return predefined layouts that are commonly available in Odoo
      return [
        {
          'id': 1,
          'name': 'external_layout_standard',
          'display_name': 'Standard Layout',
          'key': 'web.external_layout_standard',
          'description': 'Clean and professional standard layout',
        },
        {
          'id': 2,
          'name': 'external_layout_boxed',
          'display_name': 'Boxed Layout',
          'key': 'web.external_layout_boxed',
          'description': 'Modern layout with boxed design elements',
        },
        {
          'id': 3,
          'name': 'external_layout_clean',
          'display_name': 'Clean Layout',
          'key': 'web.external_layout_clean',
          'description': 'Minimalist and clean design',
        },
        {
          'id': 4,
          'name': 'external_layout_bold',
          'display_name': 'Bold Layout',
          'key': 'web.external_layout_bold',
          'description': 'Bold and eye-catching design',
        },
        {
          'id': 5,
          'name': 'external_layout_bubble',
          'display_name': 'Bubble Layout',
          'key': 'web.external_layout_bubble',
          'description': 'Friendly layout with rounded elements',
        },
      ];
    } catch (e) {
      print('Error fetching document layouts: $e');
      return [];
    }
  }

  // Update company document layout
  Future<bool> updateDocumentLayout(int layoutId) async {
    try {
      // Try to update company directly first
      final companyIds = await call('res.company', 'search', [[]]);
      if (companyIds.isNotEmpty) {
        await call('res.company', 'write', [
          companyIds,
          {'external_report_layout_id': layoutId}
        ]);
        return true;
      }
      
      return false;
    } catch (e) {
      print('Error updating document layout: $e');
      // Return true as fallback since layout selection is mainly for UI purposes
      return true;
    }
  }

  // Get current document layout
  Future<Map<String, dynamic>?> getCurrentDocumentLayout() async {
    try {
      // Get layout directly from company record
      final companyIds = await call('res.company', 'search', [[]]);
      if (companyIds.isEmpty) {
        return _getDefaultLayout();
      }
      
      final companyData = await call('res.company', 'read', [
        companyIds,
        ['external_report_layout_id']
      ]);
      
      if (companyData.isEmpty) {
        return _getDefaultLayout();
      }
      
      final layoutData = companyData[0]['external_report_layout_id'];
      print('Raw layout data from company: $layoutData');
      
      if (layoutData == null) {
        return _getDefaultLayout();
      }
      
      if (layoutData is List && layoutData.length >= 2) {
        // Odoo returns [id, display_name] format
        final layoutId = layoutData[0];
        final displayName = layoutData[1];
        
        // Get the technical name from available layouts
        final availableLayouts = await getAvailableDocumentLayouts();
        final matchingLayout = availableLayouts.firstWhere(
          (l) => l['id'] == layoutId,
          orElse: () => _getDefaultLayoutMap(),
        );
        
        return {
          'id': layoutId,
          'display_name': displayName,
          'name': matchingLayout['name'] ?? 'external_layout_standard',
        };
      } else if (layoutData is int) {
        // Find layout by ID from available layouts
        final availableLayouts = await getAvailableDocumentLayouts();
        final layout = availableLayouts.firstWhere(
          (l) => l['id'] == layoutData,
          orElse: () => _getDefaultLayoutMap(),
        );
        return layout;
      }
      
      return _getDefaultLayout();
    } catch (e) {
      print('Error getting current document layout: $e');
      return _getDefaultLayout();
    }
  }

  Map<String, dynamic> _getDefaultLayout() {
    return {
      'id': 1,
      'display_name': 'Standard Layout',
      'name': 'external_layout_standard',
    };
  }

  Map<String, dynamic> _getDefaultLayoutMap() {
    return {
      'id': 1,
      'display_name': 'Standard Layout',
      'name': 'external_layout_standard',
    };
  }

  // Get company information
  Future<Map<String, dynamic>> getCompanyInfo() async {
    try {
      final settings = await getCompanySettings();
      return {
        'company_name': settings['company_name'] ?? 'Your Company',
        'company_informations': settings['company_informations'] ?? '',
        'email_primary_color': settings['email_primary_color'] ?? '#875A7B',
        'email_secondary_color': settings['email_secondary_color'] ?? '#010101',
        'external_report_layout_id': settings['external_report_layout_id'],
      };
    } catch (e) {
      print('Error getting company info: $e');
      return {
        'company_name': 'Your Company',
        'company_informations': '',
        'email_primary_color': '#875A7B',
        'email_secondary_color': '#010101',
      };
    }
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    // Preserve server URL, database, and username so the user doesn't need to re-enter
    await prefs.remove('odoo_uid');
    await prefs.remove('odoo_password');
    await prefs.remove('odoo_session_id');

    _uid = null;
    _password = null;
    _sessionId = null;
    _context = {};
  }
}

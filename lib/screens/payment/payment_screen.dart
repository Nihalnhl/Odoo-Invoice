import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import '../../providers/invoice_provider.dart';
import '../../services/payment_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import 'payment_status_screen.dart';

class PaymentScreen extends StatefulWidget {
  final int invoiceId;
  final Map<String, dynamic> invoice;

  const PaymentScreen({
    Key? key,
    required this.invoiceId,
    required this.invoice,
  }) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormBuilderState>();
  final _amountController = TextEditingController();
  final PaymentService _paymentService = PaymentService();
  
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cash;
  double _dueAmount = 0.0;
  bool _isPartialPayment = false;
  bool _isProcessingPayment = false;
  PaymentResult? _lastPaymentResult;
  String _paymentState = 'not_paid';

  // Odoo payment options
  List<Map<String, dynamic>> _journals = [];
  List<Map<String, dynamic>> _methodLines = [];
  int? _selectedJournalId;
  int? _selectedMethodLineId;
  bool _loadingPaymentOptions = false;

  @override
  void initState() {
    super.initState();
    _dueAmount = (widget.invoice['amount_residual'] ?? 0.0).toDouble();
    _amountController.text = _dueAmount.toStringAsFixed(2);
    _paymentState = (widget.invoice['payment_state'] ?? 'not_paid').toString();
    
    // Configure payment service with demo credentials
    _paymentService.configure(const PaymentGatewayConfig(
      stripePublishableKey: 'pk_test_demo', // Replace with actual keys
      stripeSecretKey: 'sk_test_demo',
      paypalClientId: 'demo_client_id',
      paypalClientSecret: 'demo_client_secret',
      razorpayKeyId: 'rzp_test_demo',
      razorpayKeySecret: 'demo_secret',
      sandboxMode: true,
    ));

    _loadJournalsAndMethods();

    // Refresh latest invoice state/payment_state after initial build
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshInvoiceState());
  }

  Future<void> _loadJournalsAndMethods() async {
    setState(() => _loadingPaymentOptions = true);
    try {
      final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
      final journals = await invoiceProvider.getPaymentJournals();
      setState(() {
        _journals = journals;
        _selectedJournalId = journals.isNotEmpty ? journals.first['id'] as int : null;
      });
      if (_selectedJournalId != null) {
        await _loadMethodsForJournal(_selectedJournalId!);
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingPaymentOptions = false);
    }
  }

  Future<void> _loadMethodsForJournal(int journalId) async {
    final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
    final methods = await invoiceProvider.getPaymentMethodLines(journalId);
    setState(() {
      _methodLines = methods;
      _selectedMethodLineId = methods.isNotEmpty ? methods.first['id'] as int : null;
    });
  }

  Future<void> _refreshInvoiceState() async {
    final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
    try {
      final latest = await invoiceProvider.getInvoiceDetails(widget.invoiceId);
      if (latest != null) {
        setState(() {
          _paymentState = (latest['payment_state'] ?? _paymentState).toString();
          _dueAmount = (latest['amount_residual'] ?? _dueAmount).toDouble();
          if (!_isPartialPayment) {
            _amountController.text = _dueAmount.toStringAsFixed(2);
          }
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount = (widget.invoice['amount_total'] ?? 0.0).toDouble();
    final paidAmount = totalAmount - _dueAmount;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Payment',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: FormBuilder(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Invoice Summary
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Invoice Summary',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildSummaryRow('Invoice Number', widget.invoice['name'] ?? 'N/A'),
                            _buildSummaryRow('Customer', widget.invoice['partner_id']?[1] ?? 'N/A'),
                            _buildSummaryRow('Total Amount', '\$${totalAmount.toStringAsFixed(2)}'),
                            _buildSummaryRow('Paid Amount', '\$${paidAmount.toStringAsFixed(2)}'),
                            const Divider(),
                            _buildSummaryRow(
                              'Due Amount', 
                              '\$${_dueAmount.toStringAsFixed(2)}',
                              isHighlighted: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_paymentState == 'in_payment') ...[
                      Card(
                        color: Colors.amberAccent.withOpacity(0.2),
                        child: const ListTile(
                          leading: Icon(Icons.info, color: Colors.amber),
                          title: Text("There are payments in progress. Make sure you don't pay twice."),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Payment Method Selection
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Method',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: _paymentService.getAvailablePaymentMethods().map((method) {
                                final isSelected = _selectedPaymentMethod == method;
                                final methodName = _paymentService.getPaymentMethodName(method);
                                final methodIcon = _getPaymentMethodIcon(method);
                                
                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedPaymentMethod = method;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isSelected 
                                        ? Theme.of(context).primaryColor.withOpacity(0.1)
                                        : Colors.grey.shade100,
                                      border: Border.all(
                                        color: isSelected 
                                          ? Theme.of(context).primaryColor
                                          : Colors.grey.shade300,
                                        width: 2,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          methodIcon,
                                          color: isSelected 
                                            ? Theme.of(context).primaryColor
                                            : Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          methodName,
                                          style: TextStyle(
                                            color: isSelected 
                                              ? Theme.of(context).primaryColor
                                              : Colors.grey.shade700,
                                            fontWeight: isSelected 
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Odoo Journal & Method Selection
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
                                  'Journal & Method',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                if (_loadingPaymentOptions)
                                  const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              value: _selectedJournalId,
                              decoration: InputDecoration(
                                labelText: 'Payment Journal',
                                prefixIcon: const Icon(Icons.account_balance_wallet),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _journals
                                  .map((j) => DropdownMenuItem<int>(
                                        value: j['id'] as int,
                                        child: Text(j['name']?.toString() ?? 'Journal'),
                                      ))
                                  .toList(),
                              onChanged: (val) async {
                                if (val == null) return;
                                setState(() {
                                  _selectedJournalId = val;
                                  _methodLines = [];
                                  _selectedMethodLineId = null;
                                });
                                await _loadMethodsForJournal(val);
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              value: _selectedMethodLineId,
                              decoration: InputDecoration(
                                labelText: 'Payment Method',
                                prefixIcon: const Icon(Icons.payments),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _methodLines
                                  .map((m) => DropdownMenuItem<int>(
                                        value: m['id'] as int,
                                        child: Text(m['name']?.toString() ?? 'Method'),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedMethodLineId = val;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Amount
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Amount',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            
                            // Full/Partial Payment Toggle
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isPartialPayment = false;
                                        _amountController.text = _dueAmount.toStringAsFixed(2);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: !_isPartialPayment 
                                          ? Theme.of(context).primaryColor.withOpacity(0.1)
                                          : Colors.grey.shade100,
                                        border: Border.all(
                                          color: !_isPartialPayment 
                                            ? Theme.of(context).primaryColor
                                            : Colors.grey.shade300,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.payment,
                                            color: !_isPartialPayment
                                              ? Theme.of(context).primaryColor
                                              : Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              'Full Payment',
                                              softWrap: true,
                                              style: TextStyle(
                                                color: !_isPartialPayment
                                                  ? Theme.of(context).primaryColor
                                                  : Colors.grey.shade700,
                                                fontWeight: !_isPartialPayment
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isPartialPayment = true;
                                        _amountController.clear();
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: _isPartialPayment 
                                          ? Theme.of(context).primaryColor.withOpacity(0.1)
                                          : Colors.grey.shade100,
                                        border: Border.all(
                                          color: _isPartialPayment 
                                            ? Theme.of(context).primaryColor
                                            : Colors.grey.shade300,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.payments,
                                            color: _isPartialPayment
                                              ? Theme.of(context).primaryColor
                                              : Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              'Partial Payment',
                                              softWrap: true,
                                              style: TextStyle(
                                                color: _isPartialPayment
                                                  ? Theme.of(context).primaryColor
                                                  : Colors.grey.shade700,
                                                fontWeight: _isPartialPayment
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Amount Input
                            CustomTextField(
                              controller: _amountController,
                              name: 'payment_amount',
                              labelText: 'Payment Amount',
                              hintText: 'Enter payment amount',
                              prefixIcon: Icons.attach_money,
                              keyboardType: TextInputType.number,
                              enabled: _isPartialPayment,
                              validator: FormBuilderValidators.compose([
                                FormBuilderValidators.required(),
                                FormBuilderValidators.numeric(),
                                (value) {
                                  if (value != null) {
                                    final amount = double.tryParse(value);
                                    if (amount != null && amount > _dueAmount) {
                                      return 'Amount cannot exceed due amount';
                                    }
                                    if (amount != null && amount <= 0) {
                                      return 'Amount must be greater than 0';
                                    }
                                  }
                                  return null;
                                },
                              ]),
                            ),
                            
                            if (_isPartialPayment) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Maximum amount: \$${_dueAmount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Date
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Date',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FormBuilderDateTimePicker(
                              name: 'payment_date',
                              inputType: InputType.date,
                              decoration: InputDecoration(
                                labelText: 'Payment Date',
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              initialValue: DateTime.now(),
                              validator: FormBuilderValidators.required(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Notes
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Notes',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              name: 'payment_notes',
                              labelText: 'Notes (Optional)',
                              hintText: 'Add payment notes or reference',
                              prefixIcon: Icons.note,
                              maxLines: 3,
                              textInputAction: TextInputAction.done,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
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
                          onPressed: (invoiceProvider.isLoading || _isProcessingPayment) ? null : _registerPayment,
                          text: _isProcessingPayment ? 'Processing...' : 'Process Payment',
                          icon: Icons.payment,
                          isLoading: invoiceProvider.isLoading || _isProcessingPayment,
                        );
                      },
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

  Widget _buildSummaryRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isHighlighted ? Theme.of(context).primaryColor : Colors.grey.shade700,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isHighlighted ? Theme.of(context).primaryColor : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _registerPayment() async {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      final formData = _formKey.currentState!.value;
      final paymentAmount = double.tryParse(_amountController.text) ?? 0.0;

      // Odoo-like validations before any processing
      if (_loadingPaymentOptions) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment options are still loading. Please wait.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_selectedJournalId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a payment journal'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedMethodLineId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a payment method'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (paymentAmount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid payment amount'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Refresh invoice state and residual from server to mirror Odoo checks
      final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
      final latest = await invoiceProvider.getInvoiceDetails(widget.invoiceId);
      if (latest == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load invoice details. Try again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final latestState = (latest['state'] ?? '').toString();
      final latestResidual = (latest['amount_residual'] ?? 0.0).toDouble();
      final latestPaymentState = (latest['payment_state'] ?? '').toString();
      setState(() { _paymentState = latestPaymentState; });

      if (latestState != 'posted') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invoice must be confirmed before registering a payment.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (latestResidual <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invoice is already fully paid.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (paymentAmount > latestResidual + 1e-6) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment amount cannot exceed remaining due (\${latestResidual.toStringAsFixed(2)}).'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _dueAmount = latestResidual;
        });
        return;
      }

      // Warn if payments are in progress (do not block)
      if (latestPaymentState == 'in_payment') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("There are payments in progress. Make sure you don't pay twice."),
            backgroundColor: Colors.amber.shade700,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Payment Amount: \${paymentAmount.toStringAsFixed(2)}'),
              Text('Payment Method: ${_paymentService.getPaymentMethodName(_selectedPaymentMethod)}'),
              Text('Payment Date: ${formData['payment_date']?.toLocal().toString().split(' ')[0]}'),
              const SizedBox(height: 8),
              const Text('Are you sure you want to register this payment?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        setState(() {
          _isProcessingPayment = true;
        });

        try {
          // Process payment through payment service first
          final paymentResult = await _paymentService.processPayment(
            amount: paymentAmount,
            method: _selectedPaymentMethod,
            currency: 'USD',
            description: 'Invoice payment for ${widget.invoice['name'] ?? ''}',
            metadata: {
              'invoice_id': widget.invoiceId.toString(),
              'invoice_number': widget.invoice['name'] ?? '',
              'customer_name': widget.invoice['partner_id']?[1] ?? '',
            },
          );

          _lastPaymentResult = paymentResult;

          if (paymentResult.success) {
            // Register payment in Odoo after successful payment processing
            final success = await invoiceProvider.registerPayment(
              widget.invoiceId,
              paymentAmount,
              _selectedPaymentMethod,
              paymentReference: paymentResult.transactionId,
              paymentDate: formData['payment_date'],
              notes: formData['payment_notes'],
              journalId: _selectedJournalId,
              paymentMethodLineId: _selectedMethodLineId,
            );

            if (!success && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(invoiceProvider.error ?? 'Failed to register payment in Odoo'),
                  backgroundColor: Colors.red,
                ),
              );
            }

            // Navigate to payment status screen regardless of registration success
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => PaymentStatusScreen(
                    paymentResult: paymentResult,
                    invoice: widget.invoice,
                    amount: paymentAmount,
                  ),
                ),
              );
            }
          } else {
            // Navigate to payment status screen for failed payments
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => PaymentStatusScreen(
                    paymentResult: paymentResult,
                    invoice: widget.invoice,
                    amount: paymentAmount,
                  ),
                ),
              );
            }
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Payment processing error: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } finally {
          setState(() {
            _isProcessingPayment = false;
          });
        }
      }
    }
  }

  IconData _getPaymentMethodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return Icons.money;
      case PaymentMethod.bank:
        return Icons.account_balance;
      case PaymentMethod.card:
        return Icons.credit_card;
      case PaymentMethod.upi:
        return Icons.qr_code;
      case PaymentMethod.stripe:
        return Icons.credit_card;
      case PaymentMethod.paypal:
        return Icons.payment;
      case PaymentMethod.razorpay:
        return Icons.payment;
      default:
        return Icons.payment;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}

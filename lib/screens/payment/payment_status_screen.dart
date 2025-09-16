import 'package:flutter/material.dart';
import '../../services/payment_service.dart';

class PaymentStatusScreen extends StatefulWidget {
  final PaymentResult paymentResult;
  final Map<String, dynamic> invoice;
  final double amount;

  const PaymentStatusScreen({
    Key? key,
    required this.paymentResult,
    required this.invoice,
    required this.amount,
  }) : super(key: key);

  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends State<PaymentStatusScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    ));
    
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final isSuccess = widget.paymentResult.success;
    final statusColor = isSuccess ? Colors.green : Colors.red;
    final statusIcon = isSuccess ? Icons.check_circle : Icons.error;
    final statusTitle = isSuccess ? 'Payment Successful!' : 'Payment Failed';
    
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Payment Status'),
        backgroundColor: statusColor,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Status Icon with Animation
                  // AnimatedBuilder(
                  //   animation: _scaleAnimation,
                  //   builder: (context, child) {
                  //     return Transform.scale(
                  //       scale: _scaleAnimation.value,
                  //       child: Container(
                  //         width: 120,
                  //         height: 120,
                  //         decoration: BoxDecoration(
                  //           color: statusColor.withOpacity(0.1),
                  //           shape: BoxShape.circle,
                  //           border: Border.all(
                  //             color: statusColor,
                  //             width: 3,
                  //           ),
                  //         ),
                  //         child: Icon(
                  //           statusIcon,
                  //           size: 60,
                  //           color: statusColor,
                  //         ),
                  //       ),
                  //     );
                  //   },
                  // ),

                  const SizedBox(height: 32),

                  // Status Title
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      statusTitle,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Status Message
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      isSuccess
                        ? 'Your payment has been processed successfully.'
                        : widget.paymentResult.errorMessage ?? 'Payment processing failed.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Payment Details Card
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Details',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            _buildDetailRow('Invoice', widget.invoice['name'] ?? 'N/A'),
                            _buildDetailRow('Customer', widget.invoice['partner_id']?[1] ?? 'N/A'),
                            _buildDetailRow('Amount', '\$${widget.amount.toStringAsFixed(2)}'),
                            _buildDetailRow('Payment Method', widget.paymentResult.paymentMethod ?? 'N/A'),

                            if (widget.paymentResult.transactionId != null) ...[
                              const Divider(height: 24),
                              _buildDetailRow('Transaction ID', widget.paymentResult.transactionId!),
                            ],

                            if (widget.paymentResult.paymentDate != null) ...[
                              _buildDetailRow('Payment Date',
                                widget.paymentResult.paymentDate!.toLocal().toString().split(' ')[0]),
                            ],

                            if (!isSuccess && widget.paymentResult.errorCode != null) ...[
                              const Divider(height: 24),
                              _buildDetailRow('Error Code', widget.paymentResult.errorCode!),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (isSuccess) ...[
                    const SizedBox(height: 24),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.green.shade700,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Payment confirmation has been sent to your email. You can view the updated invoice status in your dashboard.',
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Action Buttons
            FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  if (!isSuccess) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.home),
                      label: const Text('Back to Dashboard'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.receipt),
                      label: const Text('View Invoice'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}

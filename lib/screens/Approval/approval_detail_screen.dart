import 'package:billingapp/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/approval_workflow.dart';
import '../../providers/approval_provider.dart';
import '../../providers/auth_provider.dart';

class ApprovalDetailScreen extends StatefulWidget {
  final ApprovalWorkflow workflow;

  const ApprovalDetailScreen({
    Key? key,
    required this.workflow,
  }) : super(key: key);

  @override
  State<ApprovalDetailScreen> createState() => _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends State<ApprovalDetailScreen> {
  late ApprovalWorkflow _workflow;

  @override
  void initState() {
    super.initState();
    _workflow = widget.workflow;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Approval Details'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_workflow.isPending && _canCurrentUserApprove())
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'approve') {
                  _showApprovalDialog(true);
                } else if (value == 'reject') {
                  _showApprovalDialog(false);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'approve',
                  child: Row(
                    children: [
                      Icon(Icons.check, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Approve'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'reject',
                  child: Row(
                    children: [
                      Icon(Icons.close, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Reject'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Consumer<ApprovalProvider>(
        builder: (context, approvalProvider, child) {
          // Update workflow from provider if available
          final updatedWorkflow = approvalProvider.getWorkflowById(_workflow.id);
          if (updatedWorkflow != null) {
            _workflow = updatedWorkflow;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Header
                _buildStatusHeader(),
                const SizedBox(height: 24),

                // Invoice Information
                _buildInvoiceInformation(),
                const SizedBox(height: 24),

                // Request Information
                _buildRequestInformation(),
                const SizedBox(height: 24),

                // Approval Steps
                _buildApprovalSteps(),
                const SizedBox(height: 24),

                // Action Buttons
                if (_workflow.isPending && _canCurrentUserApprove())
                  _buildActionButtons(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusHeader() {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (_workflow.status) {
      case ApprovalStatus.pending:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        statusText = 'Pending Approval';
        break;
      case ApprovalStatus.approved:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Approved';
        break;
      case ApprovalStatus.rejected:
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusText = 'Rejected';
        break;
      case ApprovalStatus.cancelled:
        statusColor = Colors.grey;
        statusIcon = Icons.block;
        statusText = 'Cancelled';
        break;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              statusIcon,
              size: 48,
              color: statusColor,
            ),
            const SizedBox(height: 12),
            Text(
              statusText,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 8),
            if (_workflow.isPending) ...[
              Text(
                'Progress: ${_workflow.progressPercentage.toInt()}%',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: _workflow.progressPercentage / 100,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ],
            if (_workflow.completedDate != null) ...[
              Text(
                'Completed on ${_formatDate(_workflow.completedDate!)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceInformation() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Invoice Information',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Invoice Number', _workflow.invoiceNumber),
            _buildInfoRow('Amount', '\$${_workflow.amount.toStringAsFixed(2)}'),
            _buildInfoRow('Invoice ID', _workflow.invoiceId.toString()),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestInformation() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Request Information',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Requested by', _workflow.requesterName),
            _buildInfoRow('Request Date', _formatDate(_workflow.requestDate)),
            if (_workflow.reason != null && _workflow.reason!.isNotEmpty)
              _buildInfoRow('Reason', _workflow.reason!),
            if (_workflow.notes != null && _workflow.notes!.isNotEmpty)
              _buildInfoRow('Notes', _workflow.notes!),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalSteps() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Approval Steps',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ..._workflow.steps.asMap().entries.map((entry) {
              final index = entry.key;
              final step = entry.value;
              final isLast = index == _workflow.steps.length - 1;
              
              return _buildStepItem(step, isLast);
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildStepItem(ApprovalStep step, bool isLast) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Step indicator
            Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: step.statusColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getStepIcon(step.status),
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 40,
                    color: Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 16),
            
            // Step content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        step.levelIcon,
                        size: 20,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        step.levelDisplayName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: step.statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: step.statusColor),
                        ),
                        child: Text(
                          step.status.toString().split('.').last.toUpperCase(),
                          style: TextStyle(
                            color: step.statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.approverName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  
                  if (step.actionDate != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Action taken on ${_formatDate(step.actionDate!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                  
                  if (step.comments != null && step.comments!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.comment,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              step.comments!,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  if (step.rejectionReason != null && step.rejectionReason!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 16,
                            color: Colors.red.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Rejection reason: ${step.rejectionReason!}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.red.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showApprovalDialog(false),
            icon: const Icon(Icons.close),
            label: const Text('Reject'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showApprovalDialog(true),
            icon: const Icon(Icons.check),
            label: const Text('Approve'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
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

  bool _canCurrentUserApprove() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?['uid'];
    
    if (currentUserId == null || !_workflow.isPending) return false;
    
    final currentStep = _workflow.currentStep;
    return currentStep != null && currentStep.approverId == currentUserId;
  }

  IconData _getStepIcon(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.pending:
        return Icons.schedule;
      case ApprovalStatus.approved:
        return Icons.check;
      case ApprovalStatus.rejected:
        return Icons.close;
      case ApprovalStatus.cancelled:
        return Icons.block;
    }
  }

  void _showApprovalDialog(bool isApproval) {
    final TextEditingController commentsController = TextEditingController();
    final TextEditingController rejectionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isApproval ? 'Approve Request' : 'Reject Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invoice: ${_workflow.invoiceNumber}'),
            Text('Amount: \$${_workflow.amount.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            if (!isApproval) ...[
              TextField(
                controller: rejectionController,
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason *',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: commentsController,
              decoration: const InputDecoration(
                labelText: 'Comments (Optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!isApproval && rejectionController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Rejection reason is required'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              Navigator.of(context).pop();
              
              final authProvider = Provider.of<AuthProvider>(context, listen: false);
              final approvalProvider = Provider.of<ApprovalProvider>(context, listen: false);
              final userId = authProvider.user!['uid'];
              
              bool success;
              if (isApproval) {
                success = await approvalProvider.approveStep(
                  workflowId: _workflow.id,
                  stepId: _workflow.currentStep!.id,
                  approverId: userId,
                  comments: commentsController.text.trim().isEmpty 
                      ? null : commentsController.text.trim(),
                );
              } else {
                success = await approvalProvider.rejectStep(
                  workflowId: _workflow.id,
                  stepId: _workflow.currentStep!.id,
                  approverId: userId,
                  rejectionReason: rejectionController.text.trim(),
                  comments: commentsController.text.trim().isEmpty 
                      ? null : commentsController.text.trim(),
                );
              }

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isApproval 
                        ? 'Request approved successfully' 
                        : 'Request rejected successfully'),
                    backgroundColor: isApproval ? Colors.green : Colors.orange,
                  ),
                );
                
                // Refresh the screen
                setState(() {});
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(approvalProvider.error ?? 'Action failed'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isApproval ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(isApproval ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

extension on UserModel? {
  operator [](String other) {}
}

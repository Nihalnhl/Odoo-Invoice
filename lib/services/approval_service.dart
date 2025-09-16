import '../models/approval_workflow.dart';
import 'odoo_api_service.dart';

class ApprovalService {
  final OdooApiService _apiService;
  
  // Default approval rules - in production these would come from backend configuration
  static final List<ApprovalRule> _defaultRules = [
    ApprovalRule(
      level: ApprovalLevel.manager,
      minAmount: 1000.0,
      maxAmount: 10000.0,
      approverIds: [1, 2], // Manager user IDs
    ),
    ApprovalRule(
      level: ApprovalLevel.director,
      minAmount: 10000.0,
      maxAmount: 50000.0,
      approverIds: [3, 4], // Director user IDs
    ),
    ApprovalRule(
      level: ApprovalLevel.ceo,
      minAmount: 50000.0,
      approverIds: [5], // CEO user ID
    ),
  ];

  ApprovalService(this._apiService);

  // Check if an Odoo model exists (to handle environments without the custom module)
  Future<bool> _modelExists(String model) async {
    try {
      final res = await _apiService.searchRead(
        'ir.model',
        [
          ['model', '=', model]
        ],
        ['id'],
        0,
        1,
      );
      return res.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // Get approval rules for an amount
  List<ApprovalRule> getApprovalRulesForAmount(double amount) {
    return _defaultRules.where((rule) => rule.appliesToAmount(amount)).toList()
      ..sort((a, b) => a.level.index.compareTo(b.level.index));
  }

  // Check if invoice needs approval
  bool requiresApproval(double amount) {
    return getApprovalRulesForAmount(amount).isNotEmpty;
  }

  // Create approval workflow
  Future<ApprovalWorkflow> createApprovalWorkflow({
    required int invoiceId,
    required String invoiceNumber,
    required double amount,
    required int requesterId,
    required String requesterName,
    String? reason,
  }) async {
    try {
      // Ensure custom models exist
      final hasWorkflow = await _modelExists('invoice.approval.workflow');
      final hasStep = await _modelExists('invoice.approval.step');
      if (!hasWorkflow || !hasStep) {
        throw Exception('Approval module is not installed on the server.');
      }

      final rules = getApprovalRulesForAmount(amount);
      if (rules.isEmpty) {
        throw Exception('No approval rules found for amount: \$${amount.toStringAsFixed(2)}');
      }

      // Create workflow record
      final workflowData = {
        'invoice_id': invoiceId,
        'invoice_number': invoiceNumber,
        'amount': amount,
        'requester_id': requesterId,
        'requester_name': requesterName,
        'request_date': DateTime.now().toIso8601String(),
        'reason': reason,
        'status': 'pending',
      };

      final workflowId = await _apiService.create('invoice.approval.workflow', workflowData);

      // Create approval steps based on rules
      final steps = <ApprovalStep>[];
      for (int i = 0; i < rules.length; i++) {
        final rule = rules[i];
        // For simplicity, assign to first approver in the list
        final approverId = rule.approverIds.first;
        final approverName = await _getApproverName(approverId);

        final stepData = {
          'workflow_id': workflowId,
          'level': rule.level.toString().split('.').last,
          'approver_id': approverId,
          'approver_name': approverName,
          'status': 'pending',
          'order': i + 1,
        };

        final stepId = await _apiService.create('invoice.approval.step', stepData);
        
        steps.add(ApprovalStep(
          id: stepId,
          workflowId: workflowId,
          level: rule.level,
          approverId: approverId,
          approverName: approverName,
          status: ApprovalStatus.pending,
          order: i + 1,
        ));
      }

      return ApprovalWorkflow(
        id: workflowId,
        invoiceId: invoiceId,
        invoiceNumber: invoiceNumber,
        amount: amount,
        requesterId: requesterId,
        requesterName: requesterName,
        requestDate: DateTime.now(),
        reason: reason,
        status: ApprovalStatus.pending,
        steps: steps,
      );
    } catch (e) {
      throw Exception('Failed to create approval workflow: $e');
    }
  }

  // Get approval workflows
  Future<List<ApprovalWorkflow>> getApprovalWorkflows({
    int? userId,
    ApprovalStatus? status,
    int offset = 0,
    int limit = 50,
  }) async {
    try {
      // If custom model is missing, return empty without erroring
      if (!await _modelExists('invoice.approval.workflow')) {
        return [];
      }

      final domain = <dynamic>[];
      
      if (userId != null) {
        domain.addAll([
          '|',
          ['requester_id', '=', userId],
          ['steps.approver_id', '=', userId],
        ]);
      }
      
      if (status != null) {
        domain.add(['status', '=', status.toString().split('.').last]);
      }

      final workflows = await _apiService.searchRead(
        'invoice.approval.workflow',
        domain,
        [
          'invoice_id', 'invoice_number', 'amount', 'requester_id', 'requester_name',
          'request_date', 'reason', 'status', 'completed_date', 'notes'
        ],
        offset,
        limit,
      );

      final result = <ApprovalWorkflow>[];
      for (final workflow in workflows) {
        final steps = await _getWorkflowSteps(workflow['id']);
        result.add(ApprovalWorkflow(
          id: workflow['id'],
          invoiceId: workflow['invoice_id'],
          invoiceNumber: workflow['invoice_number'] ?? '',
          amount: (workflow['amount'] ?? 0.0).toDouble(),
          requesterId: workflow['requester_id'],
          requesterName: workflow['requester_name'] ?? '',
          requestDate: DateTime.parse(workflow['request_date']),
          reason: workflow['reason'],
          status: ApprovalStatus.values.firstWhere(
            (e) => e.toString().split('.').last == workflow['status'],
            orElse: () => ApprovalStatus.pending,
          ),
          steps: steps,
          completedDate: workflow['completed_date'] != null 
              ? DateTime.parse(workflow['completed_date']) 
              : null,
          notes: workflow['notes'],
        ));
      }

      return result;
    } catch (e) {
      throw Exception('Failed to get approval workflows: $e');
    }
  }

  // Get pending approvals for user
  Future<List<ApprovalWorkflow>> getPendingApprovalsForUser(int userId) async {
    try {
      // If custom model is missing, return empty without erroring
      if (!await _modelExists('invoice.approval.workflow')) {
        return [];
      }

      // Get workflows where user is the current approver
      final workflows = await _apiService.searchRead(
        'invoice.approval.workflow',
        [['status', '=', 'pending']],
        [
          'invoice_id', 'invoice_number', 'amount', 'requester_id', 'requester_name',
          'request_date', 'reason', 'status', 'completed_date', 'notes'
        ],
      );

      final result = <ApprovalWorkflow>[];
      for (final workflow in workflows) {
        final steps = await _getWorkflowSteps(workflow['id']);
        final currentStep = steps.firstWhere(
          (step) => step.status == ApprovalStatus.pending,
          orElse: () => steps.isNotEmpty ? steps.last : ApprovalStep(
            id: 0,
            workflowId: workflow['id'],
            level: ApprovalLevel.manager,
            approverId: 0,
            approverName: '',
            status: ApprovalStatus.pending,
            order: 1,
          ),
        );

        if (currentStep.approverId == userId) {
          result.add(ApprovalWorkflow(
            id: workflow['id'],
            invoiceId: workflow['invoice_id'],
            invoiceNumber: workflow['invoice_number'] ?? '',
            amount: (workflow['amount'] ?? 0.0).toDouble(),
            requesterId: workflow['requester_id'],
            requesterName: workflow['requester_name'] ?? '',
            requestDate: DateTime.parse(workflow['request_date']),
            reason: workflow['reason'],
            status: ApprovalStatus.values.firstWhere(
              (e) => e.toString().split('.').last == workflow['status'],
              orElse: () => ApprovalStatus.pending,
            ),
            steps: steps,
            completedDate: workflow['completed_date'] != null 
                ? DateTime.parse(workflow['completed_date']) 
                : null,
            notes: workflow['notes'],
          ));
        }
      }

      return result;
    } catch (e) {
      throw Exception('Failed to get pending approvals: $e');
    }
  }

  // Approve step
  Future<bool> approveStep({
    required int workflowId,
    required int stepId,
    required int approverId,
    String? comments,
  }) async {
    try {
      // Ensure approval models exist
      if (!await _modelExists('invoice.approval.step') || !await _modelExists('invoice.approval.workflow')) {
        throw Exception('Approval module is not installed on the server.');
      }
      // Update step status
      await _apiService.write('invoice.approval.step', [stepId], {
        'status': 'approved',
        'action_date': DateTime.now().toIso8601String(),
        'comments': comments,
      });

      // Check if all steps are approved
      final steps = await _getWorkflowSteps(workflowId);
      final allApproved = steps.every((step) => step.status == ApprovalStatus.approved);

      if (allApproved) {
        // Mark workflow as approved
        await _apiService.write('invoice.approval.workflow', [workflowId], {
          'status': 'approved',
          'completed_date': DateTime.now().toIso8601String(),
        });

        // Auto-confirm the invoice (ensure we use the invoice_id, not the workflow id)
        final workflowRec = await _apiService.read(
          'invoice.approval.workflow',
          [workflowId],
          ['invoice_id'],
        );
        if (workflowRec.isNotEmpty && workflowRec.first['invoice_id'] != null) {
          final int invoiceId = workflowRec.first['invoice_id'];
          await _apiService.confirmInvoice(invoiceId);
        }
      }

      return true;
    } catch (e) {
      throw Exception('Failed to approve step: $e');
    }
  }

  // Reject step
  Future<bool> rejectStep({
    required int workflowId,
    required int stepId,
    required int approverId,
    required String rejectionReason,
    String? comments,
  }) async {
    try {
      // Ensure approval models exist
      if (!await _modelExists('invoice.approval.step') || !await _modelExists('invoice.approval.workflow')) {
        throw Exception('Approval module is not installed on the server.');
      }
      // Update step status
      await _apiService.write('invoice.approval.step', [stepId], {
        'status': 'rejected',
        'action_date': DateTime.now().toIso8601String(),
        'rejection_reason': rejectionReason,
        'comments': comments,
      });

      // Mark workflow as rejected
      await _apiService.write('invoice.approval.workflow', [workflowId], {
        'status': 'rejected',
        'completed_date': DateTime.now().toIso8601String(),
        'notes': rejectionReason,
      });

      return true;
    } catch (e) {
      throw Exception('Failed to reject step: $e');
    }
  }

  // Cancel workflow
  Future<bool> cancelWorkflow(int workflowId, String reason) async {
    try {
      if (!await _modelExists('invoice.approval.workflow')) {
        throw Exception('Approval module is not installed on the server.');
      }
      await _apiService.write('invoice.approval.workflow', [workflowId], {
        'status': 'cancelled',
        'completed_date': DateTime.now().toIso8601String(),
        'notes': reason,
      });

      return true;
    } catch (e) {
      throw Exception('Failed to cancel workflow: $e');
    }
  }

  // Helper methods
  Future<List<ApprovalStep>> _getWorkflowSteps(int workflowId) async {
    // If step model is missing, return no steps
    if (!await _modelExists('invoice.approval.step')) {
      return [];
    }
    final steps = await _apiService.searchRead(
      'invoice.approval.step',
      [['workflow_id', '=', workflowId]],
      [
        'workflow_id', 'level', 'approver_id', 'approver_name', 'status',
        'order', 'action_date', 'comments', 'rejection_reason'
      ],
    );

    return steps.map((step) => ApprovalStep.fromJson(step)).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  Future<String> _getApproverName(int approverId) async {
    try {
      final users = await _apiService.read('res.users', [approverId], ['name']);
      return users.isNotEmpty ? users.first['name'] ?? 'Unknown' : 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }

  // Get approval statistics
  Future<Map<String, dynamic>> getApprovalStatistics(int userId) async {
    try {
      final allWorkflows = await getApprovalWorkflows(userId: userId);
      final pendingApprovals = await getPendingApprovalsForUser(userId);
      
      final myRequests = allWorkflows.where((w) => w.requesterId == userId).length;
      final approvedByMe = allWorkflows
          .where((w) => w.steps.any((s) => s.approverId == userId && s.isApproved))
          .length;
      
      return {
        'total_requests': myRequests,
        'pending_approvals': pendingApprovals.length,
        'approved_by_me': approvedByMe,
        'average_approval_time': _calculateAverageApprovalTime(allWorkflows),
      };
    } catch (e) {
      return {
        'total_requests': 0,
        'pending_approvals': 0,
        'approved_by_me': 0,
        'average_approval_time': 0.0,
      };
    }
  }

  double _calculateAverageApprovalTime(List<ApprovalWorkflow> workflows) {
    final completedWorkflows = workflows.where((w) => w.isCompleted).toList();
    if (completedWorkflows.isEmpty) return 0.0;

    double totalHours = 0.0;
    for (final workflow in completedWorkflows) {
      if (workflow.completedDate != null) {
        final duration = workflow.completedDate!.difference(workflow.requestDate);
        totalHours += duration.inHours.toDouble();
      }
    }

    return totalHours / completedWorkflows.length;
  }
}

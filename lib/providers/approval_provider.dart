import 'package:flutter/material.dart';
import '../models/approval_workflow.dart';
import '../services/approval_service.dart';
import '../services/odoo_api_service.dart';

class ApprovalProvider with ChangeNotifier {
  final ApprovalService _approvalService;
  
  List<ApprovalWorkflow> _workflows = [];
  List<ApprovalWorkflow> _pendingApprovals = [];
  Map<String, dynamic> _statistics = {};
  bool _isLoading = false;
  String? _error;

  ApprovalProvider(OdooApiService apiService) 
      : _approvalService = ApprovalService(apiService);

  // Getters
  List<ApprovalWorkflow> get workflows => _workflows;
  List<ApprovalWorkflow> get pendingApprovals => _pendingApprovals;
  Map<String, dynamic> get statistics => _statistics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Check if invoice requires approval
  bool requiresApproval(double amount) {
    return _approvalService.requiresApproval(amount);
  }

  // Get approval rules for amount
  List<ApprovalRule> getApprovalRulesForAmount(double amount) {
    return _approvalService.getApprovalRulesForAmount(amount);
  }

  // Create approval workflow
  Future<bool> createApprovalWorkflow({
    required int invoiceId,
    required String invoiceNumber,
    required double amount,
    required int requesterId,
    required String requesterName,
    String? reason,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final workflow = await _approvalService.createApprovalWorkflow(
        invoiceId: invoiceId,
        invoiceNumber: invoiceNumber,
        amount: amount,
        requesterId: requesterId,
        requesterName: requesterName,
        reason: reason,
      );

      // Add to workflows list
      _workflows.insert(0, workflow);
      
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Load approval workflows
  Future<void> loadApprovalWorkflows({
    int? userId,
    ApprovalStatus? status,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      _workflows = await _approvalService.getApprovalWorkflows(
        userId: userId,
        status: status,
      );
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // Load pending approvals for user
  Future<void> loadPendingApprovals(int userId) async {
    _setLoading(true);
    _setError(null);

    try {
      _pendingApprovals = await _approvalService.getPendingApprovalsForUser(userId);
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // Load approval statistics
  Future<void> loadApprovalStatistics(int userId) async {
    try {
      _statistics = await _approvalService.getApprovalStatistics(userId);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    }
  }

  // Approve step
  Future<bool> approveStep({
    required int workflowId,
    required int stepId,
    required int approverId,
    String? comments,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _approvalService.approveStep(
        workflowId: workflowId,
        stepId: stepId,
        approverId: approverId,
        comments: comments,
      );

      if (success) {
        // Update local workflow
        _updateWorkflowLocally(workflowId, stepId, ApprovalStatus.approved, comments: comments);
        
        // Refresh pending approvals
        await loadPendingApprovals(approverId);
      }

      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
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
    _setLoading(true);
    _setError(null);

    try {
      final success = await _approvalService.rejectStep(
        workflowId: workflowId,
        stepId: stepId,
        approverId: approverId,
        rejectionReason: rejectionReason,
        comments: comments,
      );

      if (success) {
        // Update local workflow
        _updateWorkflowLocally(workflowId, stepId, ApprovalStatus.rejected, 
            rejectionReason: rejectionReason, comments: comments);
        
        // Refresh pending approvals
        await loadPendingApprovals(approverId);
      }

      _setLoading(false);
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Cancel workflow
  Future<bool> cancelWorkflow(int workflowId, String reason) async {
    _setLoading(true);
    _setError(null);

    try {
      final success = await _approvalService.cancelWorkflow(workflowId, reason);

      if (success) {
        // Update local workflow
        final workflowIndex = _workflows.indexWhere((w) => w.id == workflowId);
        if (workflowIndex != -1) {
          final workflow = _workflows[workflowIndex];
          _workflows[workflowIndex] = ApprovalWorkflow(
            id: workflow.id,
            invoiceId: workflow.invoiceId,
            invoiceNumber: workflow.invoiceNumber,
            amount: workflow.amount,
            requesterId: workflow.requesterId,
            requesterName: workflow.requesterName,
            requestDate: workflow.requestDate,
            reason: workflow.reason,
            status: ApprovalStatus.cancelled,
            steps: workflow.steps,
            completedDate: DateTime.now(),
            notes: reason,
          );
        }

        // Remove from pending approvals
        _pendingApprovals.removeWhere((w) => w.id == workflowId);
      }

      _setLoading(false);
      notifyListeners();
      return success;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Helper method to update workflow locally
  void _updateWorkflowLocally(
    int workflowId, 
    int stepId, 
    ApprovalStatus status, {
    String? rejectionReason,
    String? comments,
  }) {
    // Update in workflows list
    final workflowIndex = _workflows.indexWhere((w) => w.id == workflowId);
    if (workflowIndex != -1) {
      final workflow = _workflows[workflowIndex];
      final updatedSteps = workflow.steps.map((step) {
        if (step.id == stepId) {
          return ApprovalStep(
            id: step.id,
            workflowId: step.workflowId,
            level: step.level,
            approverId: step.approverId,
            approverName: step.approverName,
            status: status,
            order: step.order,
            actionDate: DateTime.now(),
            comments: comments,
            rejectionReason: rejectionReason,
          );
        }
        return step;
      }).toList();

      // Determine workflow status
      ApprovalStatus workflowStatus = workflow.status;
      DateTime? completedDate;
      
      if (status == ApprovalStatus.rejected) {
        workflowStatus = ApprovalStatus.rejected;
        completedDate = DateTime.now();
      } else if (status == ApprovalStatus.approved) {
        final allApproved = updatedSteps.every((s) => s.status == ApprovalStatus.approved);
        if (allApproved) {
          workflowStatus = ApprovalStatus.approved;
          completedDate = DateTime.now();
        }
      }

      _workflows[workflowIndex] = ApprovalWorkflow(
        id: workflow.id,
        invoiceId: workflow.invoiceId,
        invoiceNumber: workflow.invoiceNumber,
        amount: workflow.amount,
        requesterId: workflow.requesterId,
        requesterName: workflow.requesterName,
        requestDate: workflow.requestDate,
        reason: workflow.reason,
        status: workflowStatus,
        steps: updatedSteps,
        completedDate: completedDate ?? workflow.completedDate,
        notes: workflow.notes,
      );
    }

    // Update in pending approvals
    final pendingIndex = _pendingApprovals.indexWhere((w) => w.id == workflowId);
    if (pendingIndex != -1) {
      if (status == ApprovalStatus.rejected || status == ApprovalStatus.approved) {
        // Check if there are more pending steps for this user
        final workflow = _pendingApprovals[pendingIndex];
        final hasMorePendingSteps = workflow.steps.any((step) => 
          step.status == ApprovalStatus.pending && step.id != stepId);
        
        if (!hasMorePendingSteps) {
          _pendingApprovals.removeAt(pendingIndex);
        }
      }
    }

    notifyListeners();
  }

  // Get workflow by ID
  ApprovalWorkflow? getWorkflowById(int workflowId) {
    try {
      return _workflows.firstWhere((w) => w.id == workflowId);
    } catch (e) {
      return null;
    }
  }

  // Get workflows by status
  List<ApprovalWorkflow> getWorkflowsByStatus(ApprovalStatus status) {
    return _workflows.where((w) => w.status == status).toList();
  }

  // Get workflows by invoice ID
  List<ApprovalWorkflow> getWorkflowsByInvoiceId(int invoiceId) {
    return _workflows.where((w) => w.invoiceId == invoiceId).toList();
  }

  // Clear data
  void clearData() {
    _workflows.clear();
    _pendingApprovals.clear();
    _statistics.clear();
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}

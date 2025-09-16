import 'package:flutter/material.dart';

enum ApprovalStatus {
  pending,
  approved,
  rejected,
  cancelled,
}

enum ApprovalLevel {
  manager,
  director,
  ceo,
}

class ApprovalWorkflow {
  final int id;
  final int invoiceId;
  final String invoiceNumber;
  final double amount;
  final int requesterId;
  final String requesterName;
  final DateTime requestDate;
  final String? reason;
  final ApprovalStatus status;
  final List<ApprovalStep> steps;
  final DateTime? completedDate;
  final String? notes;

  ApprovalWorkflow({
    required this.id,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.amount,
    required this.requesterId,
    required this.requesterName,
    required this.requestDate,
    this.reason,
    required this.status,
    required this.steps,
    this.completedDate,
    this.notes,
  });

  factory ApprovalWorkflow.fromJson(Map<String, dynamic> json) {
    return ApprovalWorkflow(
      id: json['id'],
      invoiceId: json['invoice_id'],
      invoiceNumber: json['invoice_number'] ?? '',
      amount: (json['amount'] ?? 0.0).toDouble(),
      requesterId: json['requester_id'],
      requesterName: json['requester_name'] ?? '',
      requestDate: DateTime.parse(json['request_date']),
      reason: json['reason'],
      status: ApprovalStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => ApprovalStatus.pending,
      ),
      steps: (json['steps'] as List?)
          ?.map((step) => ApprovalStep.fromJson(step))
          .toList() ?? [],
      completedDate: json['completed_date'] != null 
          ? DateTime.parse(json['completed_date'])
          : null,
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'invoice_number': invoiceNumber,
      'amount': amount,
      'requester_id': requesterId,
      'requester_name': requesterName,
      'request_date': requestDate.toIso8601String(),
      'reason': reason,
      'status': status.toString().split('.').last,
      'steps': steps.map((step) => step.toJson()).toList(),
      'completed_date': completedDate?.toIso8601String(),
      'notes': notes,
    };
  }

  bool get isCompleted => status == ApprovalStatus.approved || 
                         status == ApprovalStatus.rejected || 
                         status == ApprovalStatus.cancelled;

  bool get isPending => status == ApprovalStatus.pending;

  ApprovalStep? get currentStep => steps.firstWhere(
    (step) => step.status == ApprovalStatus.pending,
    orElse: () => steps.isNotEmpty ? steps.last : ApprovalStep(
      id: 0,
      workflowId: id,
      level: ApprovalLevel.manager,
      approverId: 0,
      approverName: '',
      status: ApprovalStatus.pending,
      order: 1,
    ),
  );

  double get progressPercentage {
    if (steps.isEmpty) return 0.0;
    final completedSteps = steps.where((step) => 
      step.status == ApprovalStatus.approved).length;
    return (completedSteps / steps.length) * 100;
  }
}

class ApprovalStep {
  final int id;
  final int workflowId;
  final ApprovalLevel level;
  final int approverId;
  final String approverName;
  final ApprovalStatus status;
  final int order;
  final DateTime? actionDate;
  final String? comments;
  final String? rejectionReason;

  ApprovalStep({
    required this.id,
    required this.workflowId,
    required this.level,
    required this.approverId,
    required this.approverName,
    required this.status,
    required this.order,
    this.actionDate,
    this.comments,
    this.rejectionReason,
  });

  factory ApprovalStep.fromJson(Map<String, dynamic> json) {
    return ApprovalStep(
      id: json['id'],
      workflowId: json['workflow_id'],
      level: ApprovalLevel.values.firstWhere(
        (e) => e.toString().split('.').last == json['level'],
        orElse: () => ApprovalLevel.manager,
      ),
      approverId: json['approver_id'],
      approverName: json['approver_name'] ?? '',
      status: ApprovalStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => ApprovalStatus.pending,
      ),
      order: json['order'] ?? 1,
      actionDate: json['action_date'] != null 
          ? DateTime.parse(json['action_date']) 
          : null,
      comments: json['comments'],
      rejectionReason: json['rejection_reason'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workflow_id': workflowId,
      'level': level.toString().split('.').last,
      'approver_id': approverId,
      'approver_name': approverName,
      'status': status.toString().split('.').last,
      'order': order,
      'action_date': actionDate?.toIso8601String(),
      'comments': comments,
      'rejection_reason': rejectionReason,
    };
  }

  bool get isPending => status == ApprovalStatus.pending;
  bool get isApproved => status == ApprovalStatus.approved;
  bool get isRejected => status == ApprovalStatus.rejected;

  String get levelDisplayName {
    switch (level) {
      case ApprovalLevel.manager:
        return 'Manager';
      case ApprovalLevel.director:
        return 'Director';
      case ApprovalLevel.ceo:
        return 'CEO';
    }
  }

  IconData get levelIcon {
    switch (level) {
      case ApprovalLevel.manager:
        return Icons.supervisor_account;
      case ApprovalLevel.director:
        return Icons.business_center;
      case ApprovalLevel.ceo:
        return Icons.account_balance;
    }
  }

  Color get statusColor {
    switch (status) {
      case ApprovalStatus.pending:
        return Colors.orange;
      case ApprovalStatus.approved:
        return Colors.green;
      case ApprovalStatus.rejected:
        return Colors.red;
      case ApprovalStatus.cancelled:
        return Colors.grey;
    }
  }
}

class ApprovalRule {
  final ApprovalLevel level;
  final double minAmount;
  final double? maxAmount;
  final List<int> approverIds;
  final bool isRequired;

  ApprovalRule({
    required this.level,
    required this.minAmount,
    this.maxAmount,
    required this.approverIds,
    this.isRequired = true,
  });

  bool appliesToAmount(double amount) {
    if (amount < minAmount) return false;
    if (maxAmount != null && amount > maxAmount!) return false;
    return true;
  }
}

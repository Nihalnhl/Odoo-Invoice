import 'package:flutter/material.dart';
import '../../models/approval_workflow.dart';
import '../../widgets/search_text_field.dart';
import 'approval_detail_screen.dart';

class ApprovalListScreen extends StatefulWidget {
  final String title;
  final List<ApprovalWorkflow> workflows;
  final bool showActions;

  const ApprovalListScreen({
    Key? key,
    required this.title,
    required this.workflows,
    this.showActions = false,
  }) : super(key: key);

  @override
  State<ApprovalListScreen> createState() => _ApprovalListScreenState();
}

class _ApprovalListScreenState extends State<ApprovalListScreen> {
  String _searchQuery = '';
  ApprovalStatus? _filterStatus;
  final TextEditingController _searchController = TextEditingController();

  List<ApprovalWorkflow> get filteredWorkflows {
    var filtered = widget.workflows.where((workflow) {
      final matchesSearch = _searchQuery.isEmpty ||
          workflow.invoiceNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          workflow.requesterName.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesStatus = _filterStatus == null || workflow.status == _filterStatus;
      
      return matchesSearch && matchesStatus;
    }).toList();

    // Sort by request date (newest first)
    filtered.sort((a, b) => b.requestDate.compareTo(a.requestDate));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                SearchTextField(
                  controller: _searchController,
                  hintText: 'Search by invoice number or requester...',
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  onClear: () {
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                ),
                const SizedBox(height: 12),
                
                // Status Filter
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', null),
                      const SizedBox(width: 8),
                      _buildFilterChip('Pending', ApprovalStatus.pending),
                      const SizedBox(width: 8),
                      _buildFilterChip('Approved', ApprovalStatus.approved),
                      const SizedBox(width: 8),
                      _buildFilterChip('Rejected', ApprovalStatus.rejected),
                      const SizedBox(width: 8),
                      _buildFilterChip('Cancelled', ApprovalStatus.cancelled),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: filteredWorkflows.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredWorkflows.length,
              itemBuilder: (context, index) {
                final workflow = filteredWorkflows[index];
                return _buildWorkflowCard(workflow);
              },
            ),
    );
  }

  Widget _buildFilterChip(String label, ApprovalStatus? status) {
    final isSelected = _filterStatus == status;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterStatus = selected ? status : null;
        });
      },
      backgroundColor: Colors.white,
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      checkmarkColor: Theme.of(context).primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? Theme.of(context).primaryColor : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'No workflows found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _filterStatus != null
                ? 'Try adjusting your search or filters'
                : 'Workflows will appear here when created',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildWorkflowCard(ApprovalWorkflow workflow) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ApprovalDetailScreen(workflow: workflow),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workflow.invoiceNumber,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Requested by ${workflow.requesterName}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(workflow.status),
                ],
              ),
              const SizedBox(height: 12),
              
              // Amount and Date Row
              Row(
                children: [
                  Icon(
                    Icons.attach_money,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '\$${workflow.amount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(workflow.requestDate),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              
              if (workflow.reason != null && workflow.reason!.isNotEmpty) ...[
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
                        Icons.info_outline,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          workflow.reason!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 12),
              
              // Progress Section
              if (workflow.isPending) ...[
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: workflow.progressPercentage / 100,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${workflow.progressPercentage.toInt()}%',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              
              // Current Step
              Row(
                children: [
                  Icon(
                    workflow.currentStep?.levelIcon ?? Icons.person,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    workflow.isPending
                        ? 'Waiting for ${workflow.currentStep?.levelDisplayName ?? 'approval'}'
                        : 'Completed',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  if (workflow.steps.isNotEmpty)
                    Text(
                      '${workflow.steps.where((s) => s.isApproved).length}/${workflow.steps.length} approved',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(ApprovalStatus status) {
    Color color;
    IconData icon;
    
    switch (status) {
      case ApprovalStatus.pending:
        color = Colors.orange;
        icon = Icons.pending;
        break;
      case ApprovalStatus.approved:
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case ApprovalStatus.rejected:
        color = Colors.red;
        icon = Icons.cancel;
        break;
      case ApprovalStatus.cancelled:
        color = Colors.grey;
        icon = Icons.block;
        break;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            status.toString().split('.').last.toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

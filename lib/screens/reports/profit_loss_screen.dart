import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/reporting_provider.dart';
import '../../theme/app_theme.dart';

class ProfitLossScreen extends StatefulWidget {
  const ProfitLossScreen({Key? key}) : super(key: key);

  @override
  State<ProfitLossScreen> createState() => _ProfitLossScreenState();
}

class _ProfitLossScreenState extends State<ProfitLossScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportingProvider>(context, listen: false).loadProfitLossData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit & Loss Statement'),
        backgroundColor: AppTheme.success,
        foregroundColor: AppTheme.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareReport(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<ReportingProvider>(context, listen: false).loadProfitLossData();
            },
          ),
        ],
      ),
      body: Consumer<ReportingProvider>(
        builder: (context, reportingProvider, child) {
          if (reportingProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.success),
            );
          }

          if (reportingProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.error),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading P&L data',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reportingProvider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMedium),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => reportingProvider.loadProfitLossData(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final data = reportingProvider.profitLossData;
          if (data == null) {
            return const Center(
              child: Text('No P&L data available'),
            );
          }

          return RefreshIndicator(
            color: AppTheme.success,
            onRefresh: () => reportingProvider.loadProfitLossData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with period
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.success,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.success.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profit & Loss Statement',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Period: ${reportingProvider.dateRangeString}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Total Revenue',
                          reportingProvider.formatCurrency(data['total_revenue'] ?? 0),
                          Icons.trending_up,
                          AppTheme.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          'Total Expenses',
                          reportingProvider.formatCurrency(data['total_expenses'] ?? 0),
                          Icons.trending_down,
                          AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Gross Profit',
                          reportingProvider.formatCurrency(data['gross_profit'] ?? 0),
                          Icons.account_balance_wallet,
                          data['gross_profit'] >= 0 ? AppTheme.success : AppTheme.error,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          'Profit Margin',
                          reportingProvider.formatPercentage(data['profit_margin'] ?? 0),
                          Icons.percent,
                          data['profit_margin'] >= 0 ? AppTheme.success : AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Revenue Breakdown
                  if (data['revenue_by_category'] != null && 
                      (data['revenue_by_category'] as Map).isNotEmpty) ...[
                    Text(
                      'Revenue by Category',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryBreakdown(
                      data['revenue_by_category'] as Map<String, dynamic>,
                      AppTheme.success,
                      reportingProvider,
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Expenses Breakdown
                  if (data['expenses_by_category'] != null && 
                      (data['expenses_by_category'] as Map).isNotEmpty) ...[
                    Text(
                      'Expenses by Category',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryBreakdown(
                      data['expenses_by_category'] as Map<String, dynamic>,
                      AppTheme.error,
                      reportingProvider,
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Recent Transactions
                  Text(
                    'Recent Revenue Transactions',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTransactionsList(
                    data['revenue_invoices'] as List<Map<String, dynamic>>? ?? [],
                    AppTheme.success,
                    reportingProvider,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: AppTheme.textMedium,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(
    Map<String, dynamic> categories,
    Color color,
    ReportingProvider provider,
  ) {
    final sortedEntries = categories.entries.toList()
      ..sort((a, b) => (b.value as double).compareTo(a.value as double));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.vivaMagenta.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: sortedEntries.take(5).map((entry) {
          final percentage = categories.values.fold<double>(0, (sum, value) => sum + (value as double)) > 0
              ? (entry.value as double) / categories.values.fold<double>(0, (sum, value) => sum + (value as double)) * 100
              : 0.0;
          
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    provider.formatCurrency(entry.value as double),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: AppTheme.textMedium,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransactionsList(
    List<Map<String, dynamic>> transactions,
    Color color,
    ReportingProvider provider,
  ) {
    if (transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.offWhite,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No transactions found',
            style: TextStyle(color: AppTheme.textMedium),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.vivaMagenta.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: transactions.take(10).map((transaction) {
          final partnerId = transaction['partner_id'];
          final customerName = partnerId != null && partnerId is List && partnerId.isNotEmpty
              ? partnerId[1]
              : 'Unknown Customer';
          
          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.receipt, color: color, size: 20),
            ),
            title: Text(
              transaction['name'] ?? 'Invoice',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(customerName),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  provider.formatCurrency(transaction['amount_total_signed'] ?? 0),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  transaction['invoice_date'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMedium,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  void _shareReport(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report sharing feature coming soon!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }
}

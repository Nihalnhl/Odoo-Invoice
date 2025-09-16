import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/reporting_provider.dart';
import '../../theme/app_theme.dart';

class CashFlowScreen extends StatefulWidget {
  const CashFlowScreen({Key? key}) : super(key: key);

  @override
  State<CashFlowScreen> createState() => _CashFlowScreenState();
}

class _CashFlowScreenState extends State<CashFlowScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportingProvider>(context, listen: false).loadCashFlowData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cash Flow Analysis'),
        backgroundColor: AppTheme.warning,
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
              Provider.of<ReportingProvider>(context, listen: false).loadCashFlowData();
            },
          ),
        ],
      ),
      body: Consumer<ReportingProvider>(
        builder: (context, reportingProvider, child) {
          if (reportingProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.warning),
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
                    'Error loading Cash Flow data',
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
                    onPressed: () => reportingProvider.loadCashFlowData(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final data = reportingProvider.cashFlowData;
          if (data == null) {
            return const Center(
              child: Text('No Cash Flow data available'),
            );
          }

          return RefreshIndicator(
            color: AppTheme.warning,
            onRefresh: () => reportingProvider.loadCashFlowData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.warning,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.warning.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Cash Flow Analysis',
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
                          'Cash Inflows',
                          reportingProvider.formatCurrency(data['total_inflows'] ?? 0),
                          Icons.arrow_downward,
                          AppTheme.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          'Cash Outflows',
                          reportingProvider.formatCurrency(data['total_outflows'] ?? 0),
                          Icons.arrow_upward,
                          AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryCard(
                    'Net Cash Flow',
                    reportingProvider.formatCurrency(data['net_cash_flow'] ?? 0),
                    Icons.water_drop,
                    data['net_cash_flow'] >= 0 ? AppTheme.success : AppTheme.error,
                  ),
                  const SizedBox(height: 32),

                  // Monthly Breakdown
                  if (data['monthly_breakdown'] != null &&
                      (data['monthly_breakdown'] as Map).isNotEmpty) ...[
                    Text(
                      'Monthly Cash Flow',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildMonthlyBreakdown(
                      data['monthly_breakdown'] as Map<String, Map<String, double>>,
                      reportingProvider,
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Cash Inflows
                  Text(
                    'Cash Inflows',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTransactionsList(
                    data['inflow_transactions'] as List<Map<String, dynamic>>? ?? [],
                    AppTheme.success,
                    reportingProvider,
                    'inflow',
                  ),
                  const SizedBox(height: 32),

                  // Cash Outflows
                  Text(
                    'Cash Outflows',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTransactionsList(
                    data['outflow_transactions'] as List<Map<String, dynamic>>? ?? [],
                    AppTheme.error,
                    reportingProvider,
                    'outflow',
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

  Widget _buildMonthlyBreakdown(
    Map<String, Map<String, double>> monthlyData,
    ReportingProvider provider,
  ) {
    final sortedMonths = monthlyData.keys.toList()..sort();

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
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  'Month',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Inflows',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.success,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Outflows',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.error,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Net',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
          ...sortedMonths.map((month) {
            final monthData = monthlyData[month]!;
            final inflows = monthData['inflows'] ?? 0;
            final outflows = monthData['outflows'] ?? 0;
            final net = inflows - outflows;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      month,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      provider.formatCurrency(inflows),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.success,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      provider.formatCurrency(outflows),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      provider.formatCurrency(net),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: net >= 0 ? AppTheme.success : AppTheme.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTransactionsList(
    List<Map<String, dynamic>> transactions,
    Color color,
    ReportingProvider provider,
    String type,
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
            'No ${type} transactions found',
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
          final partnerName = partnerId != null && partnerId is List && partnerId.isNotEmpty
              ? partnerId[1]
              : 'Unknown Partner';
          
          final amount = transaction['amount'] ?? 0.0;
          final date = transaction['date'] ?? '';
          final reference = transaction['communication'] ?? 
                           transaction['payment_ref'] ?? 
                           'Payment';

          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                type == 'inflow' ? Icons.arrow_downward : Icons.arrow_upward,
                color: color,
                size: 20,
              ),
            ),
            title: Text(
              reference,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(partnerName),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  provider.formatCurrency(amount.toDouble()),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  date,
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
        content: Text('Cash Flow report sharing feature coming soon!'),
        backgroundColor: AppTheme.warning,
      ),
    );
  }
}

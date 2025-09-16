import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/reporting_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shimmer_loading.dart';
import 'profit_loss_screen.dart';
import 'balance_sheet_screen.dart';
import 'cash_flow_screen.dart';
import 'customer_profitability_screen.dart';
import 'product_performance_screen.dart';
import 'tax_reports_screen.dart';

class ReportsDashboardScreen extends StatefulWidget {
  const ReportsDashboardScreen({Key? key}) : super(key: key);

  @override
  State<ReportsDashboardScreen> createState() => _ReportsDashboardScreenState();
}

class _ReportsDashboardScreenState extends State<ReportsDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportingProvider>(context, listen: false).loadAllReportsData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reports & Analytics',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),

        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.date_range, size: 20),
              ),
              tooltip: 'Select Date Range',
              onPressed: () => _showDateRangePicker(context),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.refresh, size: 20),
              ),
              tooltip: 'Refresh Data',
              onPressed: () {
                Provider.of<ReportingProvider>(context, listen: false).refreshAllData();
              },
            ),
          ),
        ],
      ),
      body: Consumer<ReportingProvider>(
        builder: (context, reportingProvider, child) {
          if (reportingProvider.isLoading) {
            return const ReportsShimmerLoading();
          }

          if (reportingProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppTheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading reports',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      reportingProvider.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textMedium,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => reportingProvider.refreshAllData(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.vivaMagenta,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppTheme.vivaMagenta,
            onRefresh: () => reportingProvider.refreshAllData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date Range Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.vivaMagenta,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.vivaMagenta.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Business Analytics',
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

                  // Key Metrics Overview
                  Text(
                    'Key Metrics Overview',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildMetricsGrid(reportingProvider),
                  const SizedBox(height: 32),

                  // Reports Grid
                  Text(
                    'Detailed Reports',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildReportsGrid(context),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetricsGrid(ReportingProvider provider) {
    final stats = provider.summaryStats;
    
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: [
        _buildMetricCard(
          'Total Revenue',
          provider.formatCurrency(stats['total_revenue'] ?? 0),
          Icons.trending_up,
          AppTheme.success,
          stats['profit_margin'] > 0 ? '+${provider.formatPercentage(stats['profit_margin'])}' : null,
        ),
        _buildMetricCard(
          'Gross Profit',
          provider.formatCurrency(stats['gross_profit'] ?? 0),
          Icons.account_balance_wallet,
          AppTheme.vivaMagenta,
          null,
        ),
        _buildMetricCard(
          'Cash Flow',
          provider.formatCurrency(stats['net_cash_flow'] ?? 0),
          Icons.water_drop,
          stats['net_cash_flow'] >= 0 ? AppTheme.success : AppTheme.error,
          stats['net_cash_flow'] >= 0 ? 'Positive' : 'Negative',
        ),
        _buildMetricCard(
          'Total Assets',
          provider.formatCurrency(stats['total_assets'] ?? 0),
          Icons.business,
          AppTheme.warning,
          null,
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, String? subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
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
              if (subtitle != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    subtitle,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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

  Widget _buildReportsGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        _buildReportCard(
          context,
          'Profit & Loss',
          'Income statement analysis',
          Icons.trending_up,
          AppTheme.success,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProfitLossScreen()),
          ),
        ),
        _buildReportCard(
          context,
          'Balance Sheet',
          'Assets & liabilities',
          Icons.balance,
          AppTheme.vivaMagenta,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const BalanceSheetScreen()),
          ),
        ),
        _buildReportCard(
          context,
          'Cash Flow',
          'Cash movement analysis',
          Icons.water_drop,
          AppTheme.warning,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CashFlowScreen()),
          ),
        ),
        _buildReportCard(
          context,
          'Customer Analysis',
          'Profitability by customer',
          Icons.people,
          AppTheme.error,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CustomerProfitabilityScreen()),
          ),
        ),
        _buildReportCard(
          context,
          'Product Performance',
          'Sales by product',
          Icons.inventory_2,
          AppTheme.vivaMagenta,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProductPerformanceScreen()),
          ),
        ),
        _buildReportCard(
          context,
          'Tax Reports',
          'Tax summary & analysis',
          Icons.calculate,
          AppTheme.textDark,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TaxReportsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppTheme.textMedium,
                      fontSize: 11,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'View Report',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_ios,
                  color: color,
                  size: 11,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDateRangePicker(BuildContext context) async {
    final reportingProvider = Provider.of<ReportingProvider>(context, listen: false);
    
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: reportingProvider.startDate,
        end: reportingProvider.endDate,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppTheme.vivaMagenta,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      reportingProvider.setDateRange(picked.start, picked.end);
      reportingProvider.refreshAllData();
    }
  }
}

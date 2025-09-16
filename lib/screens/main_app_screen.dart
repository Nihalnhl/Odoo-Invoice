import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_snake_navigationbar/flutter_snake_navigationbar.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/circular_image_widget.dart';

import '../providers/auth_provider.dart';
import '../providers/invoice_provider.dart';
import '../theme/app_theme.dart';
import 'customers/customers_screen.dart';
import 'CreditNotes/credit_notes_screen.dart';
import 'product/products_screen.dart';
import 'menu/menu_screen.dart';
import 'login/login_screen.dart';
import 'Invoice/create_invoice_screen.dart';
import 'Invoice/invoice_list_screen.dart';
import 'Invoice/invoice_detail_screen.dart';
import 'payment/payment_records_screen.dart';
import 'reports/reports_dashboard_screen.dart';


class MainAppScreen extends StatefulWidget {
  const MainAppScreen({Key? key}) : super(key: key);

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  // Dynamic AppBar titles for each page
  final List<String> _titles = [
    'Billing Dashboard',
    'Customers',
    'Credit Notes',
    'Products',
    'Menu',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    // Refresh user name when dashboard loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.refreshUserName();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
            body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: const [
          DashboardScreen(),
          CustomersScreen(),
          CreditNotesScreen(),
          ProductsScreen(),
          MenuScreen(),
        ],
      ),
      bottomNavigationBar: SnakeNavigationBar.color(
        backgroundColor: AppTheme.white,
        snakeViewColor: AppTheme.vivaMagenta,
        selectedItemColor: AppTheme.vivaMagenta,
        unselectedItemColor: AppTheme.textLight.withOpacity(0.7),
        showUnselectedLabels: true,
        showSelectedLabels: true,
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        snakeShape: SnakeShape.indicator,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined, size: 24),
            activeIcon: Icon(Icons.dashboard, size: 28),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline, size: 24),
            activeIcon: Icon(Icons.people, size: 28),
            label: 'Customers',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined, size: 24),
            activeIcon: Icon(Icons.receipt_long, size: 28),
            label: 'Credit Notes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined, size: 24),
            activeIcon: Icon(Icons.inventory_2, size: 28),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu, size: 24),
            activeIcon: Icon(Icons.menu, size: 28),
            label: 'Menu',
          ),
        ],
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 11,
        ),
      ),
    );
  }
}

// Dashboard screen with its own AppBar
class DashboardScreen extends StatefulWidget{
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        titleTextStyle: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.settings, size: 20),
              ),
              tooltip: 'Dashboard Settings',
              onPressed: () => _showDashboardSettings(context),
            ),
          ),
        ],
      ),
      body: const DashboardContent(),
    );
  }

  void _showDashboardSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dashboard Settings',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Customize your dashboard experience',
                      style: TextStyle(
                        color: AppTheme.textMedium,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 18,
                         fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildSettingsChip('Show Revenue', true, () {}),
                        _buildSettingsChip('Show Overdue', true, () {}),
                        _buildSettingsChip('Show Customers', false, () {}),
                        _buildSettingsChip('Compact View', false, () {}),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Data Refresh',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      leading: const Icon(Icons.refresh, color: AppTheme.vivaMagenta),
                      title: const Text('Auto-refresh Dashboard'),
                      subtitle: const Text('Automatically refresh data every 5 minutes'),
                      trailing: Switch(
                        value: true,
                        onChanged: (value) {},
                        activeColor: AppTheme.vivaMagenta,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.vivaMagenta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Save Settings',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsChip(String label, bool isEnabled, VoidCallback onTap) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isEnabled ? Colors.white : AppTheme.textMedium,
          fontWeight: FontWeight.w500,
        ),
      ),
      selected: isEnabled,
      onSelected: (selected) => onTap(),
      backgroundColor: AppTheme.offWhite,
      selectedColor: AppTheme.vivaMagenta,
      checkmarkColor: Colors.white,
    );
  }
}

// Enhanced dashboard content with improved UX
class DashboardContent extends StatefulWidget {
  const DashboardContent({Key? key}) : super(key: key);

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InvoiceProvider>(context, listen: false).loadDashboardData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InvoiceProvider>(
      builder: (context, invoiceProvider, child) {
        if (invoiceProvider.isLoading) {
          return const DashboardShimmerLoading();
        }

        return RefreshIndicator(
          color: AppTheme.vivaMagenta,
          backgroundColor: AppTheme.white,
          onRefresh: () => invoiceProvider.loadDashboardData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Modern Welcome Section with Profile Image
                Consumer<AuthProvider>(
                  builder: (context, auth, child) {
                    final userName = auth.user?.name ?? auth.user?.username ?? 'User';
                    final profileImage = auth.user?.profileImage;
                    final currentHour = DateTime.now().hour;
                    String greeting = 'Good morning';
                    if (currentHour >= 12 && currentHour < 17) {
                      greeting = 'Good afternoon';
                    } else if (currentHour >= 17) {
                      greeting = 'Good evening';
                    }

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFB91C5C), // Pink-600
                            Color(0xFFBE185D), // Pink-700
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFFB91C5C).withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Welcome Text Section
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$greeting ${userName.split(' ').first}!!',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Manage Your Sales Operations Efficiently',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Profile Avatar
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(25),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 2,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(23),
                              child: profileImage != null && profileImage.isNotEmpty && profileImage != 'false'
                                  ? CircularImageWidget(
                                      base64Image: profileImage,
                                      radius: 25,
                                      fallbackText: userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                                      backgroundColor: Colors.white.withOpacity(0.2),
                                      textColor: Colors.white,
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(23),
                                      ),
                                      child: Center(
                                        child: Text(
                                          userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Key Metrics Section
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Key Metrics',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.vivaMagenta.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Live Data',
                              style: TextStyle(
                                color: AppTheme.vivaMagenta,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Compact Metrics Grid
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.85,
                        children: [
                          _buildCompactMetricCard(
                            'Revenue',
                            '\$${invoiceProvider.totalRevenue.toStringAsFixed(0)}',
                            Icons.trending_up,
                            AppTheme.success,
                          ),
                          _buildCompactMetricCard(
                            'Pending',
                            '\$${invoiceProvider.pendingRevenue.toStringAsFixed(0)}',
                            Icons.schedule,
                            AppTheme.warning,
                          ),
                          _buildCompactMetricCard(
                            'Overdue',
                            '\$${invoiceProvider.overdueAmount.toStringAsFixed(0)}',
                            Icons.warning,
                            AppTheme.error,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Statistics Grid
                Text(
                  'Invoice Overview',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.1,
                  children: [
                    _buildDashboardCard(
                      'Total Invoices',
                      invoiceProvider.totalInvoices.toString(),
                      Icons.receipt_long,
                      AppTheme.vivaMagenta,
                      () => _navigateToInvoices(context, null),
                    ),
                    _buildDashboardCard(
                      'Draft',
                      invoiceProvider.draftInvoices.toString(),
                      Icons.edit_document,
                      AppTheme.warning,
                      () => _navigateToInvoices(context, 'draft'),
                    ),
                    _buildDashboardCard(
                      'Pending',
                      invoiceProvider.pendingPaymentInvoices.toString(),
                      Icons.pending_actions,
                      AppTheme.error,
                      () => _navigateToInvoices(context, 'posted'),
                    ),
                    _buildDashboardCard(
                      'Paid',
                      invoiceProvider.paidInvoices.toString(),
                      Icons.check_circle,
                      AppTheme.success,
                      () => _navigateToInvoices(context, 'paid'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Quick Actions Section
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quick Actions',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Horizontal Scrollable Actions
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildModernActionCard(
                              context,
                              'Create Invoice',
                              Icons.add_circle,
                              AppTheme.vivaMagenta,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const CreateInvoiceScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildModernActionCard(
                              context,
                              'View Invoices',
                              Icons.list,
                              AppTheme.vivaMagenta,
                              () => _navigateToInvoices(context, null),
                            ),
                            const SizedBox(width: 12),
                            _buildModernActionCard(
                              context,
                              'Customers',
                              Icons.people,
                              AppTheme.success,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const CustomersScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildModernActionCard(
                              context,
                              'Payments',
                              Icons.payment,
                              AppTheme.warning,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const PaymentRecordsScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildModernActionCard(
                              context,
                              'Products',
                              Icons.inventory_2,
                              AppTheme.error,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const ProductsScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildModernActionCard(
                              context,
                              'Reports',
                              Icons.analytics,
                              AppTheme.vivaMagenta,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const ReportsDashboardScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recent Activity Section
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Activity',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.vivaMagenta.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: TextButton.icon(
                              onPressed: () => _navigateToInvoices(context, null),
                              icon: Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: AppTheme.vivaMagenta,
                              ),
                              label: Text(
                                'View All',
                                style: TextStyle(
                                  color: AppTheme.vivaMagenta,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (invoiceProvider.recentInvoices.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: AppTheme.offWhite,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.mediumGrey.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.vivaMagenta.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.receipt_long_outlined,
                                  size: 32,
                                  color: AppTheme.vivaMagenta,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No recent activity',
                                style: TextStyle(
                                  color: AppTheme.textMedium,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your recent invoices and activities will appear here',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.textLight,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          constraints: const BoxConstraints(maxHeight: 300),
                          child: ListView.builder(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: invoiceProvider.recentInvoices.length > 3
                                ? 3
                                : invoiceProvider.recentInvoices.length,
                            itemBuilder: (context, index) {
                              final invoice = invoiceProvider.recentInvoices[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: _buildCompactInvoiceItem(context, invoice),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Business Insights Section
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Business Insights',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.vivaMagenta.withOpacity(0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: AppTheme.vivaMagenta.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.vivaMagenta.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.insights,
                                    color: AppTheme.vivaMagenta,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Payment Performance',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${invoiceProvider.paidInvoices} of ${invoiceProvider.totalInvoices} invoices paid',
                                        style: TextStyle(
                                          color: AppTheme.textMedium,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.success.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${((invoiceProvider.paidInvoices / (invoiceProvider.totalInvoices > 0 ? invoiceProvider.totalInvoices : 1)) * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      color: AppTheme.success,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppTheme.mediumGrey.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: invoiceProvider.totalInvoices > 0
                                    ? invoiceProvider.paidInvoices / invoiceProvider.totalInvoices
                                    : 0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.success,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Payment Rate',
                                  style: TextStyle(
                                    color: AppTheme.textLight,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${invoiceProvider.paidInvoices}/${invoiceProvider.totalInvoices} invoices',
                                  style: TextStyle(
                                    color: AppTheme.textMedium,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickStat(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: Colors.white.withOpacity(0.9),
              size: 20,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactMetricCard(String title, String value, IconData icon, Color color) {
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
        border: Border.all(
          color: color.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: AppTheme.textMedium,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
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
              Icon(
                Icons.trending_up,
                size: 16,
                color: AppTheme.textLight,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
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

  Widget _buildDashboardCard(
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 24),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppTheme.textLight,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textMedium,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      width: 100,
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
        border: Border.all(
          color: color.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppTheme.textDark,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionGridItem(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppTheme.textDark,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactInvoiceItem(
    BuildContext context,
    Map<String, dynamic> invoice,
  ) {
    final status = invoice['state'] is String ? invoice['state'] : 'draft';
    final paymentState = invoice['payment_state'] is String
        ? invoice['payment_state']
        : 'not_paid';

    Color statusColor = Colors.grey;
    String statusText = status.toUpperCase();
    IconData statusIcon = Icons.receipt;

    if (status == 'posted') {
      switch (paymentState) {
        case 'paid':
          statusColor = Colors.green;
          statusText = 'PAID';
          statusIcon = Icons.check_circle;
          break;
        case 'in_payment':
          statusColor = Colors.blue;
          statusText = 'IN PAYMENT';
          statusIcon = Icons.schedule;
          break;
        case 'partial':
          statusColor = Colors.amber;
          statusText = 'PARTIAL';
          statusIcon = Icons.payments;
          break;
        case 'not_paid':
          statusColor = Colors.red;
          statusText = 'UNPAID';
          statusIcon = Icons.pending;
          break;
        default:
          statusColor = Colors.red;
          statusText = paymentState.toString().toUpperCase();
          statusIcon = Icons.error;
      }
    } else if (status == 'draft') {
      statusColor = Colors.orange;
      statusText = 'DRAFT';
      statusIcon = Icons.edit;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.vivaMagenta.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: statusColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(statusIcon, color: statusColor, size: 20),
        ),
        title: Text(
          invoice['name'] is String && invoice['name'].isNotEmpty
              ? invoice['name']
              : 'Draft Invoice',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppTheme.textDark,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Amount: ${_formatCurrency(invoice['amount_total'])}',
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
            color: AppTheme.textMedium,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => InvoiceDetailScreen(
                invoiceId: invoice['id'] as int,
                invoice: invoice,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEnhancedInvoiceListItem(
    BuildContext context,
    Map<String, dynamic> invoice,
  ) {
    final status = invoice['state'] is String ? invoice['state'] : 'draft';
    final paymentState = invoice['payment_state'] is String
        ? invoice['payment_state']
        : 'not_paid';

    Color statusColor = Colors.grey;
    String statusText = status.toUpperCase();
    IconData statusIcon = Icons.receipt;

    if (status == 'posted') {
      switch (paymentState) {
        case 'paid':
          statusColor = Colors.green;
          statusText = 'PAID';
          statusIcon = Icons.check_circle;
          break;
        case 'in_payment':
          statusColor = Colors.blue;
          statusText = 'IN PAYMENT';
          statusIcon = Icons.schedule;
          break;
        case 'partial':
          statusColor = Colors.amber;
          statusText = 'PARTIAL';
          statusIcon = Icons.payments;
          break;
        case 'not_paid':
          statusColor = Colors.red;
          statusText = 'UNPAID';
          statusIcon = Icons.pending;
          break;
        default:
          statusColor = Colors.red;
          statusText = paymentState.toString().toUpperCase();
          statusIcon = Icons.error;
      }
    } else if (status == 'draft') {
      statusColor = Colors.orange;
      statusText = 'DRAFT';
      statusIcon = Icons.edit;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.vivaMagenta.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(statusIcon, color: statusColor, size: 24),
        ),
        title: Text(
          invoice['name'] is String && invoice['name'].isNotEmpty
              ? invoice['name']
              : 'Draft Invoice',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: AppTheme.textDark,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatCustomerName(invoice['partner_id']),
              style: const TextStyle(color: AppTheme.textMedium, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Amount: ${_formatCurrency(invoice['amount_total'])}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.textDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _formatInvoiceDate(invoice['invoice_date']),
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => InvoiceDetailScreen(
                invoiceId: invoice['id'] as int,
                invoice: invoice,
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFeatureComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature coming soon!'),
        backgroundColor: AppTheme.vivaMagenta,
        duration: const Duration(seconds: 2),
      ),
    );
  }


  Widget _buildInvoiceListItem(
    BuildContext context,
    Map<String, dynamic> invoice,
  ) {
    final status = invoice['state'] is String ? invoice['state'] : 'draft';
    final paymentState = invoice['payment_state'] is String
        ? invoice['payment_state']
        : 'not_paid';

    Color statusColor = Colors.grey;
    String statusText = status.toUpperCase();

    if (status == 'posted') {
      switch (paymentState) {
        case 'paid':
          statusColor = Colors.green;
          statusText = 'PAID';
          break;
        case 'in_payment':
          statusColor = Colors.blue;
          statusText = 'IN PAYMENT';
          break;
        case 'partial':
          statusColor = Colors.amber;
          statusText = 'PARTIALLY PAID';
          break;
        case 'not_paid':
          statusColor = Colors.red;
          statusText = 'NOT PAID';
          break;
        default:
          statusColor = Colors.red;
          statusText = paymentState.toString().toUpperCase();
      }
    } else if (status == 'draft') {
      statusColor = Colors.orange;
      statusText = 'DRAFT';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.vivaMagenta.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.receipt, color: statusColor, size: 24),
        ),
        title: Text(
          invoice['name'] is String && invoice['name'].isNotEmpty
              ? invoice['name']
              : 'Draft Invoice',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: AppTheme.textDark,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              invoice['partner_id'] is List && invoice['partner_id'].length > 1
                  ? invoice['partner_id'][1]?.toString() ?? 'Unknown Customer'
                  : 'Unknown Customer',
              style: const TextStyle(color: AppTheme.textMedium, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Amount: \$${(invoice['amount_total'] ?? 0.0).toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => InvoiceDetailScreen(
                invoiceId: invoice['id'] as int,
                invoice: invoice,
              ),
            ),
          );
        },
      ),
    );
  }

  void _navigateToInvoices(BuildContext context, String? filter) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => InvoiceListScreen(initialFilter: filter),
      ),
    );
  }

  String _formatInvoiceDate(dynamic dateValue) {
    if (dateValue == null || dateValue is bool) {
      return 'No date';
    }

    if (dateValue is String && dateValue.isNotEmpty) {
      try {
        // Try to parse and format the date
        final date = DateTime.parse(dateValue);
        return '${date.day}/${date.month}/${date.year}';
      } catch (e) {
        return 'Invalid date';
      }
    }

    return 'No date';
  }

  String _formatCustomerName(dynamic partnerId) {
    if (partnerId == null || partnerId is bool) {
      return 'Unknown Customer';
    }

    if (partnerId is List && partnerId.length > 1) {
      final name = partnerId[1];
      if (name != null && name is String && name.isNotEmpty) {
        return name;
      }
    }

    return 'Unknown Customer';
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null || amount is bool) {
      return '\$0.00';
    }

    try {
      final numValue = amount is num ? amount : double.tryParse(amount.toString()) ?? 0.0;
      return '\$${numValue.toStringAsFixed(2)}';
    } catch (e) {
      return '\$0.00';
    }
  }
}

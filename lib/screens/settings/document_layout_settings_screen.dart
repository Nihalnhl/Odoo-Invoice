import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/document_layout_provider.dart';
import '../../models/document_layout.dart';
import '../../theme/app_theme.dart';

class DocumentLayoutSettingsScreen extends StatefulWidget {
  const DocumentLayoutSettingsScreen({Key? key}) : super(key: key);

  @override
  State<DocumentLayoutSettingsScreen> createState() => _DocumentLayoutSettingsScreenState();
}

class _DocumentLayoutSettingsScreenState extends State<DocumentLayoutSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DocumentLayoutProvider>(context, listen: false).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Document Layout Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppTheme.vivaMagenta,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Consumer<DocumentLayoutProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: provider.isLoading ? null : () {
                  provider.initialize();
                },
                tooltip: 'Refresh Settings',
              );
            },
          ),
        ],
      ),
      body: Consumer<DocumentLayoutProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading document layout settings...'),
                ],
              ),
            );
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading settings',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      provider.clearError();
                      provider.initialize();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Company Information Card
                _buildCompanyInfoCard(provider),
                const SizedBox(height: 20),
                
                // Current Layout Card
                _buildCurrentLayoutCard(provider),
                const SizedBox(height: 20),
                
                // Available Layouts Section
                _buildAvailableLayoutsSection(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompanyInfoCard(DocumentLayoutProvider provider) {
    final companySettings = provider.companySettings;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.vivaMagenta.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.business,
                    color: AppTheme.vivaMagenta,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Company Information',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.vivaMagenta,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (companySettings != null) ...[
              _buildInfoRow('Company Name', companySettings.companyName),
              const SizedBox(height: 8),
              _buildInfoRow('Users', '${companySettings.activeUserCount} active'),
              const SizedBox(height: 8),
              _buildInfoRow('Languages', '${companySettings.languageCount} configured'),
              const SizedBox(height: 8),
              if (companySettings.companyInformations?.isNotEmpty == true) ...[
                _buildInfoRow('Address', companySettings.companyInformations!),
                const SizedBox(height: 8),
              ],
              _buildInfoRow('Root Company', companySettings.isRootCompany ? 'Yes' : 'No'),
            ] else ...[
              const Text('Company information not available'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentLayoutCard(DocumentLayoutProvider provider) {
    final currentLayout = provider.currentLayout;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.description,
                    color: Colors.green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Current Document Layout',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (currentLayout != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green[600],
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentLayout.displayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (currentLayout.description?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(
                              currentLayout.description!,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning,
                      color: Colors.orange[600],
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Text('No document layout selected'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableLayoutsSection(DocumentLayoutProvider provider) {
    final layouts = provider.availableLayouts;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.view_list,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Available Document Layouts',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            if (layouts.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey),
                    SizedBox(width: 12),
                    Text('No document layouts available'),
                  ],
                ),
              ),
            ] else ...[
              ...layouts.map((layout) => _buildLayoutTile(layout, provider)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLayoutTile(DocumentLayout layout, DocumentLayoutProvider provider) {
    final isCurrent = provider.isCurrentLayout(layout);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCurrent ? Colors.green[300]! : Colors.grey[300]!,
          width: isCurrent ? 2 : 1,
        ),
        color: isCurrent ? Colors.green[50] : Colors.white,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isCurrent ? Colors.green[100] : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isCurrent ? Icons.check_circle : Icons.description,
            color: isCurrent ? Colors.green[600] : Colors.grey[600],
            size: 24,
          ),
        ),
        title: Text(
          layout.displayName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isCurrent ? Colors.green[700] : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (layout.description?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(layout.description!),
            ],
            const SizedBox(height: 4),
            Text(
              'Layout ID: ${layout.id}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        trailing: isCurrent
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[600],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'CURRENT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : ElevatedButton(
                onPressed: provider.isLoading ? null : () {
                  _selectLayout(layout, provider);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.vivaMagenta,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Select'),
              ),
        onTap: isCurrent ? null : () {
          _selectLayout(layout, provider);
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  void _selectLayout(DocumentLayout layout, DocumentLayoutProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Document Layout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to change the document layout to:'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    layout.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (layout.description?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      layout.description!,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will affect all future PDF documents generated from this system.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Get scaffold messenger before navigation
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              Navigator.pop(context);
              
              final success = await provider.updateDocumentLayout(layout);
              
              // Use the saved scaffold messenger reference
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(
                        success ? Icons.check_circle : Icons.error,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        success
                            ? 'Document layout updated successfully!'
                            : 'Failed to update document layout',
                      ),
                    ],
                  ),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.vivaMagenta,
              foregroundColor: Colors.white,
            ),
            child: const Text('Change Layout'),
          ),
        ],
      ),
    );
  }
}

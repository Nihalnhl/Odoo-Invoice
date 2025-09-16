import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/invoice_template.dart';
import '../../widgets/app_drawer.dart';
import '../template_editor_screen.dart';
import '../template_preview_screen.dart';

class InvoiceTemplateScreen extends StatefulWidget {
  const InvoiceTemplateScreen({Key? key}) : super(key: key);

  @override
  State<InvoiceTemplateScreen> createState() => _InvoiceTemplateScreenState();
}

class _InvoiceTemplateScreenState extends State<InvoiceTemplateScreen> {
  List<InvoiceTemplate> _templates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  void _loadTemplates() {
    setState(() {
      _isLoading = true;
    });

    // Load default templates
    _templates = [
      InvoiceTemplate(
        id: 1,
        name: 'Modern Professional',
        description: 'Clean and modern design with blue accents',
        type: TemplateType.modern,
        isDefault: true,
        config: InvoiceTemplateConfig.getDefaultConfig(TemplateType.modern),
        createdDate: DateTime.now().subtract(const Duration(days: 30)),
      ),
      InvoiceTemplate(
        id: 2,
        name: 'Classic Business',
        description: 'Traditional business invoice with formal styling',
        type: TemplateType.classic,
        config: InvoiceTemplateConfig.getDefaultConfig(TemplateType.classic),
        createdDate: DateTime.now().subtract(const Duration(days: 25)),
      ),
      InvoiceTemplate(
        id: 3,
        name: 'Minimal Clean',
        description: 'Simple and clean design with minimal elements',
        type: TemplateType.minimal,
        config: InvoiceTemplateConfig.getDefaultConfig(TemplateType.minimal),
        createdDate: DateTime.now().subtract(const Duration(days: 20)),
      ),
      InvoiceTemplate(
        id: 4,
        name: 'Corporate Elite',
        description: 'Professional corporate design with structured layout',
        type: TemplateType.corporate,
        config: InvoiceTemplateConfig.getDefaultConfig(TemplateType.corporate),
        createdDate: DateTime.now().subtract(const Duration(days: 15)),
      ),
      InvoiceTemplate(
        id: 5,
        name: 'Creative Studio',
        description: 'Vibrant and creative design for modern businesses',
        type: TemplateType.creative,
        config: InvoiceTemplateConfig.getDefaultConfig(TemplateType.creative),
        createdDate: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Invoice Templates'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewTemplate,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => _loadTemplates(),
              child: _templates.isEmpty
                  ? _buildEmptyState()
                  : _buildTemplateGrid(),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'No Templates Found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first invoice template to get started',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _createNewTemplate,
            icon: const Icon(Icons.add),
            label: const Text('Create Template'),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateGrid() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: _templates.length,
        itemBuilder: (context, index) {
          final template = _templates[index];
          return _buildTemplateCard(template);
        },
      ),
    );
  }

  Widget _buildTemplateCard(InvoiceTemplate template) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _previewTemplate(template),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Template Preview
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: template.config.colorScheme.backgroundColorValue,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  border: Border.all(
                    color: template.config.colorScheme.borderColorValue,
                    width: 1,
                  ),
                ),
                child: Stack(
                  children: [
                    // Background pattern based on template type
                    _buildTemplatePreview(template),
                    
                    // Default badge
                    if (template.isDefault)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'DEFAULT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            
            // Template Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          template.icon,
                          size: 20,
                          color: template.config.colorScheme.primaryColorValue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            template.name,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      template.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _editTemplate(template),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            child: const Text('Edit', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _useTemplate(template),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: template.config.colorScheme.primaryColorValue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            child: const Text('Use', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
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

  Widget _buildTemplatePreview(InvoiceTemplate template) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          // Header section
          Container(
            height: 20,
            decoration: BoxDecoration(
              color: template.config.colorScheme.primaryColorValue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                const SizedBox(width: 8),
                if (template.config.companyBranding.showLogo)
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: template.config.colorScheme.primaryColorValue,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: template.config.colorScheme.textColorValue.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          const SizedBox(height: 8),
          
          // Content lines
          ...List.generate(4, (index) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: template.config.colorScheme.textColorValue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: template.config.colorScheme.textColorValue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          )),
          
          const SizedBox(height: 4),
          
          // Footer
          if (template.config.footer.showFooter)
            Container(
              height: 12,
              decoration: BoxDecoration(
                color: template.config.colorScheme.accentColorValue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }

  void _createNewTemplate() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TemplateEditorScreen(
          onSave: (template) {
            setState(() {
              _templates.add(template);
            });
          },
        ),
      ),
    );
  }

  void _editTemplate(InvoiceTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TemplateEditorScreen(
          template: template,
          onSave: (updatedTemplate) {
            setState(() {
              final index = _templates.indexWhere((t) => t.id == template.id);
              if (index != -1) {
                _templates[index] = updatedTemplate;
              }
            });
          },
        ),
      ),
    );
  }

  void _previewTemplate(InvoiceTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TemplatePreviewScreen(template: template),
      ),
    );
  }

  void _useTemplate(InvoiceTemplate template) {
    // Set as default template and go back
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Use Template'),
        content: Text('Set "${template.name}" as your default invoice template?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                // Remove default from all templates
                for (var t in _templates) {
                  t = InvoiceTemplate(
                    id: t.id,
                    name: t.name,
                    description: t.description,
                    type: t.type,
                    isDefault: t.id == template.id,
                    isActive: t.isActive,
                    config: t.config,
                    createdDate: t.createdDate,
                    modifiedDate: DateTime.now(),
                  );
                }
              });
              
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Template "${template.name}" set as default'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Set as Default'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart' hide ColorScheme;

import '../models/invoice_template.dart';

class TemplateEditorScreen extends StatefulWidget {
  final InvoiceTemplate? template;
  final Function(InvoiceTemplate) onSave;

  const TemplateEditorScreen({
    Key? key,
    this.template,
    required this.onSave,
  }) : super(key: key);

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late InvoiceTemplateConfig _config;
  late TemplateType _selectedType;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    
    if (widget.template != null) {
      _nameController = TextEditingController(text: widget.template!.name);
      _descriptionController = TextEditingController(text: widget.template!.description);
      _config = widget.template!.config;
      _selectedType = widget.template!.type;
    } else {
      _nameController = TextEditingController();
      _descriptionController = TextEditingController();
      _selectedType = TemplateType.modern;
      _config = InvoiceTemplateConfig.getDefaultConfig(_selectedType);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template != null ? 'Edit Template' : 'Create Template'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _saveTemplate,
            child: const Text(
              'Save',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Basic'),
            Tab(text: 'Branding'),
            Tab(text: 'Colors'),
            Tab(text: 'Layout'),
            Tab(text: 'Fields'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBasicTab(),
          _buildBrandingTab(),
          _buildColorsTab(),
          _buildLayoutTab(),
          _buildFieldsTab(),
        ],
      ),
    );
  }

  Widget _buildBasicTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Template Information',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Template Name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.title),
            ),
          ),
          const SizedBox(height: 16),
          
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.description),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 24),
          
          Text(
            'Template Type',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: TemplateType.values.map((type) {
              final isSelected = _selectedType == type;
              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedType = type;
                    _config = InvoiceTemplateConfig.getDefaultConfig(type);
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? Theme.of(context).primaryColor.withOpacity(0.1)
                        : Colors.grey.shade50,
                    border: Border.all(
                      color: isSelected 
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade300,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _getTypeIcon(type),
                        size: 32,
                        color: isSelected 
                            ? Theme.of(context).primaryColor
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getTypeName(type),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected 
                              ? Theme.of(context).primaryColor
                              : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Company Branding',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          SwitchListTile(
            title: const Text('Show Company Logo'),
            subtitle: const Text('Display your company logo on invoices'),
            value: _config.companyBranding.showLogo,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: CompanyBranding(
                    showLogo: value,
                    logoPosition: _config.companyBranding.logoPosition,
                    showCompanyName: _config.companyBranding.showCompanyName,
                    showAddress: _config.companyBranding.showAddress,
                    showContact: _config.companyBranding.showContact,
                  ),
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: _config.layout,
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          if (_config.companyBranding.showLogo) ...[
            const SizedBox(height: 16),
            Text(
              'Logo Position',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: LogoPosition.values.map((position) {
                final isSelected = _config.companyBranding.logoPosition == position;
                return ChoiceChip(
                  label: Text(_getPositionName(position)),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _config = InvoiceTemplateConfig(
                          companyBranding: CompanyBranding(
                            showLogo: _config.companyBranding.showLogo,
                            logoPosition: position,
                            showCompanyName: _config.companyBranding.showCompanyName,
                            showAddress: _config.companyBranding.showAddress,
                            showContact: _config.companyBranding.showContact,
                          ),
                          colorScheme: _config.colorScheme,
                          typography: _config.typography,
                          layout: _config.layout,
                          fields: _config.fields,
                          footer: _config.footer,
                        );
                      });
                    }
                  },
                );
              }).toList(),
            ),
          ],
          
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Show Company Name'),
            subtitle: const Text('Display company name in header'),
            value: _config.companyBranding.showCompanyName,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: CompanyBranding(
                    showLogo: _config.companyBranding.showLogo,
                    logoPosition: _config.companyBranding.logoPosition,
                    showCompanyName: value,
                    showAddress: _config.companyBranding.showAddress,
                    showContact: _config.companyBranding.showContact,
                  ),
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: _config.layout,
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          SwitchListTile(
            title: const Text('Show Company Address'),
            subtitle: const Text('Display company address'),
            value: _config.companyBranding.showAddress,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: CompanyBranding(
                    showLogo: _config.companyBranding.showLogo,
                    logoPosition: _config.companyBranding.logoPosition,
                    showCompanyName: _config.companyBranding.showCompanyName,
                    showAddress: value,
                    showContact: _config.companyBranding.showContact,
                  ),
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: _config.layout,
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          SwitchListTile(
            title: const Text('Show Contact Information'),
            subtitle: const Text('Display phone, email, and website'),
            value: _config.companyBranding.showContact,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: CompanyBranding(
                    showLogo: _config.companyBranding.showLogo,
                    logoPosition: _config.companyBranding.logoPosition,
                    showCompanyName: _config.companyBranding.showCompanyName,
                    showAddress: _config.companyBranding.showAddress,
                    showContact: value,
                  ),
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: _config.layout,
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildColorsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Color Scheme',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildColorPicker(
            'Primary Color',
            'Main brand color used for headers and accents',
            _config.colorScheme.primaryColorValue,
            (color) => _updateColorScheme(primaryColor: color),
          ),
          
          _buildColorPicker(
            'Secondary Color',
            'Secondary brand color for highlights',
            _config.colorScheme.secondaryColorValue,
            (color) => _updateColorScheme(secondaryColor: color),
          ),
          
          _buildColorPicker(
            'Accent Color',
            'Accent color for buttons and links',
            _config.colorScheme.accentColorValue,
            (color) => _updateColorScheme(accentColor: color),
          ),
          
          _buildColorPicker(
            'Background Color',
            'Background color of the invoice',
            _config.colorScheme.backgroundColorValue,
            (color) => _updateColorScheme(backgroundColor: color),
          ),
          
          _buildColorPicker(
            'Text Color',
            'Main text color',
            _config.colorScheme.textColorValue,
            (color) => _updateColorScheme(textColor: color),
          ),
          
          _buildColorPicker(
            'Border Color',
            'Color for borders and dividers',
            _config.colorScheme.borderColorValue,
            (color) => _updateColorScheme(borderColor: color),
          ),
        ],
      ),
    );
  }

  Widget _buildLayoutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Layout Settings',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          Text(
            'Margins: ${_config.layout.margins.left.toInt()}px',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: _config.layout.margins.left,
            min: 10,
            max: 50,
            divisions: 8,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: _config.companyBranding,
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: Layout(
                    margins: EdgeInsets.all(value),
                    spacing: _config.layout.spacing,
                    showBorders: _config.layout.showBorders,
                    showBackground: _config.layout.showBackground,
                    headerHeight: _config.layout.headerHeight,
                  ),
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          Text(
            'Spacing: ${_config.layout.spacing.toInt()}px',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: _config.layout.spacing,
            min: 8,
            max: 32,
            divisions: 6,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: _config.companyBranding,
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: Layout(
                    margins: _config.layout.margins,
                    spacing: value,
                    showBorders: _config.layout.showBorders,
                    showBackground: _config.layout.showBackground,
                    headerHeight: _config.layout.headerHeight,
                  ),
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          Text(
            'Header Height: ${_config.layout.headerHeight.toInt()}px',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: _config.layout.headerHeight,
            min: 80,
            max: 200,
            divisions: 6,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: _config.companyBranding,
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: Layout(
                    margins: _config.layout.margins,
                    spacing: _config.layout.spacing,
                    showBorders: _config.layout.showBorders,
                    showBackground: _config.layout.showBackground,
                    headerHeight: value,
                  ),
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Show Borders'),
            subtitle: const Text('Display borders around sections'),
            value: _config.layout.showBorders,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: _config.companyBranding,
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: Layout(
                    margins: _config.layout.margins,
                    spacing: _config.layout.spacing,
                    showBorders: value,
                    showBackground: _config.layout.showBackground,
                    headerHeight: _config.layout.headerHeight,
                  ),
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
          
          SwitchListTile(
            title: const Text('Show Background'),
            subtitle: const Text('Use background color for sections'),
            value: _config.layout.showBackground,
            onChanged: (value) {
              setState(() {
                _config = InvoiceTemplateConfig(
                  companyBranding: _config.companyBranding,
                  colorScheme: _config.colorScheme,
                  typography: _config.typography,
                  layout: Layout(
                    margins: _config.layout.margins,
                    spacing: _config.layout.spacing,
                    showBorders: _config.layout.showBorders,
                    showBackground: value,
                    headerHeight: _config.layout.headerHeight,
                  ),
                  fields: _config.fields,
                  footer: _config.footer,
                );
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invoice Fields',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Configure which fields to show on your invoices',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),
          
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (newIndex > oldIndex) newIndex--;
                final field = _config.fields.removeAt(oldIndex);
                _config.fields.insert(newIndex, field);
                
                // Update order values
                for (int i = 0; i < _config.fields.length; i++) {
                  _config.fields[i] = InvoiceField(
                    name: _config.fields[i].name,
                    label: _config.fields[i].label,
                    isVisible: _config.fields[i].isVisible,
                    order: i + 1,
                  );
                }
              });
            },
            children: _config.fields.map((field) {
              return Card(
                key: ValueKey(field.name),
                margin: const EdgeInsets.only(bottom: 8),
                child: SwitchListTile(
                  title: Text(field.label),
                  subtitle: Text(field.name),
                  value: field.isVisible,
                  secondary: const Icon(Icons.drag_handle),
                  onChanged: (value) {
                    setState(() {
                      final index = _config.fields.indexWhere((f) => f.name == field.name);
                      if (index != -1) {
                        _config.fields[index] = InvoiceField(
                          name: field.name,
                          label: field.label,
                          isVisible: value,
                          order: field.order,
                        );
                      }
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildColorPicker(
    String title,
    String subtitle,
    Color currentColor,
    Function(Color) onColorChanged,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: currentColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
        ),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Pick $title'),
              content: SizedBox(
                width: 300,
                height: 400,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Predefined colors
                      const Text('Predefined Colors'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Colors.red,
                          Colors.pink,
                          Colors.purple,
                          Colors.deepPurple,
                          Colors.indigo,
                          Colors.blue,
                          Colors.lightBlue,
                          Colors.cyan,
                          Colors.teal,
                          Colors.green,
                          Colors.lightGreen,
                          Colors.lime,
                          Colors.yellow,
                          Colors.amber,
                          Colors.orange,
                          Colors.deepOrange,
                          Colors.brown,
                          Colors.grey,
                          Colors.blueGrey,
                          Colors.black,
                        ].map((color) => GestureDetector(
                          onTap: () {
                            onColorChanged(color);
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: currentColor == color 
                                    ? Colors.black 
                                    : Colors.grey.shade300,
                                width: currentColor == color ? 3 : 1,
                              ),
                            ),
                          ),
                        )).toList(),
                      ),
                      const SizedBox(height: 16),
                      
                      // Color shades
                      const Text('Color Shades'),
                      const SizedBox(height: 8),
                      ...Colors.primaries.map((materialColor) =>
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [50, 100, 200, 300, 400, 500, 600, 700, 800, 900]
                                .where((shade) => materialColor[shade] != null)
                                .map((shade) => Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      onColorChanged(materialColor[shade]!);
                                      Navigator.of(context).pop();
                                    },
                                    child: Container(
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: materialColor[shade],
                                        border: Border.all(
                                          color: currentColor == materialColor[shade] 
                                              ? Colors.black 
                                              : Colors.grey.shade300,
                                          width: currentColor == materialColor[shade] ? 2 : 0.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                )).toList(),
                          ),
                        ),
                      ).take(5).toList(), // Limit to first 5 material colors
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _updateColorScheme({
    Color? primaryColor,
    Color? secondaryColor,
    Color? accentColor,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
  }) {
    setState(() {
      _config = InvoiceTemplateConfig(
        companyBranding: _config.companyBranding,
        colorScheme: ColorScheme(
          primaryColor: primaryColor != null 
              ? '#${primaryColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.primaryColor,
          secondaryColor: secondaryColor != null 
              ? '#${secondaryColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.secondaryColor,
          accentColor: accentColor != null 
              ? '#${accentColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.accentColor,
          backgroundColor: backgroundColor != null 
              ? '#${backgroundColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.backgroundColor,
          textColor: textColor != null 
              ? '#${textColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.textColor,
          borderColor: borderColor != null 
              ? '#${borderColor.value.toRadixString(16).substring(2).toUpperCase()}'
              : _config.colorScheme.borderColor,
        ),
        typography: _config.typography,
        layout: _config.layout,
        fields: _config.fields,
        footer: _config.footer,
      );
    });
  }

  void _saveTemplate() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a template name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final template = InvoiceTemplate(
      id: widget.template?.id ?? DateTime.now().millisecondsSinceEpoch,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      type: _selectedType,
      isDefault: widget.template?.isDefault ?? false,
      config: _config,
      createdDate: widget.template?.createdDate ?? DateTime.now(),
      modifiedDate: DateTime.now(),
    );

    widget.onSave(template);
    Navigator.of(context).pop();
  }

  IconData _getTypeIcon(TemplateType type) {
    switch (type) {
      case TemplateType.modern:
        return Icons.auto_awesome;
      case TemplateType.classic:
        return Icons.article;
      case TemplateType.minimal:
        return Icons.minimize;
      case TemplateType.corporate:
        return Icons.business;
      case TemplateType.creative:
        return Icons.palette;
    }
  }

  String _getTypeName(TemplateType type) {
    switch (type) {
      case TemplateType.modern:
        return 'Modern';
      case TemplateType.classic:
        return 'Classic';
      case TemplateType.minimal:
        return 'Minimal';
      case TemplateType.corporate:
        return 'Corporate';
      case TemplateType.creative:
        return 'Creative';
    }
  }

  String _getPositionName(LogoPosition position) {
    switch (position) {
      case LogoPosition.topLeft:
        return 'Top Left';
      case LogoPosition.topCenter:
        return 'Top Center';
      case LogoPosition.topRight:
        return 'Top Right';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

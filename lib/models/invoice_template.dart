import 'package:flutter/material.dart';

enum TemplateType {
  modern,
  classic,
  minimal,
  corporate,
  creative,
}

class InvoiceTemplate {
  final int id;
  final String name;
  final String description;
  final TemplateType type;
  final bool isDefault;
  final bool isActive;
  final InvoiceTemplateConfig config;
  final DateTime createdDate;
  final DateTime? modifiedDate;

  InvoiceTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    this.isDefault = false,
    this.isActive = true,
    required this.config,
    required this.createdDate,
    this.modifiedDate,
  });

  factory InvoiceTemplate.fromJson(Map<String, dynamic> json) {
    return InvoiceTemplate(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: TemplateType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => TemplateType.modern,
      ),
      isDefault: json['is_default'] ?? false,
      isActive: json['is_active'] ?? true,
      config: InvoiceTemplateConfig.fromJson(json['config'] ?? {}),
      createdDate: DateTime.parse(json['created_date']),
      modifiedDate: json['modified_date'] != null 
          ? DateTime.parse(json['modified_date']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.toString().split('.').last,
      'is_default': isDefault,
      'is_active': isActive,
      'config': config.toJson(),
      'created_date': createdDate.toIso8601String(),
      'modified_date': modifiedDate?.toIso8601String(),
    };
  }

  String get displayName {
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

  IconData get icon {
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
}

class InvoiceTemplateConfig {
  final CompanyBranding companyBranding;
  final ColorScheme colorScheme;
  final Typography typography;
  final Layout layout;
  final List<InvoiceField> fields;
  final FooterConfig footer;

  InvoiceTemplateConfig({
    required this.companyBranding,
    required this.colorScheme,
    required this.typography,
    required this.layout,
    required this.fields,
    required this.footer,
  });

  factory InvoiceTemplateConfig.fromJson(Map<String, dynamic> json) {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding.fromJson(json['company_branding'] ?? {}),
      colorScheme: ColorScheme.fromJson(json['color_scheme'] ?? {}),
      typography: Typography.fromJson(json['typography'] ?? {}),
      layout: Layout.fromJson(json['layout'] ?? {}),
      fields: (json['fields'] as List?)
          ?.map((field) => InvoiceField.fromJson(field))
          .toList() ?? [],
      footer: FooterConfig.fromJson(json['footer'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_branding': companyBranding.toJson(),
      'color_scheme': colorScheme.toJson(),
      'typography': typography.toJson(),
      'layout': layout.toJson(),
      'fields': fields.map((field) => field.toJson()).toList(),
      'footer': footer.toJson(),
    };
  }

  static InvoiceTemplateConfig getDefaultConfig(TemplateType type) {
    switch (type) {
      case TemplateType.modern:
        return _getModernConfig();
      case TemplateType.classic:
        return _getClassicConfig();
      case TemplateType.minimal:
        return _getMinimalConfig();
      case TemplateType.corporate:
        return _getCorporateConfig();
      case TemplateType.creative:
        return _getCreativeConfig();
    }
  }

  static InvoiceTemplateConfig _getModernConfig() {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding(
        showLogo: true,
        logoPosition: LogoPosition.topLeft,
        showCompanyName: true,
        showAddress: true,
        showContact: true,
      ),
      colorScheme: ColorScheme(
        primaryColor: '#2196F3',
        secondaryColor: '#FFC107',
        accentColor: '#4CAF50',
        backgroundColor: '#FFFFFF',
        textColor: '#212121',
        borderColor: '#E0E0E0',
      ),
      typography: Typography(
        headerFont: 'Roboto',
        bodyFont: 'Roboto',
        headerSize: 24.0,
        bodySize: 14.0,
        lineHeight: 1.5,
      ),
      layout: Layout(
        margins: EdgeInsets.all(20),
        spacing: 16.0,
        showBorders: true,
        showBackground: false,
        headerHeight: 120.0,
      ),
      fields: _getDefaultFields(),
      footer: FooterConfig(
        showFooter: true,
        footerText: 'Thank you for your business!',
        showTerms: true,
        showPaymentInfo: true,
      ),
    );
  }

  static InvoiceTemplateConfig _getClassicConfig() {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding(
        showLogo: true,
        logoPosition: LogoPosition.topCenter,
        showCompanyName: true,
        showAddress: true,
        showContact: true,
      ),
      colorScheme: ColorScheme(
        primaryColor: '#1976D2',
        secondaryColor: '#757575',
        accentColor: '#388E3C',
        backgroundColor: '#FFFFFF',
        textColor: '#000000',
        borderColor: '#000000',
      ),
      typography: Typography(
        headerFont: 'Times New Roman',
        bodyFont: 'Times New Roman',
        headerSize: 22.0,
        bodySize: 12.0,
        lineHeight: 1.4,
      ),
      layout: Layout(
        margins: EdgeInsets.all(24),
        spacing: 12.0,
        showBorders: true,
        showBackground: false,
        headerHeight: 100.0,
      ),
      fields: _getDefaultFields(),
      footer: FooterConfig(
        showFooter: true,
        footerText: 'Payment terms: Net 30 days',
        showTerms: true,
        showPaymentInfo: true,
      ),
    );
  }

  static InvoiceTemplateConfig _getMinimalConfig() {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding(
        showLogo: false,
        logoPosition: LogoPosition.topLeft,
        showCompanyName: true,
        showAddress: false,
        showContact: false,
      ),
      colorScheme: ColorScheme(
        primaryColor: '#000000',
        secondaryColor: '#757575',
        accentColor: '#000000',
        backgroundColor: '#FFFFFF',
        textColor: '#000000',
        borderColor: '#E0E0E0',
      ),
      typography: Typography(
        headerFont: 'Helvetica',
        bodyFont: 'Helvetica',
        headerSize: 20.0,
        bodySize: 12.0,
        lineHeight: 1.3,
      ),
      layout: Layout(
        margins: EdgeInsets.all(16),
        spacing: 8.0,
        showBorders: false,
        showBackground: false,
        headerHeight: 80.0,
      ),
      fields: _getMinimalFields(),
      footer: FooterConfig(
        showFooter: false,
        footerText: '',
        showTerms: false,
        showPaymentInfo: true,
      ),
    );
  }

  static InvoiceTemplateConfig _getCorporateConfig() {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding(
        showLogo: true,
        logoPosition: LogoPosition.topLeft,
        showCompanyName: true,
        showAddress: true,
        showContact: true,
      ),
      colorScheme: ColorScheme(
        primaryColor: '#1565C0',
        secondaryColor: '#37474F',
        accentColor: '#0277BD',
        backgroundColor: '#FAFAFA',
        textColor: '#212121',
        borderColor: '#BDBDBD',
      ),
      typography: Typography(
        headerFont: 'Arial',
        bodyFont: 'Arial',
        headerSize: 26.0,
        bodySize: 13.0,
        lineHeight: 1.6,
      ),
      layout: Layout(
        margins: EdgeInsets.all(28),
        spacing: 20.0,
        showBorders: true,
        showBackground: true,
        headerHeight: 140.0,
      ),
      fields: _getDefaultFields(),
      footer: FooterConfig(
        showFooter: true,
        footerText: 'This invoice is computer generated and does not require signature.',
        showTerms: true,
        showPaymentInfo: true,
      ),
    );
  }

  static InvoiceTemplateConfig _getCreativeConfig() {
    return InvoiceTemplateConfig(
      companyBranding: CompanyBranding(
        showLogo: true,
        logoPosition: LogoPosition.topRight,
        showCompanyName: true,
        showAddress: true,
        showContact: true,
      ),
      colorScheme: ColorScheme(
        primaryColor: '#E91E63',
        secondaryColor: '#FF9800',
        accentColor: '#9C27B0',
        backgroundColor: '#FFFFFF',
        textColor: '#424242',
        borderColor: '#E91E63',
      ),
      typography: Typography(
        headerFont: 'Montserrat',
        bodyFont: 'Open Sans',
        headerSize: 28.0,
        bodySize: 14.0,
        lineHeight: 1.7,
      ),
      layout: Layout(
        margins: EdgeInsets.all(24),
        spacing: 18.0,
        showBorders: true,
        showBackground: false,
        headerHeight: 160.0,
      ),
      fields: _getDefaultFields(),
      footer: FooterConfig(
        showFooter: true,
        footerText: 'We appreciate your business! 💼',
        showTerms: true,
        showPaymentInfo: true,
      ),
    );
  }

  static List<InvoiceField> _getDefaultFields() {
    return [
      InvoiceField(name: 'invoice_number', label: 'Invoice #', isVisible: true, order: 1),
      InvoiceField(name: 'invoice_date', label: 'Date', isVisible: true, order: 2),
      InvoiceField(name: 'due_date', label: 'Due Date', isVisible: true, order: 3),
      InvoiceField(name: 'customer_name', label: 'Bill To', isVisible: true, order: 4),
      InvoiceField(name: 'customer_address', label: 'Address', isVisible: true, order: 5),
      InvoiceField(name: 'line_items', label: 'Items', isVisible: true, order: 6),
      InvoiceField(name: 'subtotal', label: 'Subtotal', isVisible: true, order: 7),
      InvoiceField(name: 'tax', label: 'Tax', isVisible: true, order: 8),
      InvoiceField(name: 'total', label: 'Total', isVisible: true, order: 9),
    ];
  }

  static List<InvoiceField> _getMinimalFields() {
    return [
      InvoiceField(name: 'invoice_number', label: 'Invoice #', isVisible: true, order: 1),
      InvoiceField(name: 'invoice_date', label: 'Date', isVisible: true, order: 2),
      InvoiceField(name: 'customer_name', label: 'Bill To', isVisible: true, order: 3),
      InvoiceField(name: 'line_items', label: 'Items', isVisible: true, order: 4),
      InvoiceField(name: 'total', label: 'Total', isVisible: true, order: 5),
    ];
  }
}

class CompanyBranding {
  final bool showLogo;
  final LogoPosition logoPosition;
  final bool showCompanyName;
  final bool showAddress;
  final bool showContact;

  CompanyBranding({
    required this.showLogo,
    required this.logoPosition,
    required this.showCompanyName,
    required this.showAddress,
    required this.showContact,
  });

  factory CompanyBranding.fromJson(Map<String, dynamic> json) {
    return CompanyBranding(
      showLogo: json['show_logo'] ?? true,
      logoPosition: LogoPosition.values.firstWhere(
        (e) => e.toString().split('.').last == json['logo_position'],
        orElse: () => LogoPosition.topLeft,
      ),
      showCompanyName: json['show_company_name'] ?? true,
      showAddress: json['show_address'] ?? true,
      showContact: json['show_contact'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'show_logo': showLogo,
      'logo_position': logoPosition.toString().split('.').last,
      'show_company_name': showCompanyName,
      'show_address': showAddress,
      'show_contact': showContact,
    };
  }
}

class ColorScheme {
  final String primaryColor;
  final String secondaryColor;
  final String accentColor;
  final String backgroundColor;
  final String textColor;
  final String borderColor;

  ColorScheme({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.textColor,
    required this.borderColor,
  });

  factory ColorScheme.fromJson(Map<String, dynamic> json) {
    return ColorScheme(
      primaryColor: json['primary_color'] ?? '#2196F3',
      secondaryColor: json['secondary_color'] ?? '#FFC107',
      accentColor: json['accent_color'] ?? '#4CAF50',
      backgroundColor: json['background_color'] ?? '#FFFFFF',
      textColor: json['text_color'] ?? '#212121',
      borderColor: json['border_color'] ?? '#E0E0E0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primary_color': primaryColor,
      'secondary_color': secondaryColor,
      'accent_color': accentColor,
      'background_color': backgroundColor,
      'text_color': textColor,
      'border_color': borderColor,
    };
  }

  Color get primaryColorValue => Color(int.parse(primaryColor.replaceFirst('#', '0xFF')));
  Color get secondaryColorValue => Color(int.parse(secondaryColor.replaceFirst('#', '0xFF')));
  Color get accentColorValue => Color(int.parse(accentColor.replaceFirst('#', '0xFF')));
  Color get backgroundColorValue => Color(int.parse(backgroundColor.replaceFirst('#', '0xFF')));
  Color get textColorValue => Color(int.parse(textColor.replaceFirst('#', '0xFF')));
  Color get borderColorValue => Color(int.parse(borderColor.replaceFirst('#', '0xFF')));
}

class Typography {
  final String headerFont;
  final String bodyFont;
  final double headerSize;
  final double bodySize;
  final double lineHeight;

  Typography({
    required this.headerFont,
    required this.bodyFont,
    required this.headerSize,
    required this.bodySize,
    required this.lineHeight,
  });

  factory Typography.fromJson(Map<String, dynamic> json) {
    return Typography(
      headerFont: json['header_font'] ?? 'Roboto',
      bodyFont: json['body_font'] ?? 'Roboto',
      headerSize: (json['header_size'] ?? 24.0).toDouble(),
      bodySize: (json['body_size'] ?? 14.0).toDouble(),
      lineHeight: (json['line_height'] ?? 1.5).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'header_font': headerFont,
      'body_font': bodyFont,
      'header_size': headerSize,
      'body_size': bodySize,
      'line_height': lineHeight,
    };
  }
}

class Layout {
  final EdgeInsets margins;
  final double spacing;
  final bool showBorders;
  final bool showBackground;
  final double headerHeight;

  Layout({
    required this.margins,
    required this.spacing,
    required this.showBorders,
    required this.showBackground,
    required this.headerHeight,
  });

  factory Layout.fromJson(Map<String, dynamic> json) {
    return Layout(
      margins: EdgeInsets.all((json['margins'] ?? 20.0).toDouble()),
      spacing: (json['spacing'] ?? 16.0).toDouble(),
      showBorders: json['show_borders'] ?? true,
      showBackground: json['show_background'] ?? false,
      headerHeight: (json['header_height'] ?? 120.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'margins': margins.left, // Assuming uniform margins
      'spacing': spacing,
      'show_borders': showBorders,
      'show_background': showBackground,
      'header_height': headerHeight,
    };
  }
}

class InvoiceField {
  final String name;
  final String label;
  final bool isVisible;
  final int order;

  InvoiceField({
    required this.name,
    required this.label,
    required this.isVisible,
    required this.order,
  });

  factory InvoiceField.fromJson(Map<String, dynamic> json) {
    return InvoiceField(
      name: json['name'] ?? '',
      label: json['label'] ?? '',
      isVisible: json['is_visible'] ?? true,
      order: json['order'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'label': label,
      'is_visible': isVisible,
      'order': order,
    };
  }
}

class FooterConfig {
  final bool showFooter;
  final String footerText;
  final bool showTerms;
  final bool showPaymentInfo;

  FooterConfig({
    required this.showFooter,
    required this.footerText,
    required this.showTerms,
    required this.showPaymentInfo,
  });

  factory FooterConfig.fromJson(Map<String, dynamic> json) {
    return FooterConfig(
      showFooter: json['show_footer'] ?? true,
      footerText: json['footer_text'] ?? '',
      showTerms: json['show_terms'] ?? true,
      showPaymentInfo: json['show_payment_info'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'show_footer': showFooter,
      'footer_text': footerText,
      'show_terms': showTerms,
      'show_payment_info': showPaymentInfo,
    };
  }
}

enum LogoPosition {
  topLeft,
  topCenter,
  topRight,
}

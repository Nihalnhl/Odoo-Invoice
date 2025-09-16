import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document_layout.dart';
import '../services/odoo_api_service.dart';

class DocumentLayoutProvider with ChangeNotifier {
  final OdooApiService _apiService = OdooApiService();
  
  List<DocumentLayout> _availableLayouts = [];
  DocumentLayout? _currentLayout;
  CompanySettings? _companySettings;
  bool _isLoading = false;
  String? _error;

  List<DocumentLayout> get availableLayouts => _availableLayouts;
  DocumentLayout? get currentLayout => _currentLayout;
  CompanySettings? get companySettings => _companySettings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load available document layouts
  Future<void> loadAvailableLayouts() async {
    _setLoading(true);
    _error = null;
    
    try {
      final layoutsData = await _apiService.getAvailableDocumentLayouts();
      _availableLayouts = layoutsData.map((data) => DocumentLayout.fromJson(data)).toList();
      
      // Load current layout
      await loadCurrentLayout();
      
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      print('Error loading available layouts: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load current document layout
  Future<void> loadCurrentLayout() async {
    try {
      final currentLayoutData = await _apiService.getCurrentDocumentLayout();
      if (currentLayoutData != null) {
        _currentLayout = DocumentLayout.fromJson(currentLayoutData);
      }
    } catch (e) {
      print('Error loading current layout: $e');
    }
  }

  // Load company settings
  Future<void> loadCompanySettings() async {
    _setLoading(true);
    _error = null;
    
    try {
      final settingsData = await _apiService.getCompanySettings();
      _companySettings = CompanySettings.fromJson(settingsData);
      
      // Update current layout from company settings
      if (_companySettings?.externalReportLayout != null) {
        _currentLayout = _companySettings!.externalReportLayout;
      }
      
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      print('Error loading company settings: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Update document layout
  Future<bool> updateDocumentLayout(DocumentLayout layout) async {
    _setLoading(true);
    _error = null;
    
    try {
      final success = await _apiService.updateDocumentLayout(layout.id);
      
      if (success) {
        // Update current layout immediately
        _currentLayout = layout;
        
        // Update company settings if available
        if (_companySettings != null) {
          _companySettings = CompanySettings(
            companyId: _companySettings!.companyId,
            companyName: _companySettings!.companyName,
            companyInformations: _companySettings!.companyInformations,
            externalReportLayout: layout,
            emailPrimaryColor: _companySettings!.emailPrimaryColor,
            emailSecondaryColor: _companySettings!.emailSecondaryColor,
            isRootCompany: _companySettings!.isRootCompany,
            activeUserCount: _companySettings!.activeUserCount,
            languageCount: _companySettings!.languageCount,
            companyCount: _companySettings!.companyCount,
          );
        }
        
        // Persist the layout selection locally
        await _persistLayoutSelection(layout);
        
        // Add a small delay to ensure Odoo has processed the change
        await Future.delayed(const Duration(milliseconds: 500));
        
        // Reload current layout from Odoo to confirm the change
        await loadCurrentLayout();
        
        print('Layout updated successfully. Current layout: ${_currentLayout?.displayName} (ID: ${_currentLayout?.id})');
        
        // Force notify listeners to update UI immediately
        notifyListeners();
      }
      
      return success;
    } catch (e) {
      _error = e.toString();
      print('Error updating document layout: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Persist layout selection locally
  Future<void> _persistLayoutSelection(DocumentLayout layout) async {
    try {
      // Store the selected layout ID for persistence
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('selected_layout_id', layout.id);
      await prefs.setString('selected_layout_name', layout.name);
      await prefs.setString('selected_layout_display_name', layout.displayName);
    } catch (e) {
      print('Error persisting layout selection: $e');
    }
  }

  // Load persisted layout selection
  Future<void> _loadPersistedLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final layoutId = prefs.getInt('selected_layout_id');
      final layoutName = prefs.getString('selected_layout_name');
      final layoutDisplayName = prefs.getString('selected_layout_display_name');
      
      if (layoutId != null && layoutName != null && layoutDisplayName != null) {
        _currentLayout = DocumentLayout(
          id: layoutId,
          name: layoutName,
          displayName: layoutDisplayName,
        );
      }
    } catch (e) {
      print('Error loading persisted layout: $e');
    }
  }

  // Get company information for PDF generation
  Future<Map<String, dynamic>> getCompanyInfo() async {
    try {
      return await _apiService.getCompanyInfo();
    } catch (e) {
      print('Error getting company info: $e');
      return {
        'company_name': 'Your Company',
        'company_informations': '',
        'email_primary_color': '#875A7B',
        'email_secondary_color': '#010101',
      };
    }
  }

  // Initialize provider
  Future<void> initialize() async {
    // Load persisted layout first
    await _loadPersistedLayout();
    await loadCompanySettings();
    await loadAvailableLayouts();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Get layout by ID
  DocumentLayout? getLayoutById(int id) {
    try {
      return _availableLayouts.firstWhere((layout) => layout.id == id);
    } catch (e) {
      return null;
    }
  }

  // Check if layout is current
  bool isCurrentLayout(DocumentLayout layout) {
    return _currentLayout?.id == layout.id;
  }

  // Get layout preview data
  Map<String, dynamic> getLayoutPreviewData(DocumentLayout layout) {
    return {
      'layout_name': layout.name,
      'display_name': layout.displayName,
      'description': layout.description ?? 'No description available',
      'is_current': isCurrentLayout(layout),
      'preview_available': true,
    };
  }
}

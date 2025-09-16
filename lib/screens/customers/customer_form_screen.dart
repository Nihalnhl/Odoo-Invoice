import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/odoo_api_service.dart';
import '../../widgets/image_widget.dart';
import '../../widgets/form_text_field.dart';
import '../../widgets/modern_form_card.dart';
import '../../widgets/modern_avatar_picker.dart';
import '../../widgets/modern_switch_tile.dart';
import '../../widgets/modern_action_button.dart';

class CustomerFormScreen extends StatefulWidget {
  final Map<String, dynamic>? customer;
  final bool isEditing;

  const CustomerFormScreen({
    Key? key,
    this.customer,
    this.isEditing = false,
  }) : super(key: key);

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final OdooApiService _apiService = OdooApiService();
  
  // Form controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _mobileController = TextEditingController();
  final _vatController = TextEditingController();
  final _streetController = TextEditingController();
  final _street2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _zipController = TextEditingController();
  final _websiteController = TextEditingController();
  final _commentController = TextEditingController();
  
  bool _isCompany = false;
  bool _isSupplier = false;
  bool _isCustomer = true;
  bool _isLoading = false;
  String _error = '';
  String? _selectedImageBase64;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.customer != null) {
      _populateForm();
    }
  }

  void _populateForm() {
    final customer = widget.customer!;
    _nameController.text = customer['name']?.toString() ?? '';
    _emailController.text = customer['email']?.toString() ?? '';
    _phoneController.text = customer['phone']?.toString() ?? '';
    _mobileController.text = customer['mobile']?.toString() ?? '';
    _vatController.text = customer['vat']?.toString() ?? '';
    _streetController.text = customer['street']?.toString() ?? '';
    _street2Controller.text = customer['street2']?.toString() ?? '';
    _cityController.text = customer['city']?.toString() ?? '';
    _zipController.text = customer['zip']?.toString() ?? '';
    _websiteController.text = customer['website']?.toString() ?? '';
    _commentController.text = customer['comment']?.toString() ?? '';
    
    _isCompany = customer['is_company'] == true;
    _isSupplier = customer['supplier_rank'] != null && customer['supplier_rank'] > 0;
    _isCustomer = customer['customer_rank'] != null && customer['customer_rank'] > 0;
    _selectedImageBase64 = customer['image_128']?.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _mobileController.dispose();
    _vatController.dispose();
    _streetController.dispose();
    _street2Controller.dispose();
    _cityController.dispose();
    _zipController.dispose();
    _websiteController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark 
          ? const Color(0xFF0A0A0A) 
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          widget.customer == null ? 'Add Customer' : 'Edit Customer',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          if (widget.isEditing)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Delete',
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.red),
                ),
                onPressed: _showDeleteDialog,
              ),
            ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: IconButton(
              tooltip: 'Save',
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.check_circle_outline, color: theme.primaryColor),
              ),
              onPressed: _saveCustomer,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Saving customer...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Error message
                    if (_error.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade600),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _error,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Avatar section
                    Center(
                      child: ModernAvatarPicker(
                        imageBase64: _selectedImageBase64,
                        fallbackText: _nameController.text.isNotEmpty 
                            ? _nameController.text 
                            : 'Customer',
                        size: 140,
                        onTap: _pickImage,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Customer Type Settings
                    ModernFormCard(
                      title: 'Customer Type',
                      icon: Icons.badge_outlined,
                      children: [
                        ModernSwitchTile(
                          title: 'Is a Company',
                          subtitle: 'Check if this contact is a company',
                          value: _isCompany,
                          onChanged: (value) => setState(() => _isCompany = value),
                          icon: Icons.business_outlined,
                        ),
                        ModernSwitchTile(
                          title: 'Is a Customer',
                          subtitle: 'Check to set as customer',
                          value: _isCustomer,
                          onChanged: (value) => setState(() => _isCustomer = value),
                          icon: Icons.person_outline,
                        ),
                        ModernSwitchTile(
                          title: 'Is a Vendor',
                          subtitle: 'Check to set as vendor',
                          value: _isSupplier,
                          onChanged: (value) => setState(() => _isSupplier = value),
                          icon: Icons.store_outlined,
                        ),
                      ],
                    ),

                    // Basic Information
                    ModernFormCard(
                      title: 'Basic Information',
                      icon: Icons.info_outline,
                      children: [
                        FormTextField(
                          controller: _nameController,
                          label: 'Full Name',
                          prefixIcon: Icons.person_rounded,
                          required: true,
                          onChanged: (value) => setState(() {}),
                          helperText: 'Enter the customer\'s full name',
                        ),
                        const SizedBox(height: 24),
                        FormTextField(
                          controller: _emailController,
                          label: 'Email Address',
                          prefixIcon: Icons.email_rounded,
                          keyboardType: TextInputType.emailAddress,
                          helperText: 'Primary email for communication',
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: FormTextField(
                                controller: _phoneController,
                                label: 'Phone',
                                prefixIcon: Icons.phone_rounded,
                                keyboardType: TextInputType.phone,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _mobileController,
                                label: 'Mobile',
                                prefixIcon: Icons.smartphone_rounded,
                                keyboardType: TextInputType.phone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: FormTextField(
                                controller: _vatController,
                                label: 'Tax ID',
                                prefixIcon: Icons.receipt_long_rounded,
                                helperText: 'VAT or tax identification',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _websiteController,
                                label: 'Website',
                                prefixIcon: Icons.language_rounded,
                                keyboardType: TextInputType.url,
                                helperText: 'Company website URL',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Address Information
                    ModernFormCard(
                      title: 'Address Information',
                      icon: Icons.location_on_outlined,
                      accentColor: Colors.orange,
                      children: [
                        FormTextField(
                          controller: _streetController,
                          label: 'Street Address',
                          prefixIcon: Icons.home_rounded,
                          helperText: 'Primary street address',
                        ),
                        const SizedBox(height: 24),
                        FormTextField(
                          controller: _street2Controller,
                          label: 'Street Address 2',
                          prefixIcon: Icons.home_work_rounded,
                          helperText: 'Apartment, suite, or building',
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: FormTextField(
                                controller: _cityController,
                                label: 'City',
                                prefixIcon: Icons.location_city_rounded,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _zipController,
                                label: 'ZIP Code',
                                prefixIcon: Icons.markunread_mailbox_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Notes
                    ModernFormCard(
                      title: 'Additional Notes',
                      icon: Icons.notes_rounded,
                      accentColor: Colors.purple,
                      children: [
                        FormTextField(
                          controller: _commentController,
                          label: 'Internal Notes',
                          prefixIcon: Icons.note_alt_rounded,
                          maxLines: 4,
                          helperText: 'Private notes about this customer',
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }


  Widget _buildBottomBar() {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (widget.isEditing)
              Expanded(
                child: ModernActionButton(
                  label: 'Delete Customer',
                  icon: Icons.delete_outline_rounded,
                  onPressed: _showDeleteDialog,
                  isPrimary: false,
                  isDestructive: true,
                  isLoading: _isLoading,
                ),
              ),
            if (widget.isEditing) const SizedBox(width: 16),
            Expanded(
              flex: widget.isEditing ? 2 : 1,
              child: ModernActionButton(
                label: widget.isEditing ? 'Update Customer' : 'Create Customer',
                icon: widget.isEditing ? Icons.update_rounded : Icons.add_rounded,
                onPressed: _saveCustomer,
                isPrimary: true,
                isLoading: _isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final customerData = {
        'name': _nameController.text,
        'email': _emailController.text.isEmpty ? false : _emailController.text,
        'phone': _phoneController.text.isEmpty ? false : _phoneController.text,
        'mobile': _mobileController.text.isEmpty ? false : _mobileController.text,
        'vat': _vatController.text.isEmpty ? false : _vatController.text,
        'street': _streetController.text.isEmpty ? false : _streetController.text,
        'street2': _street2Controller.text.isEmpty ? false : _street2Controller.text,
        'city': _cityController.text.isEmpty ? false : _cityController.text,
        'zip': _zipController.text.isEmpty ? false : _zipController.text,
        'website': _websiteController.text.isEmpty ? false : _websiteController.text,
        'comment': _commentController.text.isEmpty ? false : _commentController.text,
        'is_company': _isCompany,
        'customer_rank': _isCustomer ? 1 : 0,
        'supplier_rank': _isSupplier ? 1 : 0,
      };

      // Add image if selected
      if (_selectedImageBase64 != null && _selectedImageBase64!.isNotEmpty) {
        customerData['image_128'] = _selectedImageBase64!;
      }

      if (widget.isEditing && widget.customer != null) {
        // Update existing customer
        await _apiService.write('res.partner', [widget.customer!['id']], customerData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Customer updated successfully')),
          );
        }
      } else {
        // Create new customer
        await _apiService.create('res.partner', customerData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Customer created successfully')),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to save customer: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Customer'),
        content: const Text('Are you sure you want to delete this customer? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _deleteCustomer,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCustomer() async {
    Navigator.pop(context); // Close dialog
    
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      await _apiService.unlink('res.partner', [widget.customer!['id']]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer deleted successfully')),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to delete customer: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Photo Library'),
                onTap: () {
                  Navigator.of(context).pop();
                  _getImageFromSource(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _getImageFromSource(ImageSource.camera);
                },
              ),
              if (_selectedImageBase64 != null && _selectedImageBase64!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete),
                  title: const Text('Remove Photo'),
                  onTap: () {
                    Navigator.of(context).pop();
                    setState(() {
                      _selectedImageBase64 = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _getImageFromSource(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        final File imageFile = File(pickedFile.path);
        final List<int> imageBytes = await imageFile.readAsBytes();
        final String base64Image = base64Encode(imageBytes);
        
        setState(() {
          _selectedImageBase64 = base64Image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
        );
      }
    }
  }
}

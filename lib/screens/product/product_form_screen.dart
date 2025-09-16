import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/odoo_api_service.dart';
import '../../widgets/image_widget.dart';
import '../../widgets/form_text_field.dart';
import '../../widgets/modern_form_card.dart';
import '../../widgets/modern_switch_tile.dart';
import '../../widgets/form_dropdown_field.dart';
import '../../widgets/modern_action_button.dart';

class ProductFormScreen extends StatefulWidget {
  final Map<String, dynamic>? product;
  final bool isEditing;

  const ProductFormScreen({
    Key? key,
    this.product,
    this.isEditing = false,
  }) : super(key: key);

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final OdooApiService _apiService = OdooApiService();
  
  // Form controllers
  final _nameController = TextEditingController();
  final _defaultCodeController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _listPriceController = TextEditingController();
  final _standardPriceController = TextEditingController();
  final _weightController = TextEditingController();
  final _volumeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _descriptionSaleController = TextEditingController();
  final _descriptionPurchaseController = TextEditingController();
  

  String _productType = 'consu';
  bool _saleOk = true;
  bool _purchaseOk = true;

  bool _isLoading = false;
  String _error = '';
  String? _imageBase64;
  File? _selectedImageFile;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _populateForm();
    }
  }

  void _populateForm() {
    final product = widget.product!;
    _nameController.text = product['name']?.toString() ?? '';
    _defaultCodeController.text = product['default_code']?.toString() ?? '';
    _barcodeController.text = product['barcode']?.toString() ?? '';
    _listPriceController.text = product['list_price']?.toString() ?? '0.0';
    _standardPriceController.text = product['standard_price']?.toString() ?? '0.0';
    _weightController.text = product['weight']?.toString() ?? '0.0';
    _volumeController.text = product['volume']?.toString() ?? '0.0';
    _descriptionController.text = product['description']?.toString() ?? '';
    _descriptionSaleController.text = product['description_sale']?.toString() ?? '';
    _descriptionPurchaseController.text = product['description_purchase']?.toString() ?? '';
    
    _productType = product['type']?.toString() ?? 'consu';
    _saleOk = product['sale_ok'] == true;
    _purchaseOk = product['purchase_ok'] == true;

    // Debug logging for product images
    print('ProductForm: Loading product ${product['name']}');
    print('ProductForm: image_128=${product['image_128'] != null ? 'present' : 'null'}');
    print('ProductForm: image_256=${product['image_256'] != null ? 'present' : 'null'}');
    print('ProductForm: image_512=${product['image_512'] != null ? 'present' : 'null'}');
    print('ProductForm: image_1024=${product['image_1024'] != null ? 'present' : 'null'}');
    print('ProductForm: image=${product['image'] != null ? 'present' : 'null'}');

    // Try different image fields in order of preference
    _imageBase64 = product['image_128']?.toString() ??
                   product['image_256']?.toString() ??
                   product['image_512']?.toString() ??
                   product['image_1024']?.toString() ??
                   product['image']?.toString();

    print('ProductForm: Selected image field: ${_imageBase64 != null ? 'found' : 'none'}');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _defaultCodeController.dispose();
    _barcodeController.dispose();
    _listPriceController.dispose();
    _standardPriceController.dispose();
    _weightController.dispose();
    _volumeController.dispose();
    _descriptionController.dispose();
    _descriptionSaleController.dispose();
    _descriptionPurchaseController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      
      if (image != null) {
        setState(() {
          _selectedImageFile = File(image.path);
        });
        
        // Convert to base64
        final bytes = await _selectedImageFile!.readAsBytes();
        final base64String = base64Encode(bytes);
        
        setState(() {
          _imageBase64 = base64String;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      
      if (image != null) {
        setState(() {
          _selectedImageFile = File(image.path);
        });
        
        // Convert to base64
        final bytes = await _selectedImageFile!.readAsBytes();
        final base64String = base64Encode(bytes);
        
        setState(() {
          _imageBase64 = base64String;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error taking photo: $e')),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _imageBase64 = null;
      _selectedImageFile = null;
    });
  }

  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _takePhoto();
                },
              ),
              if (_imageBase64 != null)
                ListTile(
                  leading: const Icon(Icons.delete),
                  title: const Text('Remove Image'),
                  onTap: () {
                    Navigator.pop(context);
                    _removeImage();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark 
          ? const Color(0xFF0A0A0A) 
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          widget.product == null ? 'Add Product' : 'Edit Product',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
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
              onPressed: _saveProduct,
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
                    'Saving product...',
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

                    // Product Image section
                    Center(
                      child: _buildProductImagePicker(theme),
                    ),
                    const SizedBox(height: 32),

                    // Product Settings
                    ModernFormCard(
                      title: 'Product Settings',
                      icon: Icons.tune_rounded,
                      children: [
                        FormDropdownField<String>(
                          label: 'Product Type',
                          prefixIcon: Icons.category_rounded,
                          value: _productType,
                          items: const [
                            DropdownMenuItem(value: 'consu', child: Text('Consumable')),
                            DropdownMenuItem(value: 'service', child: Text('Service')),
                            DropdownMenuItem(value: 'product', child: Text('Storable Product')),
                          ],
                          onChanged: (value) => setState(() => _productType = value!),
                          hintText: 'Select how this item is handled',
                          helperText: 'Choose the type that defines how this product is managed',
                          required: true,
                        ),
                        const SizedBox(height: 20),
                        ModernSwitchTile(
                          title: 'Can be Sold',
                          subtitle: 'Check to sell this product to customers',
                          value: _saleOk,
                          onChanged: (value) => setState(() => _saleOk = value),
                          icon: Icons.storefront_rounded,
                        ),
                        ModernSwitchTile(
                          title: 'Can be Purchased',
                          subtitle: 'Check to buy this product from vendors',
                          value: _purchaseOk,
                          onChanged: (value) => setState(() => _purchaseOk = value),
                          icon: Icons.shopping_cart_rounded,
                        ),
                      ],
                    ),

                    // General Information
                    ModernFormCard(
                      title: 'General Information',
                      icon: Icons.info_outline_rounded,
                      children: [
                        FormTextField(
                          controller: _nameController,
                          label: 'Product Name',
                          prefixIcon: Icons.inventory_2_rounded,
                          required: true,
                          helperText: 'Enter the product display name',
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: FormTextField(
                                controller: _defaultCodeController,
                                label: 'Internal Reference',
                                prefixIcon: Icons.qr_code_rounded,
                                helperText: 'SKU or product code',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _barcodeController,
                                label: 'Barcode',
                                prefixIcon: Icons.qr_code_scanner_rounded,
                                helperText: 'Product barcode',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Pricing Information
                    ModernFormCard(
                      title: 'Pricing Information',
                      icon: Icons.price_change_outlined,
                      accentColor: Colors.green,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FormTextField(
                                controller: _listPriceController,
                                label: 'Sales Price',
                                prefixIcon: Icons.attach_money_rounded,
                                keyboardType: TextInputType.number,
                                required: true,
                                helperText: 'Customer selling price',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _standardPriceController,
                                label: 'Cost Price',
                                prefixIcon: Icons.money_off_rounded,
                                keyboardType: TextInputType.number,
                                helperText: 'Product cost/purchase price',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Physical Properties
                    ModernFormCard(
                      title: 'Physical Properties',
                      icon: Icons.straighten_rounded,
                      accentColor: Colors.blue,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FormTextField(
                                controller: _weightController,
                                label: 'Weight (kg)',
                                prefixIcon: Icons.fitness_center_rounded,
                                keyboardType: TextInputType.number,
                                helperText: 'Product weight in kilograms',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: FormTextField(
                                controller: _volumeController,
                                label: 'Volume (m³)',
                                prefixIcon: Icons.view_in_ar_rounded,
                                keyboardType: TextInputType.number,
                                helperText: 'Product volume in cubic meters',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Descriptions
                    ModernFormCard(
                      title: 'Product Descriptions',
                      icon: Icons.notes_rounded,
                      accentColor: Colors.purple,
                      children: [
                        FormTextField(
                          controller: _descriptionController,
                          label: 'Internal Notes',
                          prefixIcon: Icons.note_alt_rounded,
                          maxLines: 3,
                          helperText: 'Private notes for internal use',
                        ),
                        const SizedBox(height: 24),
                        FormTextField(
                          controller: _descriptionSaleController,
                          label: 'Sales Description',
                          prefixIcon: Icons.description_rounded,
                          maxLines: 3,
                          helperText: 'Description shown to customers',
                        ),
                        const SizedBox(height: 24),
                        FormTextField(
                          controller: _descriptionPurchaseController,
                          label: 'Purchase Description',
                          prefixIcon: Icons.shopping_cart_rounded,
                          maxLines: 3,
                          helperText: 'Description for vendor purchases',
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

  Widget _buildProductImagePicker(ThemeData theme) {
    return GestureDetector(
      onTap: _showImagePicker,
      child: Container(
        width: 160,
        height: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              theme.primaryColor.withOpacity(0.1),
              theme.primaryColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: theme.primaryColor.withOpacity(0.2),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.primaryColor.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: _imageBase64 != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(21),
                      child: OdooImageWidget(
                        base64Image: _imageBase64!,
                        width: 154,
                        height: 154,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_rounded,
                          size: 60,
                          color: theme.primaryColor,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add Photo',
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
            ),
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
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
                  label: 'Delete Product',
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
                label: widget.isEditing ? 'Update Product' : 'Create Product',
                icon: widget.isEditing ? Icons.update_rounded : Icons.add_rounded,
                onPressed: _saveProduct,
                isPrimary: true,
                isLoading: _isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final productData = {
        'name': _nameController.text,
        'default_code': _defaultCodeController.text.isEmpty ? false : _defaultCodeController.text,
        'barcode': _barcodeController.text.isEmpty ? false : _barcodeController.text,
        'list_price': double.tryParse(_listPriceController.text) ?? 0.0,
        'standard_price': double.tryParse(_standardPriceController.text) ?? 0.0,
        'weight': double.tryParse(_weightController.text) ?? 0.0,
        'volume': double.tryParse(_volumeController.text) ?? 0.0,
        'description': _descriptionController.text.isEmpty ? false : _descriptionController.text,
        'description_sale': _descriptionSaleController.text.isEmpty ? false : _descriptionSaleController.text,
        'description_purchase': _descriptionPurchaseController.text.isEmpty ? false : _descriptionPurchaseController.text,
        'type': _productType,
        'sale_ok': _saleOk,
        'purchase_ok': _purchaseOk,
        'image_128': _imageBase64 ?? false,
      };

      if (widget.isEditing && widget.product != null) {
        // Update existing product
        await _apiService.write('product.product', [widget.product!['id']], productData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product updated successfully')),
          );
        }
      } else {
        // Create new product
        await _apiService.create('product.product', productData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product created successfully')),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to save product: ${e.toString()}';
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
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _deleteProduct,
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

  Future<void> _deleteProduct() async {
    Navigator.pop(context); // Close dialog
    
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      await _apiService.unlink('product.product', [widget.product!['id']]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product deleted successfully')),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to delete product: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

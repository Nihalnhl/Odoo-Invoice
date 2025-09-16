import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/shimmer_loading.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormBuilderState>();

  bool _hasNonEmpty(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key)) return false;
    final v = map[key];
    if (v == null) return false;
    if (v is String) return v.trim().isNotEmpty;
    return true;
  }

  bool _anyNonEmpty(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      if (_hasNonEmpty(map, k)) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().loadProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            onPressed: () {
              // Settings action
            },
            icon: const Icon(
              Icons.more_vert,
              color: Colors.black,
            ),
          ),
        ],
      ),
      body: Consumer<ProfileProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.profile == null) {
            return const ProfileShimmerLoading();
          }

          final profile = provider.profile ?? {};
          final showAccountExtras = _hasNonEmpty(profile, 'tz') || _hasNonEmpty(profile, 'lang');
          final showContact = (profile['partner_id'] != null) &&
              _anyNonEmpty(profile, ['phone', 'mobile', 'website', 'job_title']);
          final showAddress = (profile['partner_id'] != null) &&
              _anyNonEmpty(profile, [
                'street', 'street2', 'city', 'zip', 'state_name', 'country_name',
              ]);

          final currentTz = profile['tz']?.toString();
          final currentLang = profile['lang']?.toString();
          final currentCountry = profile['country_id'] as int?;
          final currentState = profile['state_id'] as int?;

          return SingleChildScrollView(
            child: FormBuilder(
              key: _formKey,
              child: Column(
                children: [
                  // Profile Header Section
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                    child: Column(
                      children: [
                        // Clean Avatar Design
                        _buildCleanAvatar(profile['image_128'] as String?),
                        const SizedBox(height: 16),
                        if (_hasNonEmpty(profile, 'name'))
                          Text(
                            profile['name']!.toString(),
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        const SizedBox(height: 8),
                        if (_hasNonEmpty(profile, 'login'))
                          Text(
                            profile['login']!.toString(),
                            style: TextStyle(
                              color: AppTheme.textLight,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ),
                  ),

                  // Content with Clean Spacing
                  const SizedBox(height: 24),

                  // Account Information Section
                  _buildCleanSection(
                    context,
                    'Account Information',
                    Icons.person_outline,
                    [
                      _buildCleanTextField(
                        name: 'name',
                        labelText: 'Full Name',
                        prefixIcon: Icons.person_outline,
                        initialValue: profile['name']?.toString() ?? '',
                        validator: FormBuilderValidators.required(),
                      ),
                      _buildCleanTextField(
                        name: 'email',
                        labelText: 'Email Address',
                        prefixIcon: Icons.email_outlined,
                        initialValue: profile['email']?.toString() ?? '',
                        validator: FormBuilderValidators.compose([
                          FormBuilderValidators.required(),
                          FormBuilderValidators.email(),
                        ]),
                      ),
                      if (showAccountExtras)
                        Row(
                          children: [
                            if (_hasNonEmpty(profile, 'tz'))
                              Expanded(
                                child: _buildCleanDropdown<String>(
                                  name: 'tz',
                                  labelText: 'Timezone',
                                  prefixIcon: Icons.schedule_outlined,
                                  initialValue: provider.timezones.any((t) => t['value'] == currentTz)
                                      ? currentTz
                                      : null,
                                  items: provider.timezones
                                      .map((t) => DropdownMenuItem<String>(
                                            value: t['value'],
                                            child: Text(t['label'] ?? ''),
                                          ))
                                      .toList(),
                                ),
                              ),
                            if (_hasNonEmpty(profile, 'tz')) const SizedBox(width: 12),
                            if (_hasNonEmpty(profile, 'lang'))
                              Expanded(
                                child: _buildCleanDropdown<String>(
                                  name: 'lang',
                                  labelText: 'Language',
                                  prefixIcon: Icons.language_outlined,
                                  initialValue: provider.languages.any((l) => l['value'] == currentLang)
                                      ? currentLang
                                      : null,
                                  items: provider.languages
                                      .map((l) => DropdownMenuItem<String>(
                                            value: l['value'],
                                            child: Text(l['label'] ?? ''),
                                          ))
                                      .toList(),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),

                  // Contact Details Section
                  _buildCleanSection(
                    context,
                    'Contact Details',
                    Icons.contact_phone_outlined,
                    [
                      Row(
                        children: [
                          Expanded(
                            child: _buildCleanTextField(
                              name: 'phone',
                              labelText: 'Phone',
                              prefixIcon: Icons.phone_outlined,
                              initialValue: profile['phone']?.toString() ?? '',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildCleanTextField(
                              name: 'mobile',
                              labelText: 'Mobile',
                              prefixIcon: Icons.smartphone_outlined,
                              initialValue: profile['mobile']?.toString() ?? '',
                            ),
                          ),
                        ],
                      ),
                      _buildCleanTextField(
                        name: 'website',
                        labelText: 'Website',
                        prefixIcon: Icons.public_outlined,
                        initialValue: profile['website']?.toString() ?? '',
                      ),
                      _buildCleanTextField(
                        name: 'job_title',
                        labelText: 'Job Title',
                        prefixIcon: Icons.work_outline,
                        initialValue: profile['job_title']?.toString() ?? '',
                      ),
                    ],
                  ),

                  // Address Section
                  _buildCleanSection(
                    context,
                    'Address',
                    Icons.location_on_outlined,
                    [
                      _buildCleanTextField(
                        name: 'street',
                        labelText: 'Street Address',
                        prefixIcon: Icons.home_outlined,
                        initialValue: profile['street']?.toString() ?? '',
                      ),
                      _buildCleanTextField(
                        name: 'street2',
                        labelText: 'Street Address 2',
                        prefixIcon: Icons.home_work_outlined,
                        initialValue: profile['street2']?.toString() ?? '',
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _buildCleanTextField(
                              name: 'city',
                              labelText: 'City',
                              prefixIcon: Icons.location_city_outlined,
                              initialValue: profile['city']?.toString() ?? '',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildCleanTextField(
                              name: 'zip',
                              labelText: 'ZIP Code',
                              prefixIcon: Icons.local_post_office_outlined,
                              initialValue: profile['zip']?.toString() ?? '',
                            ),
                          ),
                        ],
                      ),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCleanDropdown<int>(
                                    name: 'state_id',
                                    labelText: 'State',
                                    prefixIcon: Icons.map_outlined,
                                    initialValue: provider.states.any((s) => s['id'] == currentState)
                                        ? currentState
                                        : null,
                                    items: provider.states
                                        .map((s) => DropdownMenuItem<int>(
                                              value: s['id'] as int,
                                              child: Text((s['name'] ?? '').toString()),
                                            ))
                                        .toList(),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCleanDropdown<int>(
                                    name: 'country_id',
                                    labelText: 'Country',
                                    prefixIcon: Icons.flag_outlined,
                                    initialValue: provider.countries.any((c) => c['id'] == currentCountry)
                                        ? currentCountry
                                        : null,
                                    items: provider.countries
                                        .map((c) => DropdownMenuItem<int>(
                                              value: c['id'] as int,
                                              child: Text((c['name'] ?? '').toString()),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        context.read<ProfileProvider>().loadStatesForCountry(val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                  // Clean Save Button
                  Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: provider.isLoading
                                ? null
                                : () async {
                                    if (_formKey.currentState?.saveAndValidate() ?? false) {
                                      final data = _formKey.currentState!.value;
                                      final ok = await provider.updateProfile(
                                        name: data['name'],
                                        email: data['email'],
                                        tz: data['tz'],
                                        lang: data['lang'],
                                        phone: data.containsKey('phone') ? data['phone'] : null,
                                        mobile: data.containsKey('mobile') ? data['mobile'] : null,
                                        website: data.containsKey('website') ? data['website'] : null,
                                        jobTitle: data.containsKey('job_title') ? data['job_title'] : null,
                                        street: data.containsKey('street') ? data['street'] : null,
                                        street2: data.containsKey('street2') ? data['street2'] : null,
                                        city: data.containsKey('city') ? data['city'] : null,
                                        zip: data.containsKey('zip') ? data['zip'] : null,
                                        vat: data.containsKey('vat') ? data['vat'] : null,
                                        countryId: data['country_id'],
                                        stateId: data['state_id'],
                                      );
                                      if (ok && mounted) {
                                        _showSuccessSnackBar(context);
                                      } else if (!ok && mounted) {
                                        _showErrorSnackBar(context, provider.error ?? 'Update failed');
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.vivaMagenta,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: provider.isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Save Changes',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
        },
      ),
    );
  }

  // Clean UI Components
  Widget _buildCleanSection(BuildContext context, String title, IconData icon, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Clean Section Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey.withOpacity(0.1),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: AppTheme.vivaMagenta,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          // Section Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: children.isEmpty
                  ? []
                  : () {
                      final expandedList = children.expand((widget) => [widget, const SizedBox(height: 16)]).toList();
                      if (expandedList.isNotEmpty) {
                        expandedList.removeLast();
                      }
                      return expandedList;
                    }(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCleanTextField({
    required String name,
    required String labelText,
    required IconData prefixIcon,
    required String initialValue,
    FormFieldValidator<String>? validator,
  }) {
    return CustomTextField(
      name: name,
      labelText: labelText,
      prefixIcon: prefixIcon,
      initialValue: initialValue,
      validator: validator,
    );
  }

  Widget _buildCleanDropdown<T>({
    required String name,
    required String labelText,
    required IconData prefixIcon,
    required T? initialValue,
    required List<DropdownMenuItem<T>> items,
    ValueChanged<T?>? onChanged,
  }) {
    return FormBuilderDropdown<T>(
      name: name,
      initialValue: initialValue,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: labelText,
        prefixIcon: Icon(prefixIcon, color: AppTheme.vivaMagenta),
        filled: true,
        fillColor: const Color(0xFFF8F9FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppTheme.vivaMagenta,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      style: const TextStyle(
        color: AppTheme.textDark,
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      dropdownColor: Colors.white,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
    );
  }

  Widget _buildCleanAvatar(String? imageBase64) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.grey.withOpacity(0.1),
        border: Border.all(
          color: AppTheme.vivaMagenta.withOpacity(0.2),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: imageBase64 != null && imageBase64.isNotEmpty
            ? Image.memory(
                base64Decode(imageBase64),
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.person,
                    size: 40,
                    color: AppTheme.textLight,
                  );
                },
              )
            : Icon(
                Icons.person,
                size: 40,
                color: AppTheme.textLight,
              ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.vivaMagenta),
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Loading Profile...',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Profile updated successfully'),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(error),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}


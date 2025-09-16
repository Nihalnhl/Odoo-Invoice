import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:provider/provider.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../services/odoo_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dropdown.dart';
import '../main_app_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormBuilderState>();
  final _serverUrlController = TextEditingController();
  final _databaseController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showAdvanced = false;
  bool _rememberConfig = false;
  List<Map<String, String>> _savedConfigs = [];
  List<String> _availableDatabases = [];
  String? _selectedDatabase;
  bool _isFetchingDatabases = false;
  Timer? _dbFetchDebounce;
  AnimationController? _animationController;
  Animation<double>? _fadeAnimation;
  String? _databaseError;
  String? _loginError;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController!,
      curve: Curves.easeInOut,
    );
    _animationController!.forward();
    _loadSavedConfigurations();
    _setDefaultValues();
    _serverUrlController.addListener(_onServerUrlChanged);
  }

  void _setDefaultValues() {
    _serverUrlController.text = '';
    _databaseController.text = '';
    _showAdvanced = true;
  }

  Future<void> _loadSavedConfigurations() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final configs = await authProvider.getSavedConfigurations();
    setState(() {
      _savedConfigs = configs;
    });
  }

  void _selectConfiguration(String configName) {
    final config = _savedConfigs.firstWhere((config) => config['name'] == configName);
    setState(() {
      _serverUrlController.text = config['url'] ?? '';
      _databaseController.text = config['database'] ?? '';
    });
  }

  Future<void> _fetchDatabases() async {
    final serverUrl = _serverUrlController.text.trim();
    if (serverUrl.isEmpty) return;

    setState(() {
      _isFetchingDatabases = true;
      _availableDatabases.clear();
      _selectedDatabase = null;
    });

    try {
      final databases = await OdooApiService.getDatabases(serverUrl);
      setState(() {
        _availableDatabases = databases;
        // Auto-select first database if available
        if (_availableDatabases.isNotEmpty) {
          _selectedDatabase = _availableDatabases.first;
          _databaseController.text = _selectedDatabase!;
        }
        _isFetchingDatabases = false;
      });
    } catch (e) {
      setState(() {
        _isFetchingDatabases = false;
        _availableDatabases.clear();
        _selectedDatabase = null;
        _databaseError = 'Failed to fetch databases: ${e.toString()}';
      });
    }
  }

  Future<void> _login() async {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final serverUrl = _serverUrlController.text.trim();
      final database = (_selectedDatabase ?? _databaseController.text).trim();
      final username = _usernameController.text.trim();
      final password = _passwordController.text;
      final success = await authProvider.login(
        serverUrl, database, username, password,
      );
      if (success) {
        if (_rememberConfig) {
          await authProvider.saveConfiguration(
            'Custom Config', serverUrl, database,
          );
        }
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const MainAppScreen()),
          );
        }
      } else {
        setState(() {
          _loginError = 'Incorrect email or password';
        });
      }
    } else {
      setState(() {
        _loginError = 'Please fill all required fields';
      });
    }
  }

  void _onServerUrlChanged() {
    final url = _serverUrlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        _availableDatabases = [];
        _selectedDatabase = null;
        _databaseError = null;
      });
      return;
    }
    // Clear previous database selection when URL changes
    setState(() {
      _availableDatabases = [];
      _selectedDatabase = null;
      _databaseError = null;
    });
  }

  Future<void> _fetchDatabasesOnDemand() async {
    final url = _serverUrlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        _databaseError = 'Please enter a server URL first';
      });
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https')) || uri.host.isEmpty) {
      setState(() {
        _databaseError = 'Please enter a valid URL (http:// or https://)';
      });
      return;
    }

    setState(() {
      _isFetchingDatabases = true;
      _databaseError = null;
    });

    try {
      final dbs = await OdooApiService().listDatabasesForUrl(url);
      setState(() {
        _availableDatabases = dbs;
        if (_availableDatabases.isNotEmpty) {
          _selectedDatabase = _availableDatabases.first;
          _databaseController.text = _selectedDatabase ?? '';
        } else {
          _selectedDatabase = null;
          _databaseController.text = '';
          _databaseError = 'No databases found on this server';
        }
      });
    } catch (e) {
      setState(() {
        _availableDatabases = [];
        _selectedDatabase = null;
        _databaseError = 'Failed to fetch databases: ${e.toString()}';
      });
    } finally {
      if (mounted) setState(() => _isFetchingDatabases = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/loginbg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 32,right: 16,top: 0,bottom: 50),
              child: _fadeAnimation != null ? FadeTransition(
                opacity: _fadeAnimation!,
                child: _buildContent(),
              ) : _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      // mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Sign In',
          style: GoogleFonts.montserrat(
            fontSize: 32,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            CircleAvatar(
              radius: 18,
              backgroundImage: AssetImage('assets/mobo.png'),
            ), const SizedBox(width: 8),
            Text(
              'Billing App',
              style: GoogleFonts.montserrat(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'use proper information to continue',
          style: GoogleFonts.montserrat(
            fontSize: 15,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 50),
        FormBuilder(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _serverUrlController,
                name: 'server_url',
                // labelText: 'Server URL',
                hintText: 'Server URL',
                prefixIcon: HugeIcons.strokeRoundedServerStack01,
                validator: FormBuilderValidators.compose([
                  FormBuilderValidators.required(),
                  FormBuilderValidators.url(),
                ]),
                suffixIcon: HugeIcons.strokeRoundedArrowRight01,
                onSuffixIconPressed: _fetchDatabasesOnDemand,
                onChanged: (value) {
                  setState(() {
                    _databaseError = null; // Clear database error when URL changes
                    _loginError = null; // Clear login error when user types
                  });
                  _onServerUrlChanged();
                },
              ),
              const SizedBox(height: 16),
              CustomDropdownField(
                name: 'database',
                // labelText: 'Database',
                hintText: 'Select database',

                options: _availableDatabases,
                initialValue: _selectedDatabase,
                prefixIcon: HugeIcons.strokeRoundedDatabase01,
                validator: (val) {
                  if ((val == null || val.isEmpty) && _availableDatabases.isNotEmpty) {
                    return 'Select a database';
                  }
                  return null;
                },
                onChanged: (value) {
                  setState(() {
                    _selectedDatabase = value;
                    _databaseController.text = value ?? '';
                    _databaseError = null; // Clear error when user selects database
                  });
                },
              ),
              if (_isFetchingDatabases)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Fetching databases...',
                        style: GoogleFonts.montserrat(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              if (_databaseError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _databaseError!,
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _usernameController,
                name: 'username',
                // labelText: 'Email',
                hintText: 'Email',
                prefixIcon: HugeIcons.strokeRoundedMail01,
                validator: FormBuilderValidators.required(),
                onChanged: (value) {
                  setState(() {
                    _loginError = null; // Clear login error when user types
                  });
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _passwordController,
                name: 'password',
                // labelText: 'Password',
                hintText: 'Password',
                prefixIcon: HugeIcons.strokeRoundedLockPassword,
                obscureText: true,
                suffixIcon: HugeIcons.strokeRoundedViewOff,
                validator: FormBuilderValidators.required(),
                onChanged: (value) {
                  setState(() {
                    _loginError = null; // Clear login error when user types
                  });
                },
              ),
              if (_loginError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _loginError!,
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 32),
              Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  return CustomButton(
                    onPressed: authProvider.isLoading ? null : _login,
                    text: 'Sign In',
                    isLoading: authProvider.isLoading,
                    width: double.infinity,
                    backgroundColor: Colors.black,
                    textColor: Colors.white,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _animationController?.dispose();
    _serverUrlController.dispose();
    _databaseController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _dbFetchDebounce?.cancel();
    super.dispose();
  }
}
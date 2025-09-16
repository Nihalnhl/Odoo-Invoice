import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/odoo_api_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  final OdooApiService _apiService = OdooApiService();
  bool _sessionExpired = false;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get sessionExpired => _sessionExpired;
  bool get isAuthenticated => _user != null;

  // Login with Odoo credentials
  Future<bool> login(String serverUrl, String database, String username, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      // Initialize API service
      _apiService.initialize(serverUrl, database);
      
      // Authenticate
      final result = await _apiService.authenticate(username, password);
      
      if (result['success'] == true) {
        _user = UserModel(
          uid: result['uid'],
          username: username,
          name: _apiService.userInfo['name'] ?? username,
          serverUrl: serverUrl,
          database: database,
          sessionId: result['session_id'],
          context: _apiService.userInfo['context'] ?? {},
          profileImage: _apiService.userInfo['image_128'],
        );
        _sessionExpired = false;
        await _saveUserSession();
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        throw Exception('Login failed');
      }
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Auto login with saved credentials
  Future<bool> autoLogin() async {
    _setLoading(true);
    try {
      // First try restoring via OdooApiService stored auth (uid/password/session)
      try {
        final restored = await _apiService.restoreFromPrefs();
        if (restored) {
          final prefs = await SharedPreferences.getInstance();
          final uid = prefs.getInt('odoo_uid');
          if (uid != null) {
            try {
              // Fetch user details including full name and profile image from Odoo
              final userData = await _apiService.call('res.users', 'read', [uid], {'fields': ['name', 'login', 'image_128']});
              if (userData is List && userData.isNotEmpty) {
                final userInfo = userData[0] as Map<String, dynamic>;
                _user = UserModel(
                  uid: uid,
                  username: prefs.getString('odoo_username') ?? userInfo['login'] ?? '',
                  name: userInfo['name'] ?? userInfo['login'] ?? prefs.getString('odoo_username') ?? '',
                  serverUrl: prefs.getString('odoo_url') ?? '',
                  database: prefs.getString('odoo_database') ?? '',
                  sessionId: prefs.getString('odoo_session_id'),
                  context: {},
                  profileImage: userInfo['image_128'],
                );
              } else {
                // Fallback if API call fails
                _user = UserModel(
                  uid: uid,
                  username: prefs.getString('odoo_username') ?? '',
                  name: prefs.getString('odoo_username') ?? '',
                  serverUrl: prefs.getString('odoo_url') ?? '',
                  database: prefs.getString('odoo_database') ?? '',
                  sessionId: prefs.getString('odoo_session_id'),
                  context: {},
                  profileImage: null,
                );
              }
              _sessionExpired = false;
              _setLoading(false);
              notifyListeners();
              return true;
            } catch (_) {
              _sessionExpired = true;
              _setLoading(false);
              return false;
            }
          }
        }
      } catch (_) {
        // ignore and fallback
      }

      // Fallback to legacy saved user blob if present
      final prefs = await SharedPreferences.getInstance();
      final savedUser = prefs.getString('user_session');
      if (savedUser != null) {
        final userMap = Map<String, dynamic>.from(
          Uri.splitQueryString(savedUser).map((key, value) => MapEntry(key, value))
        );
        final serverUrl = userMap['serverUrl'];
        final database = userMap['database'];
        final username = userMap['username'];
        if (serverUrl != null && database != null && username != null) {
          _apiService.initialize(serverUrl, database);
          try {
            // Fetch fresh user data including full name and profile image
            final userData = await _apiService.call('res.users', 'read', [int.parse(userMap['uid'])], {'fields': ['name', 'login', 'image_128']});
            if (userData is List && userData.isNotEmpty) {
              final userInfo = userData[0] as Map<String, dynamic>;
              _user = UserModel(
                uid: int.parse(userMap['uid']),
                username: userMap['username'] ?? userInfo['login'] ?? '',
                name: userInfo['name'] ?? userInfo['login'] ?? userMap['username'] ?? '',
                serverUrl: serverUrl,
                database: database,
                sessionId: userMap['sessionId'],
                context: userMap['context'] ?? {},
                profileImage: userInfo['image_128'],
              );
            } else {
              // Fallback to saved data if API fails
              _user = UserModel.fromJson(userMap);
            }
            _sessionExpired = false;
            _setLoading(false);
            notifyListeners();
            return true;
          } catch (_) {
            await logout();
            _sessionExpired = true;
          }
        }
      }

      _setLoading(false);
      return false;
    } catch (e) {
      _sessionExpired = true;
      _setLoading(false);
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    await _apiService.logout();
    _user = null;
    _sessionExpired = false;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_session');
    
    notifyListeners();
  }

  // Save user session
  Future<void> _saveUserSession() async {
    if (_user != null) {
      final prefs = await SharedPreferences.getInstance();
      final userJson = _user!.toJson();
      await prefs.setString('user_session', Uri(queryParameters: 
        userJson.map((key, value) => MapEntry(key, value.toString()))
      ).query);
    }
  }

  // Get saved server configurations
  Future<List<Map<String, String>>> getSavedConfigurations() async {
    final prefs = await SharedPreferences.getInstance();
    final configs = prefs.getStringList('saved_configs') ?? [];
    
    return configs.map((config) {
      final parts = config.split('|');
      return {
        'name': parts.length > 0 ? parts[0] : '',
        'url': parts.length > 1 ? parts[1] : '',
        'database': parts.length > 2 ? parts[2] : '',
      };
    }).toList();
  }

  // Save server configuration
  Future<void> saveConfiguration(String name, String url, String database) async {
    final prefs = await SharedPreferences.getInstance();
    final configs = prefs.getStringList('saved_configs') ?? [];
    
    final newConfig = '$name|$url|$database';
    if (!configs.contains(newConfig)) {
      configs.add(newConfig);
      await prefs.setStringList('saved_configs', configs);
    }
  }

  // Remove saved configuration
  Future<void> removeConfiguration(String name, String url, String database) async {
    final prefs = await SharedPreferences.getInstance();
    final configs = prefs.getStringList('saved_configs') ?? [];
    
    final configToRemove = '$name|$url|$database';
    configs.remove(configToRemove);
    await prefs.setStringList('saved_configs', configs);
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Refresh user name and profile image from Odoo profile
  Future<void> refreshUserName() async {
    if (_user != null) {
      try {
        final userData = await _apiService.call('res.users', 'read', [_user!.uid], {'fields': ['name', 'login', 'image_128']});
        if (userData is List && userData.isNotEmpty) {
          final userInfo = userData[0] as Map<String, dynamic>;
          final newName = userInfo['name'] ?? userInfo['login'] ?? _user!.username;
          final newImage = userInfo['image_128'];

          bool needsUpdate = false;
          if (newName != _user!.name) {
            needsUpdate = true;
          }
          if (newImage != _user!.profileImage) {
            needsUpdate = true;
          }

          if (needsUpdate) {
            _user = _user!.copyWith(name: newName, profileImage: newImage);
            await _saveUserSession();
            notifyListeners();
            print('🔄 User data refreshed: ${newName}');
          }
        }
      } catch (e) {
        print('❌ Failed to refresh user data: $e');
      }
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

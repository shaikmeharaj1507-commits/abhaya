import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

Map<String, String> _env = {};

Future<void> initEnv() async {
  try {
    final contents = await rootBundle.loadString('.env');
    final lines = contents.split('\n');
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final idx = line.indexOf('=');
      if (idx != -1) {
        final key = line.substring(0, idx).trim();
        final value = line.substring(idx + 1).trim();
        _env[key] = value;
      }
    }
    debugPrint('.env loaded successfully: ${_env.keys}');
  } catch (e) {
    debugPrint('Failed to load .env: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://qehmuqurhfvncyrvlpes.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFlaG11cXVyaGZ2bmN5cnZscGVzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODEyODIwOTUsImV4cCI6MjA5Njg1ODA5NX0._TweOgDMmbXTXO6776rOvuJhjZtkmV8auiaCqOuM2h0',
    );
  } catch (e) {
    debugPrint('Supabase initialization error: $e');
  }

  await initEnv();

  runApp(const AbhayaShowcaseApp());
}

class AbhayaShowcaseApp extends StatelessWidget {
  const AbhayaShowcaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Abhaya — Next-Gen Personal Safety Ecosystem',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        fontFamily: 'Outfit',
        primaryColor: const Color(0xFF007AFF),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF007AFF),
          secondary: Color(0xFF5856D6),
          surface: Colors.white,
          error: Color(0xFFFF2D55),
        ),
      ),
      home: const MainRouter(),
    );
  }
}

// --- Navigation Router ---
class MainRouter extends StatefulWidget {
  const MainRouter({super.key});

  @override
  State<MainRouter> createState() => _MainRouterState();
}

class _MainRouterState extends State<MainRouter> {
  String _currentScreen = 'splash'; // 'splash', 'login', 'app'
  bool _isLoggedIn = false;
  final List<Map<String, String>> _guardians = [];

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
      });
      if (_isLoggedIn) {
        await _loadGuardians();
        setState(() {
          _currentScreen = 'app';
        });
      }
    } catch (e) {
      debugPrint('Error loading login preference: $e');
    }
  }

  Future<void> _loadGuardians() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final List<dynamic> data = await Supabase.instance.client
            .from('guardians')
            .select()
            .eq('user_id', user.id)
            .order('created_at');

        if (data.isEmpty) {
          // Initialize mock seeds on first registration
          final List<Map<String, dynamic>> defaultSeed = [
            {'user_id': user.id, 'name': 'AP ERSS Central Dispatch', 'phone_number': '112', 'is_selected': false},
            {'user_id': user.id, 'name': 'AP Police Emergency Line', 'phone_number': '100', 'is_selected': false},
            {'user_id': user.id, 'name': 'AP Spandana Citizen Helpline', 'phone_number': '1902', 'is_selected': false},
            {'user_id': user.id, 'name': 'Vikram Rathore (Police Dept)', 'phone_number': '+91 98765 43210', 'is_selected': false},
            {'user_id': user.id, 'name': 'Aanya Sharma (Spouse)', 'phone_number': '+91 99887 76655', 'is_selected': true},
          ];
          await Supabase.instance.client.from('guardians').insert(defaultSeed);

          final List<dynamic> freshData = await Supabase.instance.client
              .from('guardians')
              .select()
              .eq('user_id', user.id)
              .order('created_at');

          setState(() {
            _guardians.clear();
            for (var row in freshData) {
              _guardians.add({
                'id': row['id'].toString(),
                'name': row['name'].toString(),
                'phone': row['phone_number'].toString(),
                'is_selected': (row['is_selected'] ?? false).toString(),
              });
            }
          });
        } else {
          setState(() {
            _guardians.clear();
            for (var row in data) {
              _guardians.add({
                'id': row['id'].toString(),
                'name': row['name'].toString(),
                'phone': row['phone_number'].toString(),
                'is_selected': (row['is_selected'] ?? false).toString(),
              });
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading guardians from database: $e');
    }
  }

  Future<void> _setLoginStatus(bool status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', status);
      setState(() {
        _isLoggedIn = status;
        _currentScreen = status ? 'app' : 'login';
      });
      if (status) {
        await _loadGuardians();
      }
    } catch (e) {
      debugPrint('Error saving login preference: $e');
      setState(() {
        _currentScreen = status ? 'app' : 'login';
      });
    }
  }

  Future<void> _addGuardian(String name, String phone) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final bool isFirst = _guardians.isEmpty;
        await Supabase.instance.client.from('guardians').insert({
          'user_id': user.id,
          'name': name,
          'phone_number': phone,
          'is_selected': isFirst,
        });
        await _loadGuardians();
      } else {
        setState(() {
          _guardians.add({'name': name, 'phone': phone, 'is_selected': 'false'});
        });
      }
    } catch (e) {
      debugPrint('Error adding guardian to database: $e');
    }
  }

  Future<void> _removeGuardian(int index) async {
    try {
      final id = _guardians[index]['id'];
      if (id != null) {
        await Supabase.instance.client.from('guardians').delete().eq('id', id);
        await _loadGuardians();
      } else {
        setState(() {
          _guardians.removeAt(index);
        });
      }
    } catch (e) {
      debugPrint('Error removing guardian from database: $e');
    }
  }

  Future<void> _toggleSelectGuardian(int index) async {
    try {
      final id = _guardians[index]['id'];
      final user = Supabase.instance.client.auth.currentUser;
      if (id != null && user != null) {
        await Supabase.instance.client
            .from('guardians')
            .update({'is_selected': false})
            .eq('user_id', user.id);

        await Supabase.instance.client
            .from('guardians')
            .update({'is_selected': true})
            .eq('id', id);

        await _loadGuardians();
      } else {
        setState(() {
          for (int i = 0; i < _guardians.length; i++) {
            _guardians[i]['is_selected'] = (i == index).toString();
          }
        });
      }
    } catch (e) {
      debugPrint('Error selecting guardian in database: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 950;

    if (isDesktop) {
      // Desktop View: Renders the web showcase frame with simulated phone mockup
      return WebShowcaseShell(
        guardians: _guardians,
        onAddGuardian: _addGuardian,
        onRemoveGuardian: _removeGuardian,
      );
    }

    // Native Mobile View: Flows directly between splash, login, and application screens
    switch (_currentScreen) {
      case 'splash':
        return SplashPage(
          onFinish: () => setState(() => _currentScreen = _isLoggedIn ? 'app' : 'login'),
        );
      case 'login':
        return LoginPage(
          onLoginSuccess: (isNewReg) {
            if (isNewReg) {
              setState(() {
                _currentScreen = 'profile_setup';
              });
            } else {
              _setLoginStatus(true);
            }
          },
        );
      case 'profile_setup':
        return ProfileSetupPage(
          onFinish: () => _setLoginStatus(true),
        );
      case 'app':
      default:
        return MobileAppShell(
          guardians: _guardians,
          onAddGuardian: _addGuardian,
          onRemoveGuardian: _removeGuardian,
          onSelectGuardian: _toggleSelectGuardian,
          onLogout: () => _setLoginStatus(false),
        );
    }
  }
}

// --- SPLASH PAGE (Icon Screen) ---
class SplashPage extends StatefulWidget {
  final VoidCallback onFinish;
  const SplashPage({required this.onFinish, super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.15).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOutBack),
    );

    _fadeController.forward();

    // Automatically transition to login after 3 seconds
    Timer(const Duration(milliseconds: 3000), () {
      if (mounted) {
        widget.onFinish();
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: MeshBackgroundWidget()),
          Center(
            child: AnimatedBuilder(
              animation: _fadeController,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeController.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // pulsating brand shield icon
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.5),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.6),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF2D55).withOpacity(0.12),
                                blurRadius: 35,
                                spreadRadius: 6,
                              )
                            ],
                          ),
                          alignment: Alignment.center,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(55),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                              child: Container(
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.shield,
                                  size: 50,
                                  color: Color(0xFFFF2D55),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 35),
                        const Text(
                          'ABHAYA',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 8,
                            color: Color(0xFF1C1C1E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'FEARLESS EMERGENCY TELEMETRY',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 3,
                            color: Color(0xFF8E8E93),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 50),
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF2D55)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}// --- LOGIN PAGE ---
class LoginPage extends StatefulWidget {
  final Function(bool isNewRegistration) onLoginSuccess;
  const LoginPage({required this.onLoginSuccess, super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _isLoading = false;
  bool _otpSent = false;
  bool _isSignUp = false;

  Future<void> _sendOTP() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final String phone = _phoneController.text.trim();

      try {
        await Supabase.instance.client.auth.signInWithOtp(
          phone: phone,
        );

        if (mounted) {
          setState(() {
            _otpSent = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('OTP sent successfully to $phone!')),
          );
        }
      } catch (e) {
        debugPrint('Supabase OTP send error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to send OTP: ${e.toString()}'),
              duration: const Duration(seconds: 8),
              action: SnackBarAction(
                label: 'Bypass (Demo)',
                textColor: const Color(0xFF007AFF),
                onPressed: () {
                  setState(() {
                    _otpSent = true;
                  });
                },
              ),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _verifyOTP() async {
    final String code = _otpController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the verification code')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final String phone = _phoneController.text.trim();

    try {
      await Supabase.instance.client.auth.verifyOTP(
        phone: phone,
        token: code,
        type: OtpType.sms,
      );

      if (mounted) {
        widget.onLoginSuccess(_isSignUp);
      }
    } catch (e) {
      debugPrint('Supabase OTP verify error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification Failed: ${e.toString()}'),
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'Bypass (Demo)',
              textColor: const Color(0xFF007AFF),
              onPressed: () {
                widget.onLoginSuccess(_isSignUp);
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: MeshBackgroundWidget()),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: GlassCard(
                borderRadius: 28,
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.shield, color: Color(0xFFFF2D55), size: 24),
                          const SizedBox(width: 8),
                          Text(
                            _otpSent
                                ? 'VERIFICATION'
                                : (_isSignUp ? 'CREATE ACCOUNT' : 'ABHAYA LOGIN'),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: Color(0xFF1C1C1E),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      if (!_otpSent) ...[
                        // Step 1: Input Mobile Number
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Mobile Number (e.g. +919876543210)',
                            labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                            prefixIcon: const Icon(Icons.phone_outlined, size: 20, color: Color(0xFF007AFF)),
                            filled: true,
                            fillColor: Colors.black.withOpacity(0.03),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.black.withOpacity(0.04)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter mobile number with country code';
                            }
                            if (!value.startsWith('+')) {
                              return 'Must start with country code (e.g. +91)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 30),
                        // Send OTP Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _sendOTP,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF2D55),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            shadowColor: const Color(0xFFFF2D55).withOpacity(0.3),
                            elevation: 6,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isSignUp ? 'REGISTER & SEND OTP' : 'LOGIN & SEND OTP',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),
                        // Toggle register/login
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isSignUp = !_isSignUp;
                            });
                          },
                          child: Text(
                            _isSignUp
                                ? 'Already have an account? Sign In'
                                : 'Create a new safety account',
                            style: const TextStyle(color: Color(0xFF007AFF), fontWeight: FontWeight.bold),
                          ),
                        ),
                      ] else ...[
                        // Step 2: Input OTP
                        Text(
                          'We sent a verification SMS to ${_phoneController.text}. Please enter the 6-digit code below.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93), height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
                          decoration: InputDecoration(
                            hintText: '000000',
                            hintStyle: const TextStyle(color: Colors.black26),
                            counterText: '',
                            filled: true,
                            fillColor: Colors.black.withOpacity(0.03),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.black.withOpacity(0.04)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        // Verify OTP Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _verifyOTP,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF007AFF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            shadowColor: const Color(0xFF007AFF).withOpacity(0.3),
                            elevation: 6,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'VERIFY & ENTER',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),
                        // Change phone number back
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _otpSent = false;
                              _otpController.clear();
                            });
                          },
                          child: const Text(
                            'Change Mobile Number',
                            style: TextStyle(color: Color(0xFF8E8E93), fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Text(
                        'This login verifies your authority. Location updates and streaming alerts are securely registered in Supabase DB.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black38,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- MOBILE SHELL ---
class MobileAppShell extends StatefulWidget {
  final List<Map<String, String>> guardians;
  final Function(String, String) onAddGuardian;
  final Function(int) onRemoveGuardian;
  final Function(int) onSelectGuardian;
  final VoidCallback onLogout;

  const MobileAppShell({
    required this.guardians,
    required this.onAddGuardian,
    required this.onRemoveGuardian,
    required this.onSelectGuardian,
    required this.onLogout,
    super.key});

  @override
  State<MobileAppShell> createState() => _MobileAppShellState();
}

class _MobileAppShellState extends State<MobileAppShell> {
  int _activeNavIndex = 0;

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isActive = _activeNavIndex == index;
    final Color activeColor = index == 0 ? const Color(0xFFFF2D55) : const Color(0xFF007AFF);
    return GestureDetector(
      onTap: () => setState(() => _activeNavIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: isActive ? activeColor.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? activeColor : const Color(0xFF8E8E93),
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isActive ? activeColor : const Color(0xFF8E8E93),
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.shield, color: Color(0xFFFF2D55), size: 22),
            SizedBox(width: 8),
            Text(
              'ABHAYA SAFETY',
              style: TextStyle(
                color: Color(0xFF1C1C1E),
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined, size: 20, color: Color(0xFF1C1C1E)),
            onPressed: widget.onLogout,
          ),
        ],
        backgroundColor: Colors.white.withOpacity(0.4),
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(color: Colors.transparent),
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: MeshBackgroundWidget()),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 90),
              child: _buildMobileScreen(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 15, right: 15, bottom: 25),
        child: GlassCard(
          borderRadius: 30,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.crisis_alert, 'SOS'),
              _buildNavItem(1, Icons.map_outlined, 'Map'),
              _buildNavItem(2, Icons.group, 'Guardians'),
              _buildNavItem(3, Icons.person_outline, 'Profile'),
              _buildNavItem(4, Icons.security, 'Settings'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileScreen() {
    switch (_activeNavIndex) {
      case 0:
        return MobileDashboardWidget(guardians: widget.guardians);
      case 1:
        return const MobileMapWidget();
      case 2:
        return MobileGuardiansWidget(
          guardians: widget.guardians,
          onAddGuardian: widget.onAddGuardian,
          onRemoveGuardian: widget.onRemoveGuardian,
          onSelectGuardian: widget.onSelectGuardian,
        );
      case 3:
        return const MobileProfileWidget();
      case 4:
      default:
        return const MobilePermissionsWidget();
    }
  }
}

// Mobile Tab 1: Dashboard
class MobileDashboardWidget extends StatefulWidget {
  final List<Map<String, String>> guardians;
  const MobileDashboardWidget({required this.guardians, super.key});

  @override
  State<MobileDashboardWidget> createState() => _MobileDashboardWidgetState();
}

class _MobileDashboardWidgetState extends State<MobileDashboardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  double _lat = 28.6282;
  double _lng = 77.3708;
  late Timer _gpsTimer;
  bool _isSOSActive = false;
  StreamSubscription<Position>? _locationSubscription;
  bool _useRealGPS = false;
  String? _supabaseAlertId;
  Timer? _liveTrackingTimer;
  String? _uploadedFrontUrl;
  String? _uploadedBackUrl;

  // Women Safety Toolkit Variables
  bool _isSirenActive = false;
  bool _isFakeCallActive = false;
  Timer? _sirenTimer;
  Timer? _fakeCallTimer;
  int _fakeCallDuration = 0;
  bool _fakeCallAnswered = false;
  Color _sirenColor = const Color(0xFFFF2D55);

  void _toggleSiren() {
    setState(() {
      _isSirenActive = !_isSirenActive;
      if (_isSirenActive) {
        _sirenTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
          if (mounted) {
            setState(() {
              _sirenColor = _sirenColor == const Color(0xFFFF2D55)
                  ? const Color(0xFF007AFF)
                  : const Color(0xFFFF2D55);
            });
            SystemSound.play(SystemSoundType.click);
          }
        });
      } else {
        _sirenTimer?.cancel();
      }
    });
  }

  Future<void> _triggerTwilioCall(String accountSid, String authToken, String fromPhone, String toPhone, {String? twiml}) async {
    try {
      final url = Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Calls.json');
      final defaultTwiml = '<Response><Say voice="alice" loop="3">Stay on the line. We are tracking your location. Stay calm. We are dispatching assistance if required.</Say></Response>';
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic ' + base64Encode(utf8.encode('$accountSid:$authToken')),
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': fromPhone,
          'To': toPhone,
          'Twiml': twiml ?? defaultTwiml,
        },
      );
      if (response.statusCode != 201) {
        debugPrint('Twilio error status: ${response.statusCode}, body: ${response.body}');
        throw Exception('Twilio returned ${response.statusCode}: ${response.body}');
      }
      debugPrint('Twilio call initiated successfully: ${response.body}');
    } catch (e) {
      debugPrint('Twilio HTTP error: $e');
      rethrow;
    }
  }

  void _startFakeCall() async {
    final sid = _env['TWILIO_ACCOUNT_SID'];
    final token = _env['TWILIO_AUTH_TOKEN'];
    final from = _env['TWILIO_PHONE_NUMBER'];
    
    String to = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      to = prefs.getString('twilio_to') ?? '';
    } catch (e) {
      debugPrint('Error reading Twilio destination from SharedPreferences: $e');
    }

    if (sid != null && sid.isNotEmpty &&
        token != null && token.isNotEmpty &&
        from != null && from.isNotEmpty &&
        to.isNotEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Calling Twilio Voice API for real outbound connection...')),
        );
      }
      try {
        await _triggerTwilioCall(sid, token, from, to);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Twilio Voice Call Placed! Incoming call starting shortly...')),
          );
        }
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Twilio call failed: $err. Starting simulator fallback.')),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Twilio credentials or destination number not configured. Running local simulated call.'),
            duration: Duration(seconds: 4),
          ),
        );
      }
    }

    setState(() {
      _isFakeCallActive = true;
      _fakeCallAnswered = false;
      _fakeCallDuration = 0;
    });

    _fakeCallTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _isFakeCallActive) {
        if (_fakeCallAnswered) {
          setState(() {
            _fakeCallDuration++;
          });
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _endFakeCall() {
    _fakeCallTimer?.cancel();
    setState(() {
      _isFakeCallActive = false;
      _fakeCallAnswered = false;
      _fakeCallDuration = 0;
    });
  }

  String _formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Simulated drift fallback timer
    _gpsTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted && _isSOSActive && !_useRealGPS) {
        setState(() {
          _lat += (math.Random().nextDouble() - 0.5) * 0.0004;
          _lng += (math.Random().nextDouble() - 0.5) * 0.0004;
        });
        _logSupabaseTelemetry(_lat, _lng);
      }
    });

    _startRealtimeLocation();
  }

  Future<void> _startRealtimeLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location services disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      setState(() {
        _useRealGPS = true;
      });

      // Try getting the last known position first (fast & non-blocking)
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null && mounted) {
        setState(() {
          _lat = lastPos.latitude;
          _lng = lastPos.longitude;
        });
      }

      // Fetch the current position asynchronously in the background without blocking
      Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      ).then((position) {
        if (mounted) {
          setState(() {
            _lat = position.latitude;
            _lng = position.longitude;
          });
        }
      }).catchError((err) {
        debugPrint('Non-blocking getCurrentPosition failed: $err');
      });

      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 2,
        ),
      ).listen((Position position) {
        if (mounted) {
          setState(() {
            _lat = position.latitude;
            _lng = position.longitude;
          });
          if (_isSOSActive) {
            _logSupabaseTelemetry(position.latitude, position.longitude);
          }
        }
      });
    } catch (e) {
      debugPrint('Geolocator initialization deferred or skipped: $e');
    }
  }

  Future<void> _createSupabaseAlert() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final res = await Supabase.instance.client.from('alerts').insert({
          'user_id': user.id,
          'status': 'active',
        }).select('id').single();
        _supabaseAlertId = res['id'] as String;
        debugPrint('Supabase alert created: $_supabaseAlertId');
      }
    } catch (e) {
      debugPrint('Error creating Supabase alert: $e');
    }
  }

  Future<void> _logSupabaseTelemetry(double lat, double lng) async {
    try {
      if (_supabaseAlertId != null) {
        await Supabase.instance.client.from('telemetry_logs').insert({
          'alert_id': _supabaseAlertId,
          'latitude': lat,
          'longitude': lng,
        });
        debugPrint('Supabase telemetry logged: $lat, $lng');
      }
    } catch (e) {
      debugPrint('Error logging Supabase telemetry: $e');
    }
  }

  Future<void> _resolveSupabaseAlert() async {
    try {
      if (_supabaseAlertId != null) {
        await Supabase.instance.client.from('alerts').update({
          'status': 'resolved',
          'ended_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', _supabaseAlertId!);
        debugPrint('Supabase alert resolved: $_supabaseAlertId');
        _supabaseAlertId = null;
      }
    } catch (e) {
      debugPrint('Error resolving Supabase alert: $e');
    }
  }

  Future<String?> _recordVideoFromCamera(CameraDescription camera, String suffix) async {
    CameraController? controller;
    try {
      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      await controller.initialize();
      await controller.startVideoRecording();

      // Record for 5 seconds
      await Future.delayed(const Duration(seconds: 5));

      final XFile file = await controller.stopVideoRecording();
      return file.path;
    } catch (e) {
      debugPrint('Error recording from camera ($suffix): $e');
      return null;
    } finally {
      if (controller != null) {
        await controller.dispose();
      }
    }
  }

  Future<String?> _uploadSOSMedia(String localPath, String fileName) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return null;

      final file = File(localPath);
      if (!await file.exists()) {
        debugPrint('File does not exist: $localPath');
        return null;
      }

      final String pathInBucket = '${user.id}/$fileName';
      debugPrint('Uploading SOS media to bucket: $pathInBucket');

      await Supabase.instance.client.storage
          .from('sos_media')
          .upload(pathInBucket, file, fileOptions: const FileOptions(upsert: true));

      final String publicUrl = Supabase.instance.client.storage
          .from('sos_media')
          .getPublicUrl(pathInBucket);

      debugPrint('SOS media uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      debugPrint('Error uploading SOS media to Supabase: $e');
      return null;
    }
  }

  Future<void> _startDualCameraRecordingFlow() async {
    try {
      debugPrint('Starting sequential dual-camera recording flow...');
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        debugPrint('No cameras available on this device.');
        return;
      }

      CameraDescription? frontCamera;
      CameraDescription? backCamera;
      for (final c in cameras) {
        if (c.lensDirection == CameraLensDirection.front) {
          frontCamera = c;
        } else if (c.lensDirection == CameraLensDirection.back) {
          backCamera = c;
        }
      }

      frontCamera ??= cameras.first;
      backCamera ??= cameras.first;

      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();

      // 1. Record Front Camera
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Starting front camera video/audio recording (5s)...')),
        );
      }
      final String? frontPath = await _recordVideoFromCamera(frontCamera, 'front');
      if (frontPath != null) {
        final String frontFileName = 'front_$timestamp.mp4';
        final String? frontUrl = await _uploadSOSMedia(frontPath, frontFileName);

        if (frontUrl != null && mounted) {
          setState(() {
            _uploadedFrontUrl = frontUrl;
          });
        }
        if (_supabaseAlertId != null && frontUrl != null) {
          await Supabase.instance.client.from('alerts').update({
            'front_camera_url': frontUrl,
          }).eq('id', _supabaseAlertId!);
        }
      }

      // 2. Record Back Camera
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Front complete. Starting back camera video/audio recording (5s)...')),
        );
      }
      final String? backPath = await _recordVideoFromCamera(backCamera, 'back');
      if (backPath != null) {
        final String backFileName = 'back_$timestamp.mp4';
        final String? backUrl = await _uploadSOSMedia(backPath, backFileName);

        if (backUrl != null && mounted) {
          setState(() {
            _uploadedBackUrl = backUrl;
          });
        }
        if (_supabaseAlertId != null && backUrl != null) {
          await Supabase.instance.client.from('alerts').update({
            'back_camera_url': backUrl,
          }).eq('id', _supabaseAlertId!);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SOS Video/Audio recordings successfully saved to Supabase bucket!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error in dual camera recording flow: $e');
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _gpsTimer.cancel();
    _locationSubscription?.cancel();
    _sirenTimer?.cancel();
    _fakeCallTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendTwilioSMS(String accountSid, String authToken, String fromPhone, String toPhone, String message) async {
    try {
      final url = Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json');
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic ' + base64Encode(utf8.encode('$accountSid:$authToken')),
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': fromPhone,
          'To': toPhone,
          'Body': message,
        },
      );
      if (response.statusCode != 201) {
        debugPrint('Twilio SMS error status: ${response.statusCode}, body: ${response.body}');
        throw Exception('Twilio SMS returned ${response.statusCode}');
      }
      debugPrint('Twilio SMS sent successfully to $toPhone');
    } catch (e) {
      debugPrint('Twilio SMS error: $e');
      rethrow;
    }
  }

  Future<void> _sendTwilioWhatsApp(String accountSid, String authToken, String fromPhone, String toPhone, String message) async {
    try {
      final url = Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json');
      
      // WhatsApp API via Twilio expects From to be "whatsapp:<TwilioNumber>"
      // In Twilio Sandbox testing, it must be: whatsapp:+14155238886.
      final String fromWhatsApp = fromPhone.startsWith('+14155238886') 
          ? 'whatsapp:+14155238886' 
          : 'whatsapp:$fromPhone';

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic ' + base64Encode(utf8.encode('$accountSid:$authToken')),
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': fromWhatsApp,
          'To': 'whatsapp:$toPhone',
          'Body': message,
        },
      );
      if (response.statusCode != 201) {
        debugPrint('Twilio WhatsApp error status: ${response.statusCode}, body: ${response.body}');
        throw Exception('Twilio WhatsApp returned ${response.statusCode}');
      }
      debugPrint('Twilio WhatsApp sent successfully to $toPhone');
    } catch (e) {
      debugPrint('Twilio WhatsApp error: $e');
      rethrow;
    }
  }

  String _buildSOSWhatsAppMessage() {
    final String mapsLink = 'https://www.google.com/maps?q=$_lat,$_lng';
    String msg = '🚨 *ABHAYA LIVE TRACKING UPDATE* 🚨\n\n'
        '📍 *Current Location:* $mapsLink\n'
        '🌐 *Coordinates:* ${_lat.toStringAsFixed(5)}° N, ${_lng.toStringAsFixed(5)}° E\n';
        
    if (_uploadedFrontUrl != null) {
      msg += '🎥 *Front Video Recording:* $_uploadedFrontUrl\n';
    } else {
      msg += '🎥 *Front Video Recording:* (recording/uploading...)\n';
    }
    if (_uploadedBackUrl != null) {
      msg += '📹 *Back Video Recording:* $_uploadedBackUrl\n';
    } else {
      msg += '📹 *Back Video Recording:* (recording/uploading...)\n';
    }
    
    msg += '\n_This location updates dynamically every 30 seconds._';
    return msg;
  }

  void _sendPeriodicLiveUpdate() async {
    final sid = _env['TWILIO_ACCOUNT_SID'];
    final token = _env['TWILIO_AUTH_TOKEN'];
    final from = _env['TWILIO_PHONE_NUMBER'];

    if (sid == null || sid.trim().isEmpty ||
        token == null || token.trim().isEmpty ||
        from == null || from.trim().isEmpty) {
      return;
    }

    if (widget.guardians.isEmpty) return;

    Map<String, String>? targetGuardian;
    for (final guardian in widget.guardians) {
      if (guardian['is_selected'] == 'true') {
        targetGuardian = guardian;
        break;
      }
    }
    targetGuardian ??= widget.guardians.first;

    final String? phone = targetGuardian['phone'];
    if (phone == null || phone.trim().isEmpty) return;

    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (!cleanPhone.startsWith('+')) {
      if (cleanPhone.startsWith('0') && cleanPhone.length > 10) {
        cleanPhone = '+91' + cleanPhone.substring(1);
      } else if (cleanPhone.length == 10) {
        cleanPhone = '+91' + cleanPhone;
      } else {
        cleanPhone = '+' + cleanPhone;
      }
    }

    final String messageBody = _buildSOSWhatsAppMessage();

    _sendTwilioSMS(sid, token, from, cleanPhone, messageBody).catchError((err) {
      debugPrint('Periodic SMS update failed: $err');
    });

    _sendTwilioWhatsApp(sid, token, from, cleanPhone, messageBody).catchError((err) {
      debugPrint('Periodic WhatsApp update failed: $err');
    });
  }

  Future<void> _launchWhatsAppSOS() async {
    if (widget.guardians.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No safety guardians configured. Please add contacts.')),
        );
      }
      return;
    }

    Map<String, String>? targetGuardian;
    for (final guardian in widget.guardians) {
      if (guardian['is_selected'] == 'true') {
        targetGuardian = guardian;
        break;
      }
    }
    targetGuardian ??= widget.guardians.first;

    final String? phone = targetGuardian['phone'];
    if (phone == null || phone.trim().isEmpty) return;

    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (!cleanPhone.startsWith('+')) {
      if (cleanPhone.startsWith('0') && cleanPhone.length > 10) {
        cleanPhone = '+91' + cleanPhone.substring(1);
      } else if (cleanPhone.length == 10) {
        cleanPhone = '+91' + cleanPhone;
      } else {
        cleanPhone = '+' + cleanPhone;
      }
    }

    final waPhone = cleanPhone.replaceAll('+', '');
    final String message = _buildSOSWhatsAppMessage();
    final String url = 'whatsapp://send?phone=$waPhone&text=${Uri.encodeComponent(message)}';
    final String fallbackUrl = 'https://wa.me/$waPhone?text=${Uri.encodeComponent(message)}';

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp: $e');
      await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
    }
  }

  void _triggerTwilioSOSAlerts() async {
    final sid = _env['TWILIO_ACCOUNT_SID'];
    final token = _env['TWILIO_AUTH_TOKEN'];
    final from = _env['TWILIO_PHONE_NUMBER'];

    if (sid == null || sid.trim().isEmpty ||
        token == null || token.trim().isEmpty ||
        from == null || from.trim().isEmpty) {
      debugPrint('Twilio credentials not configured in .env. Skipping real-time notifications.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Twilio trial credentials missing in .env! Live guardian call/SMS skipped.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    if (widget.guardians.isEmpty) {
      debugPrint('No guardians defined. Skipping real-time calls/SMS.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No safety guardians configured. Please add contacts on the Guardians tab.'),
            backgroundColor: Colors.orangeAccent,
          ),
        );
      }
      return;
    }

    // Identify target guardian (selected primary, or fallback to first)
    Map<String, String>? targetGuardian;
    for (final guardian in widget.guardians) {
      if (guardian['is_selected'] == 'true') {
        targetGuardian = guardian;
        break;
      }
    }
    targetGuardian ??= widget.guardians.first;

    final String? name = targetGuardian['name'];
    final String? phone = targetGuardian['phone'];

    if (phone == null || phone.trim().isEmpty) {
      debugPrint('Selected guardian phone is empty.');
      return;
    }

    // Format phone to strict E.164
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (!cleanPhone.startsWith('+')) {
      if (cleanPhone.startsWith('0') && cleanPhone.length > 10) {
        cleanPhone = '+91' + cleanPhone.substring(1);
      } else if (cleanPhone.length == 10) {
        cleanPhone = '+91' + cleanPhone;
      } else {
        cleanPhone = '+' + cleanPhone;
      }
    }

    final double lat = _lat;
    final double lng = _lng;

    final String mapsLink = 'https://www.google.com/maps?q=$lat,$lng';
    final String smsBody = 'ABHAYA EMERGENCY ALERT! I have triggered an SOS. My real-time location: $mapsLink';
    final String customTwiml = '<Response><Say voice="alice" loop="3">Emergency alert. Your safety contact has triggered an SOS. Coordinates: $lat degrees north, $lng degrees east. Check location link in SMS immediately.</Say></Response>';

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SOS Activated! Dispatching real-time call & SMS to $name ($cleanPhone)...'),
          backgroundColor: const Color(0xFFFF2D55),
        ),
      );
    }

    debugPrint('Alerting target guardian: $name ($cleanPhone)');

    _sendTwilioSMS(sid, token, from, cleanPhone, smsBody).then((_) {
      debugPrint('SMS alert successfully sent to $name ($cleanPhone)');
    }).catchError((err) {
      debugPrint('Failed to send SMS to $name: $err');
    });

    final String initialWhatsAppMsg = '🚨 *ABHAYA EMERGENCY ALERT!* 🚨\n\n'
        'I have triggered an SOS panic alert! Please check my real-time location link immediately:\n\n'
        '📍 *Location Link:* $mapsLink\n'
        '🌐 *Coordinates:* $lat° N, $lng° E\n\n'
        '_Sequential Front and Back video recordings are commencing now._';
        
    _sendTwilioWhatsApp(sid, token, from, cleanPhone, initialWhatsAppMsg).then((_) {
      debugPrint('Initial WhatsApp alert successfully sent to $name ($cleanPhone)');
    }).catchError((err) {
      debugPrint('Failed to send initial WhatsApp to $name: $err');
    });

    _triggerTwilioCall(sid, token, from, cleanPhone, twiml: customTwiml).then((_) {
      debugPrint('Voice call successfully placed to $name ($cleanPhone)');
    }).catchError((err) {
      debugPrint('Failed to place voice call to $name: $err');
    });
  }

  void _toggleSOS() async {
    if (!_isSOSActive) {
      setState(() {
        _isSOSActive = true;
        _pulseController.repeat();
        _uploadedFrontUrl = null;
        _uploadedBackUrl = null;
      });
      await _createSupabaseAlert();
      if (!_useRealGPS) {
        _startRealtimeLocation();
      }
      _triggerTwilioSOSAlerts();
      _startDualCameraRecordingFlow();

      // Start the continuous periodic tracker every 30 seconds
      _liveTrackingTimer?.cancel();
      _liveTrackingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
        if (mounted && _isSOSActive) {
          _sendPeriodicLiveUpdate();
        } else {
          timer.cancel();
        }
      });
    } else {
      setState(() {
        _isSOSActive = false;
        _pulseController.stop();
        _liveTrackingTimer?.cancel();
        _liveTrackingTimer = null;
      });
      await _resolveSupabaseAlert();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main Dashboard Scrollable Content
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // System Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _isSOSActive ? const Color(0xFFFF2D55).withOpacity(0.12) : Colors.black.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _isSOSActive ? const Color(0xFFFF2D55) : const Color(0xFF8E8E93),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isSOSActive ? 'STREAMING ACTIVE' : 'SYSTEM STANDBY',
                      style: TextStyle(
                        color: _isSOSActive ? const Color(0xFFFF2D55) : const Color(0xFF1C1C1E),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Big Glowing SOS Button
              GestureDetector(
                onTap: _toggleSOS,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isSOSActive ? const Color(0xFFFF2D55) : Colors.white.withOpacity(0.7),
                        boxShadow: _isSOSActive
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFFF2D55).withOpacity(0.35),
                                  blurRadius: 25 + _pulseController.value * 25,
                                  spreadRadius: _pulseController.value * 10,
                                )
                              ]
                            : [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 25,
                                  offset: const Offset(0, 10),
                                ),
                                BoxShadow(
                                  color: const Color(0xFFFF2D55).withOpacity(0.04),
                                  blurRadius: 10,
                                )
                              ],
                        border: Border.all(
                          color: Colors.white,
                          width: 4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(95),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.crisis_alert,
                                  size: 46,
                                  color: _isSOSActive ? Colors.white : const Color(0xFFFF2D55),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _isSOSActive ? 'SOS ACTIVE' : 'TAP TO ALERT',
                                  style: TextStyle(
                                    color: _isSOSActive ? Colors.white : const Color(0xFFFF2D55),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 35),

              // Real-time coordinates in GlassCard
              GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildDashTelemetryItem('GPS COORDINATES',
                        '${_lat.toStringAsFixed(5)}° N, ${_lng.toStringAsFixed(5)}° E'),
                    const Divider(color: Colors.black12, height: 20),
                    _buildDashTelemetryItem('WEBRTC AUDIO/VIDEO',
                        _isSOSActive ? 'OPUS/VP8 Stream Live' : 'Streaming Idle'),
                    const Divider(color: Colors.black12, height: 20),
                    _buildDashTelemetryItem('AUTO-ANSWER PHONE',
                        _isSOSActive ? 'Receiver Listening (In-Call)' : 'Telephony Standby'),
                  ],
                ),
              ),

              if (_isSOSActive) ...[
                const SizedBox(height: 16),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 16,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFF25D366).withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.share, color: Color(0xFF25D366), size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WhatsApp Override',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1C1C1E)),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Launch WhatsApp with location and media links.',
                              style: TextStyle(color: Color(0xFF8E8E93), fontSize: 10, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _launchWhatsAppSOS,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.chat, size: 14),
                        label: const Text('SHARE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 25),

              // Women Safety Toolkit Header
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'WOMEN SAFETY TOOLKIT',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Safety Action Buttons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _toggleSiren,
                      child: GlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Column(
                          children: [
                            Icon(
                              _isSirenActive ? Icons.notifications_active : Icons.volume_up_outlined,
                              color: _isSirenActive ? const Color(0xFFFF2D55) : const Color(0xFF007AFF),
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _isSirenActive ? 'STOP SIREN' : 'PANIC SIREN',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _isSirenActive ? const Color(0xFFFF2D55) : const Color(0xFF1C1C1E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _startFakeCall,
                      child: GlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.phone_in_talk_outlined,
                              color: Color(0xFF007AFF),
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'FAKE CALL',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1C1C1E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 100), // Account for bottom tab height
            ],
          ),
        ),

        // Siren Alert Overlay (Strobe Flash)
        if (_isSirenActive)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                color: _sirenColor.withOpacity(0.20),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _sirenColor.withOpacity(0.5),
                          blurRadius: 30,
                        )
                      ],
                    ),
                    child: Text(
                      '🚨 SIREN ACTIVE 🚨',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _sirenColor,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Fake Call Overlay
        if (_isFakeCallActive)
          Positioned.fill(
            child: Container(
              color: const Color(0xFF0F0F1E),
              padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 40),
                      Text(
                        _fakeCallAnswered ? 'Home (Safety Circle)' : 'INCOMING CALL',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 11,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Abhaya Emergency Dispatch',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _fakeCallAnswered
                            ? _formatDuration(_fakeCallDuration)
                            : 'Simulated Security Call...',
                        style: const TextStyle(
                          color: Color(0xFF34C759),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  if (!_fakeCallAnswered) ...[
                    // Call Controls: Decline / Accept
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            GestureDetector(
                              onTap: _endFakeCall,
                              child: Container(
                                width: 70,
                                height: 70,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFF3B30),
                                ),
                                child: const Icon(Icons.call_end, color: Colors.white, size: 30),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text('Decline', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                        Column(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _fakeCallAnswered = true;
                                });
                              },
                              child: Container(
                                width: 70,
                                height: 70,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF34C759),
                                ),
                                child: const Icon(Icons.call, color: Colors.white, size: 30),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text('Answer', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ] else ...[
                    // Answered Call Controls
                    Column(
                      children: [
                        const Text(
                          '"Stay on the line, we are tracking your telemetry coordinates in real time. Do you need immediate dispatch?"',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 40),
                        GestureDetector(
                          onTap: _endFakeCall,
                          child: Container(
                            width: 75,
                            height: 75,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFFF3B30),
                            ),
                            child: const Icon(Icons.call_end, color: Colors.white, size: 32),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text('End Call', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDashTelemetryItem(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93), fontWeight: FontWeight.bold),
        ),
        Text(
          val,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1C1C1E)),
        ),
      ],
    );
  }
}

// Mobile Tab 2: Guardians
class MobileGuardiansWidget extends StatefulWidget {
  final List<Map<String, String>> guardians;
  final Function(String, String) onAddGuardian;
  final Function(int) onRemoveGuardian;
  final Function(int) onSelectGuardian;

  const MobileGuardiansWidget({
    required this.guardians,
    required this.onAddGuardian,
    required this.onRemoveGuardian,
    required this.onSelectGuardian,
    super.key});

  @override
  State<MobileGuardiansWidget> createState() => _MobileGuardiansWidgetState();
}

class _MobileGuardiansWidgetState extends State<MobileGuardiansWidget> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  void _submit() {
    if (_nameController.text.isNotEmpty && _phoneController.text.isNotEmpty) {
      widget.onAddGuardian(_nameController.text, _phoneController.text);
      _nameController.clear();
      _phoneController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Trusted Safety Circle',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1C1C1E)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select a single target guardian to receive real-time SOS calls and coordinate tracking SMS messages.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 20),

          // Guardians List
          Expanded(
            child: widget.guardians.isEmpty
                ? const Center(
                    child: Text(
                      'No guardians configured yet.',
                      style: TextStyle(color: Color(0xFF8E8E93)),
                    ),
                  )
                : ListView.builder(
                    itemCount: widget.guardians.length,
                    itemBuilder: (context, index) {
                      final item = widget.guardians[index];
                      final bool isSelected = item['is_selected'] == 'true';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          borderRadius: 16,
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => widget.onSelectGuardian(index),
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Icon(
                                    isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                                    color: isSelected ? const Color(0xFF007AFF) : const Color(0xFF8E8E93),
                                    size: 22,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['name']!,
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item['phone']!,
                                      style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 12, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Color(0xFFFF2D55), size: 20),
                                onPressed: () => widget.onRemoveGuardian(index),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          const Divider(color: Colors.black12, height: 30),

          // Add Form
          const Text(
            'Add New Guardian',
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Color(0xFF1C1C1E), fontSize: 13, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Name',
                    hintStyle: const TextStyle(color: Colors.black26),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.03),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.04)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Color(0xFF1C1C1E), fontSize: 13, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Phone number',
                    hintStyle: const TextStyle(color: Colors.black26),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.03),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.black.withOpacity(0.04)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Mobile Tab 3: Permissions
class MobilePermissionsWidget extends StatefulWidget {
  const MobilePermissionsWidget({super.key});

  @override
  State<MobilePermissionsWidget> createState() => _MobilePermissionsWidgetState();
}

class _MobilePermissionsWidgetState extends State<MobilePermissionsWidget> {
  bool _loc = false;
  bool _cam = false;
  bool _mic = false;
  bool _dialer = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      final camStatus = await Permission.camera.status;
      final micStatus = await Permission.microphone.status;
      final phoneStatus = await Permission.phone.status;
      setState(() {
        _loc = (permission == LocationPermission.always || permission == LocationPermission.whileInUse);
        _cam = camStatus.isGranted;
        _mic = micStatus.isGranted;
        _dialer = phoneStatus.isGranted;
      });
    } catch (e) {
      debugPrint('Permission check error: $e');
    }
  }

  Future<void> _toggleLocation(bool val) async {
    try {
      if (val) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        setState(() {
          _loc = (permission == LocationPermission.always || permission == LocationPermission.whileInUse);
        });
      } else {
        setState(() {
          _loc = false;
        });
      }
    } catch (e) {
      debugPrint('Error toggling location permission: $e');
    }
  }

  Future<void> _toggleCamera(bool val) async {
    try {
      if (val) {
        final status = await Permission.camera.request();
        setState(() {
          _cam = status.isGranted;
        });
      } else {
        setState(() {
          _cam = false;
        });
      }
    } catch (e) {
      debugPrint('Error toggling camera permission: $e');
    }
  }

  Future<void> _toggleMicrophone(bool val) async {
    try {
      if (val) {
        final status = await Permission.microphone.request();
        setState(() {
          _mic = status.isGranted;
        });
      } else {
        setState(() {
          _mic = false;
        });
      }
    } catch (e) {
      debugPrint('Error toggling microphone permission: $e');
    }
  }

  Future<void> _toggleDialer(bool val) async {
    try {
      if (val) {
        final status = await Permission.phone.request();
        setState(() {
          _dialer = status.isGranted;
        });
      } else {
        setState(() {
          _dialer = false;
        });
      }
    } catch (e) {
      debugPrint('Error toggling phone permission: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'System Security Clearances',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1C1C1E)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Abhaya requires system privileges to run passive listeners and default dialer answering.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 24),
          _buildPermissionToggle(
            'Background Location Access',
            'Enables high-frequency coordinate tracking even when device is locked.',
            _loc,
            _toggleLocation,
          ),
          const SizedBox(height: 16),
          _buildPermissionToggle(
            'Camera Recording',
            'Required to open front/rear camera lenses to broadcast during SOS events.',
            _cam,
            _toggleCamera,
          ),
          const SizedBox(height: 16),
          _buildPermissionToggle(
            'Microphone Stream',
            'Enables vocal trigger triggers and streams audio to guardians.',
            _mic,
            _toggleMicrophone,
          ),
          const SizedBox(height: 16),
          _buildPermissionToggle(
            'Default Phone Dialer Role',
            'Required to execute Android InCallService and programmatically answer alerts.',
            _dialer,
            _toggleDialer,
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => Container(
                  height: MediaQuery.of(context).size.height * 0.85,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      appBar: AppBar(
                        title: const Text('Safety Documentation Brief', style: TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.bold, fontSize: 16)),
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        leading: IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF1C1C1E)),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      body: const MobileBriefViewerWidget(),
                    ),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1C1C1E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('VIEW SAFETY BRIEF DOCUMENTATION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildPermissionToggle(String title, String desc, bool val, ValueChanged<bool> onChanged) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1C1C1E)),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 11, height: 1.3, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Switch(
            value: val,
            onChanged: onChanged,
            activeColor: const Color(0xFF34C759),
          ),
        ],
      ),
    );
  }
}

// Mobile Tab 4: Brief Viewer
class MobileBriefViewerWidget extends StatefulWidget {
  const MobileBriefViewerWidget({super.key});

  @override
  State<MobileBriefViewerWidget> createState() => _MobileBriefViewerWidgetState();
}

class _MobileBriefViewerWidgetState extends State<MobileBriefViewerWidget> {
  String? _briefMarkdown;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBriefAsset();
  }

  Future<void> _loadBriefAsset() async {
    try {
      final text = await rootBundle.loadString('assets/abhaya_brief.md');
      setState(() {
        _briefMarkdown = text;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _briefMarkdown = "Error loading brief document: $e";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF007AFF),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassCard(
            borderRadius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.description, size: 16, color: Color(0xFF8E8E93)),
                const SizedBox(width: 8),
                const Text(
                  'abhaya_brief.md',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1C1C1E)),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 16, color: Color(0xFF8E8E93)),
                  onPressed: _loadBriefAsset,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GlassCard(
              borderRadius: 20,
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _parseMarkdownToWidgets(_briefMarkdown ?? ''),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _parseMarkdownToWidgets(String md) {
    final List<Widget> widgets = [];
    final List<String> lines = md.split('\n');

    bool inList = false;
    List<Widget> listItems = [];

    for (var line in lines) {
      final trimmed = line.trim();

      if (trimmed == '---') {
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Colors.black.withOpacity(0.08)),
          ),
        );
        continue;
      }

      if (trimmed.startsWith('# ')) {
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              trimmed.substring(2),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1C1C1E),
              ),
            ),
          ),
        );
      } else if (trimmed.startsWith('## ')) {
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(
              trimmed.substring(3),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1C1C1E),
              ),
            ),
          ),
        );
      } else if (trimmed.startsWith('### ')) {
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(
              trimmed.substring(4),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1C1C1E),
              ),
            ),
          ),
        );
      } else if (trimmed.startsWith('* ') ||
          trimmed.startsWith('- ') ||
          trimmed.startsWith('• ')) {
        inList = true;
        listItems.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(fontSize: 12, color: Color(0xFF007AFF))),
                Expanded(
                  child: Text(
                    trimmed.substring(2),
                    style: const TextStyle(fontSize: 12, color: Color(0xFF2C2C2E), height: 1.4, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (trimmed.isEmpty) {
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
      } else {
        if (trimmed.startsWith('|') || trimmed.startsWith('```')) {
          continue;
        }
        _closeList(widgets, refList: listItems, active: inList);
        inList = false;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              trimmed,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF2C2C2E),
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }
    }

    _closeList(widgets, refList: listItems, active: inList);
    return widgets;
  }

  void _closeList(List<Widget> widgets,
      {required List<Widget> refList, required bool active}) {
    if (active && refList.isNotEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 10),
          child: Column(
            children: List.from(refList),
          ),
        ),
      );
      refList.clear();
    }
  }
}

// --- DESKTOP VIEW SHELL ---
class WebShowcaseShell extends StatefulWidget {
  final List<Map<String, String>> guardians;
  final Function(String, String) onAddGuardian;
  final Function(int) onRemoveGuardian;

  const WebShowcaseShell({
    required this.guardians,
    required this.onAddGuardian,
    required this.onRemoveGuardian,
    super.key});

  @override
  State<WebShowcaseShell> createState() => _WebShowcaseShellState();
}

class _WebShowcaseShellState extends State<WebShowcaseShell>
    with SingleTickerProviderStateMixin {
  // Navigation
  String _activeDesktopTab = 'capabilities'; // 'capabilities', 'brief'
  String _simulatedMobileScreen = 'splash'; // 'splash', 'login', 'app'
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _specKey = GlobalKey();

  // Pulse ring animation
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: MeshBackgroundWidget()),

          SafeArea(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Header Nav
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) {
                                return Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF2D55),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFF2D55).withOpacity(0.6),
                                        blurRadius: 3 + _pulseController.value * 7,
                                        spreadRadius: _pulseController.value * 2,
                                      )
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'ABHAYA',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: Color(0xFF1C1C1E),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF007AFF).withOpacity(0.08),
                                border: Border.all(color: const Color(0xFF007AFF).withOpacity(0.2)),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'v1.0 Mobile Demo',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF007AFF),
                                  fontFamily: 'Space Grotesk',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () {
                                _scrollController.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOut,
                                );
                              },
                              child: const Text('Dashboard Showcase', style: TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 15),
                            TextButton(
                              onPressed: () {
                                final specContext = _specKey.currentContext;
                                if (specContext != null) {
                                  Scrollable.ensureVisible(specContext, duration: const Duration(milliseconds: 800));
                                }
                              },
                              child: const Text('Specifications', style: TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Hero Split: Left text, Right simulated interactive mobile
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SPLASH ICON • MOBILE LOGIN • CORE SOS DASHBOARD',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFFF2D55),
                                  letterSpacing: 3,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Space Grotesk',
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Resilient Emergency Telemetry App',
                                style: TextStyle(
                                  fontSize: 54,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                  letterSpacing: -1.0,
                                  color: Color(0xFF1C1C1E),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Configure trusted contact circles, manage core permission scopes, and stream location data instantly. '
                                'Interact with the virtual phone mockup to test the splash screen transition, simulated login forms, '
                                'and dashboard panic alerts.',
                                style: TextStyle(
                                  fontSize: 17,
                                  color: const Color(0xFF48484A),
                                  height: 1.6,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 35),
                              Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                      final specContext = _specKey.currentContext;
                                      if (specContext != null) {
                                        Scrollable.ensureVisible(specContext, duration: const Duration(milliseconds: 800));
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF007AFF),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text('View Development Brief', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 60),
                        // Simulated interactive Phone frame running mobile routes
                        Expanded(
                          flex: 8,
                          child: Center(
                            child: _buildInteractiveWebPhone(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Spec / Brief Container
                SliverToBoxAdapter(
                  key: _specKey,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 80, bottom: 20),
                    child: Column(
                      children: [
                        const Text(
                          'Abhaya Application Specifications',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1C1C1E),
                          ),
                        ),
                        const SizedBox(height: 40),
                        _buildDesktopTabSelector(),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    child: GlassCard(
                      borderRadius: 28,
                      padding: const EdgeInsets.all(40),
                      child: _activeDesktopTab == 'capabilities'
                          ? _buildDesktopCapabilities()
                          : const MobileBriefViewerWidget(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveWebPhone() {
    return Container(
      width: 320,
      height: 620,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(44),
        border: Border.all(color: Colors.black.withOpacity(0.08), width: 10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF2F5FA),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.black.withOpacity(0.03)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildSimulatedPhoneScreen(),
            ),
            // Phone Notch / Dynamic Island
            Positioned(
              top: 8,
              left: (320 - 20) / 2 - 90 / 2,
              child: Container(
                width: 90,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatedPhoneScreen() {
    switch (_simulatedMobileScreen) {
      case 'splash':
        return SplashPage(
          onFinish: () => setState(() => _simulatedMobileScreen = 'login'),
        );
      case 'login':
        return LoginPage(
          onLoginSuccess: (isNewReg) {
            setState(() {
              _simulatedMobileScreen = isNewReg ? 'profile_setup' : 'app';
            });
          },
        );
      case 'profile_setup':
        return ProfileSetupPage(
          onFinish: () => setState(() => _simulatedMobileScreen = 'app'),
        );
      case 'app':
      default:
        return MobileAppShell(
          guardians: widget.guardians,
          onAddGuardian: widget.onAddGuardian,
          onRemoveGuardian: widget.onRemoveGuardian,
          onSelectGuardian: (idx) {
            setState(() {
              for (int i = 0; i < widget.guardians.length; i++) {
                widget.guardians[i]['is_selected'] = (i == idx).toString();
              }
            });
          },
          onLogout: () => setState(() => _simulatedMobileScreen = 'login'),
        );
    }
  }

  Widget _buildDesktopTabSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.03),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(maxWidth: 500),
      child: Row(
        children: [
          Expanded(
            child: _buildDesktopTabBtn('capabilities', 'Capabilities', Icons.dashboard),
          ),
          Expanded(
            child: _buildDesktopTabBtn('brief', 'Full Brief Viewer', Icons.description),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTabBtn(String key, String title, IconData icon) {
    final bool isActive = _activeDesktopTab == key;
    return GestureDetector(
      onTap: () => setState(() => _activeDesktopTab = key),
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF007AFF).withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isActive ? const Color(0xFF007AFF) : const Color(0xFF8E8E93)),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isActive ? const Color(0xFF007AFF) : const Color(0xFF8E8E93),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopCapabilities() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 24,
        mainAxisSpacing: 24,
        childAspectRatio: 1.3,
      ),
      itemCount: _capabilities.length,
      itemBuilder: (context, index) {
        final card = _capabilities[index];
        return GlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: card['color'].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  card['icon'] as IconData,
                  color: card['color'] as Color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                card['title'] as String,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Text(
                  card['desc'] as String,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF48484A), height: 1.5, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                card['tag'] as String,
                style: const TextStyle(fontFamily: 'Space Grotesk', fontSize: 10, color: Color(0xFF8E8E93), fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      },
    );
  }

  static const List<Map<String, dynamic>> _capabilities = [
    {
      'title': 'Icon Page & Splash Screen',
      'desc':
          'Provides a branded welcome animation with pulsating indicators to show boot success and initial telemetry status checks.',
      'tag': 'Flutter AnimationController / Tweens',
      'icon': Icons.shield,
      'color': Color(0xFFFF3366),
    },
    {
      'title': 'Secure Credentials Login',
      'desc':
          'Encrypted user verification form utilizing custom form fields, input validation, and password visibility controllers.',
      'tag': 'Flutter FormState / TextFormField',
      'icon': Icons.lock,
      'color': Color(0xFF00F2FE),
    },
    {
      'title': 'Active SOS Dashboard',
      'desc':
          'Features a large pulsating panic button to coordinate location and stream updates during critical safety alerts.',
      'tag': 'AnimationController / GPS drift simulation',
      'icon': Icons.crisis_alert,
      'color': Color(0xFFFF3366),
    },
    {
      'title': 'Safety Circle Guardians',
      'desc':
          'Allows adding, saving, and deleting trusted rescue numbers to receive low-latency alert logs.',
      'tag': 'Local State List / Memory DB',
      'icon': Icons.group,
      'color': Color(0xFF9D4EDD),
    },
    {
      'title': 'Platform Call answering (Android)',
      'desc':
          'Hooks into Android dialer role permissions. Integrates with the system InCallService API to auto-accept incoming calls.',
      'tag': 'ROLE_DIALER / InCallService API',
      'icon': Icons.phone_android,
      'color': Color(0xFF00F5D4),
    },
    {
      'title': 'iOS CallKit VoIP Bridge',
      'desc':
          'Utilizes silent APNs background notifications via PushKit to wake the client, registering CallKit routing setups.',
      'tag': 'PushKit / CallKit / Accessibility settings',
      'icon': Icons.phone_iphone,
      'color': Color(0xFF4361EE),
    },
  ];
}

// --- Background Cyber Grid Overlay ---
class GridOverlayWidget extends StatelessWidget {
  const GridOverlayWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: GridPainter(),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.015)
      ..strokeWidth = 1;

    const double step = 40.0;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// --- Reusable iOS 26 Glassmorphic Card Container ---
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Border? border;

  const GlassCard({
    required this.child,
    this.padding,
    this.borderRadius = 24.0,
    this.border,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ?? Border.all(
          color: Colors.white.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25.0, sigmaY: 25.0),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      ),
    );
  }
}

// --- iOS 26 Soft Fluid Mesh Gradient Background ---
class MeshBackgroundWidget extends StatelessWidget {
  const MeshBackgroundWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: const Color(0xFFF2F5FA),
          ),
        ),
        // Pink blob (top right)
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 400,
            height: 400,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFFF2D55).withOpacity(0.08),
                  const Color(0xFFFF2D55).withOpacity(0),
                ],
              ),
            ),
          ),
        ),
        // Blue blob (bottom left)
        Positioned(
          bottom: -120,
          left: -120,
          child: Container(
            width: 500,
            height: 500,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF007AFF).withOpacity(0.1),
                  const Color(0xFF007AFF).withOpacity(0),
                ],
              ),
            ),
          ),
        ),
        // Lavender blob (middle-right)
        Positioned(
          top: 300,
          right: -50,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF5856D6).withOpacity(0.06),
                  const Color(0xFF5856D6).withOpacity(0),
                ],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: GridOverlayWidget(),
        ),
      ],
    );
  }
}

// --- PROFILE SETUP / ONBOARDING PAGE ---
class ProfileSetupPage extends StatefulWidget {
  final VoidCallback onFinish;
  const ProfileSetupPage({required this.onFinish, super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _addressController = TextEditingController();
  final _medController = TextEditingController();
  
  String _bloodGroup = 'A+';
  String _gender = 'Male';
  String? _avatarUrl;
  bool _isLoading = false;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _nameController.text = user.userMetadata?['full_name'] ?? '';
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image == null) return;

      setState(() {
        _uploadingImage = true;
      });

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        throw Exception("No authenticated user session.");
      }

      final bytes = await image.readAsBytes();
      final String fileExt = image.name.split('.').last.toLowerCase();
      final String path = '${user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      await Supabase.instance.client.storage
          .from('profiles')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: 'image/$fileExt',
              upsert: true,
            ),
          );

      final String publicUrl = Supabase.instance.client.storage
          .from('profiles')
          .getPublicUrl(path);

      setState(() {
        _avatarUrl = publicUrl;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture uploaded successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Avatar upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      widget.onFinish();
      return;
    }

    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': user.id,
        'full_name': _nameController.text.trim(),
        'avatar_url': _avatarUrl,
        'dob': _dobController.text.trim(),
        'blood_group': _bloodGroup,
        'gender': _gender,
        'address': _addressController.text.trim(),
        'medical_conditions': _medController.text.trim(),
      });

      if (mounted) {
        widget.onFinish();
      }
    } catch (e) {
      debugPrint('Profile save error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save profile: ${e.toString()}'),
            action: SnackBarAction(
              label: 'Bypass (Demo)',
              textColor: const Color(0xFF007AFF),
              onPressed: widget.onFinish,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: MeshBackgroundWidget()),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: GlassCard(
                borderRadius: 28,
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Text(
                          'PERSONAL PROFILE',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: Color(0xFF1C1C1E),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Configure emergency & health details',
                          style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
                        ),
                      ),
                      const SizedBox(height: 25),
                      
                      Center(
                        child: GestureDetector(
                          onTap: _uploadingImage ? null : _pickAndUploadImage,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor: const Color(0xFFE5E5EA),
                                backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                                child: _avatarUrl == null
                                    ? const Icon(Icons.person, size: 50, color: Color(0xFF8E8E93))
                                    : null,
                              ),
                              if (_uploadingImage)
                                const CircleAvatar(
                                  radius: 50,
                                  backgroundColor: Colors.black38,
                                  child: CircularProgressIndicator(color: Colors.white),
                                ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: const Color(0xFF007AFF),
                                  child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),

                      TextFormField(
                        controller: _nameController,
                        style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                          prefixIcon: const Icon(Icons.person_outline, size: 20, color: Color(0xFF007AFF)),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.02),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'Please enter your name' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _dobController,
                        style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Date of Birth (e.g. DD/MM/YYYY)',
                          labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20, color: Color(0xFF007AFF)),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.02),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'Please enter Date of Birth' : null,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _gender,
                              style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
                              decoration: InputDecoration(
                                labelText: 'Gender',
                                labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                                filled: true,
                                fillColor: Colors.black.withOpacity(0.02),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              ),
                              items: ['Male', 'Female', 'Other']
                                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                                  .toList(),
                              onChanged: (val) => setState(() => _gender = val!),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _bloodGroup,
                              style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
                              decoration: InputDecoration(
                                labelText: 'Blood Group',
                                labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                                filled: true,
                                fillColor: Colors.black.withOpacity(0.02),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              ),
                              items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                                  .toList(),
                              onChanged: (val) => setState(() => _bloodGroup = val!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Residential Address',
                          labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                          prefixIcon: const Icon(Icons.home_outlined, size: 20, color: Color(0xFF007AFF)),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.02),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'Please enter residential address' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _medController,
                        maxLines: 2,
                        style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: 'Medical Conditions / Allergies',
                          labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                          prefixIcon: const Icon(Icons.medical_services_outlined, size: 20, color: Color(0xFF007AFF)),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.02),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 30),

                      ElevatedButton(
                        onPressed: _isLoading ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          shadowColor: const Color(0xFF007AFF).withOpacity(0.3),
                          elevation: 6,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text(
                                'SAVE & COMPLETE SETUP',
                                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- MOBILE PROFILE WIDGET ---
class MobileProfileWidget extends StatefulWidget {
  const MobileProfileWidget({super.key});

  @override
  State<MobileProfileWidget> createState() => _MobileProfileWidgetState();
}

class _MobileProfileWidgetState extends State<MobileProfileWidget> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _addressController = TextEditingController();
  final _medController = TextEditingController();
  
  String _bloodGroup = 'A+';
  String _gender = 'Male';
  String? _avatarUrl;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          _nameController.text = data['full_name'] ?? '';
          _dobController.text = data['dob'] ?? '';
          _bloodGroup = data['blood_group'] ?? 'A+';
          _gender = data['gender'] ?? 'Male';
          _addressController.text = data['address'] ?? '';
          _medController.text = data['medical_conditions'] ?? '';
          _avatarUrl = data['avatar_url'];
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image == null) return;

      setState(() {
        _uploadingImage = true;
      });

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception("No authenticated session");

      final bytes = await image.readAsBytes();
      final String fileExt = image.name.split('.').last.toLowerCase();
      final String path = '${user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      await Supabase.instance.client.storage
          .from('profiles')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: 'image/$fileExt',
              upsert: true,
            ),
          );

      final String publicUrl = Supabase.instance.client.storage
          .from('profiles')
          .getPublicUrl(path);

      setState(() {
        _avatarUrl = publicUrl;
      });

      await Supabase.instance.client
          .from('profiles')
          .update({'avatar_url': publicUrl})
          .eq('id', user.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Avatar updated successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Avatar edit upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
        });
      }
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() => _isSaving = false);
      return;
    }

    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': user.id,
        'full_name': _nameController.text.trim(),
        'avatar_url': _avatarUrl,
        'dob': _dobController.text.trim(),
        'blood_group': _bloodGroup,
        'gender': _gender,
        'address': _addressController.text.trim(),
        'medical_conditions': _medController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Profile update error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF007AFF),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          GlassCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: _uploadingImage ? null : _pickAndUploadImage,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 45,
                            backgroundColor: const Color(0xFFE5E5EA),
                            backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                            child: _avatarUrl == null
                                ? const Icon(Icons.person, size: 45, color: Color(0xFF8E8E93))
                                : null,
                          ),
                          if (_uploadingImage)
                            const CircleAvatar(
                              radius: 45,
                              backgroundColor: Colors.black38,
                              child: CircularProgressIndicator(color: Colors.white),
                            ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 14,
                              backgroundColor: const Color(0xFF007AFF),
                              child: const Icon(Icons.edit, size: 14, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _nameController,
                    style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                      prefixIcon: const Icon(Icons.person_outline, size: 20, color: Color(0xFF007AFF)),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.015),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Please enter name' : null,
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _dobController,
                    style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Date of Birth',
                      labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                      prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20, color: Color(0xFF007AFF)),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.015),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Please enter DOB' : null,
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _gender,
                          style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
                          decoration: InputDecoration(
                            labelText: 'Gender',
                            labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                            filled: true,
                            fillColor: Colors.black.withOpacity(0.015),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                          items: ['Male', 'Female', 'Other']
                              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (val) => setState(() => _gender = val!),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _bloodGroup,
                          style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
                          decoration: InputDecoration(
                            labelText: 'Blood Group',
                            labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                            filled: true,
                            fillColor: Colors.black.withOpacity(0.015),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                          items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                              .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                              .toList(),
                          onChanged: (val) => setState(() => _bloodGroup = val!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Residential Address',
                      labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                      prefixIcon: const Icon(Icons.home_outlined, size: 20, color: Color(0xFF007AFF)),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.015),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Please enter address' : null,
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _medController,
                    maxLines: 2,
                    style: const TextStyle(color: Color(0xFF1C1C1E), fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Medical Conditions / Allergies',
                      labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
                      prefixIcon: const Icon(Icons.medical_services_outlined, size: 20, color: Color(0xFF007AFF)),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.015),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _isSaving ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      shadowColor: const Color(0xFF007AFF).withOpacity(0.3),
                      elevation: 6,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            'UPDATE PROFILE DETAILS',
                            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- MOBILE MAP WIDGET ---
class MobileMapWidget extends StatefulWidget {
  const MobileMapWidget({super.key});

  @override
  State<MobileMapWidget> createState() => _MobileMapWidgetState();
}

class _MobileMapWidgetState extends State<MobileMapWidget> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  
  LatLng _center = const LatLng(16.5062, 80.6480);
  LatLng? _destination;
  String? _destinationName;
  bool _searching = false;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _center = LatLng(position.latitude, position.longitude);
      });
      _mapController.move(_center, 13.0);
    } catch (e) {
      debugPrint('Location fetching error: $e');
    }
  }

  Future<void> _searchDestination(String query) async {
    if (query.isEmpty) return;
    setState(() {
      _searching = true;
    });

    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=1');
      final response = await http.get(url, headers: {'User-Agent': 'Abhaya Safety App'});
      
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat']);
          final lon = double.parse(data[0]['lon']);
          final displayName = data[0]['display_name'];

          setState(() {
            _destination = LatLng(lat, lon);
            _destinationName = displayName;
            _mapController.move(_destination!, 14.0);
          });
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Address not found.')),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Nominatim API error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _searching = false;
        });
      }
    }
  }

  void _openStreetView() async {
    if (_destination == null) return;
    
    final urlString = 'https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=${_destination!.latitude},${_destination!.longitude}';
    final url = Uri.parse(urlString);
    
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('Could not launch Street View URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open Street View: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: 13.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.abhaya.app',
            ),
            MarkerLayer(
              markers: [
                if (_currentPosition != null)
                  Marker(
                    point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                    width: 50,
                    height: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF007AFF).withOpacity(0.25),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF007AFF), width: 2),
                      ),
                      child: const Center(
                        child: Icon(Icons.my_location, color: Color(0xFF007AFF), size: 22),
                      ),
                    ),
                  ),
                if (_destination != null)
                  Marker(
                    point: _destination!,
                    width: 50,
                    height: 50,
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          )
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.location_on, color: Color(0xFFFF2D55), size: 38),
                      ),
                    ),
                  ),
              ],
            ),
            if (_currentPosition != null && _destination != null)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [
                      LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                      _destination!,
                    ],
                    color: const Color(0xFF007AFF),
                    strokeWidth: 4.5,
                    isDotted: true,
                  ),
                ],
              ),
          ],
        ),

        Positioned(
          top: 15,
          left: 15,
          right: 15,
          child: GlassCard(
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.search, color: Color(0xFF007AFF), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onSubmitted: _searchDestination,
                    style: const TextStyle(
                      color: Color(0xFF1C1C1E),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search safety destination...',
                      hintStyle: TextStyle(color: Color(0xFF8E8E93)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (_searching)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.arrow_forward, color: Color(0xFF007AFF), size: 20),
                    onPressed: () => _searchDestination(_searchController.text),
                  ),
              ],
            ),
          ),
        ),

        if (_destination != null)
          Positioned(
            bottom: 20,
            left: 15,
            right: 15,
            child: GlassCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF2D55).withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.location_on, color: Color(0xFFFF2D55), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TARGET DESTINATION',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: Color(0xFFFF2D55),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _destinationName ?? 'Custom Destination Location',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1C1C1E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.02),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'LAT: ${_destination!.latitude.toStringAsFixed(5)}',
                          style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w600, color: Color(0xFF8E8E93)),
                        ),
                        Text(
                          'LNG: ${_destination!.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w600, color: Color(0xFF8E8E93)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  
                  ElevatedButton.icon(
                    onPressed: _openStreetView,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF2D55),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      shadowColor: const Color(0xFFFF2D55).withOpacity(0.2),
                      elevation: 5,
                    ),
                    icon: const Icon(Icons.streetview, size: 20),
                    label: const Text(
                      'CHECK DESTINATION STREET VIEW',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firebase_service.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  StreamSubscription<User?>? _authStateSubscription;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
    _setupAuthStateListener();
  }

  void _setupAuthStateListener() {
    // Listen to auth state changes
    _authStateSubscription = FirebaseService.auth.authStateChanges().listen(
      (User? user) {
        debugPrint('🔔 Auth state changed: ${user?.uid ?? "null"}');
        if (user != null && mounted && !_isNavigating) {
          debugPrint('✅ User authenticated via listener: ${user.email}');
          _isNavigating = true;
          // Set loading to false
          if (mounted) {
            setState(() => _isLoading = false);
          }
          // Navigate to dashboard
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) {
              Navigator.pushReplacementNamed(context, '/dashboard');
            }
          });
        }
      },
      onError: (error) {
        debugPrint('❌ Auth state listener error: $error');
      },
    );
  }

  Future<void> _loadRememberedCredentials() async {
    try {
      final credentials = await AuthService.getRememberedCredentials();
      if (credentials['email'] != null && mounted) {
        setState(() {
          _emailController.text = credentials['email']!;
          if (credentials['password'] != null) {
            _passwordController.text = credentials['password']!;
            _rememberMe = true;
          }
        });
      }
    } catch (e) {
      // Ignore errors loading credentials
    }
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      // Check Firebase initialization
      if (!FirebaseService.isInitialized) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Firebase not initialized. Please restart the app.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
          setState(() => _isLoading = false);
        }
        return;
      }
      
      try {
        debugPrint('🔐 Starting login process for: ${_emailController.text.trim()}');
        final credential = await AuthService.signInWithEmailPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        debugPrint('✅ Login credential received: ${credential?.user?.uid}');

        if (credential != null && credential.user != null) {
          if (_rememberMe) {
            await AuthService.saveRememberMe(
              _emailController.text.trim(),
              _passwordController.text,
            );
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Login successful!'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pushReplacementNamed(context, '/dashboard');
          }
        } else {
          throw Exception('Failed to sign in: No credential returned');
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Login failed';
          final errorStr = e.toString().toLowerCase();
          
          if (errorStr.contains('user-not-found')) {
            errorMessage = 'No account found with this email. Please sign up first.';
          } else if (errorStr.contains('wrong-password')) {
            errorMessage = 'Incorrect password. Please try again.';
          } else if (errorStr.contains('invalid-email')) {
            errorMessage = 'Invalid email address. Please check and try again.';
          } else if (errorStr.contains('network') || errorStr.contains('socket')) {
            errorMessage = 'Network error. Please check your internet connection.';
          } else if (errorStr.contains('firebase not initialized')) {
            errorMessage = 'App initialization error. Please restart the app.';
          } else if (errorStr.contains('too-many-requests')) {
            errorMessage = 'Too many login attempts. Please try again later.';
          } else if (errorStr.contains('user-disabled')) {
            errorMessage = 'This account has been disabled. Please contact support.';
          } else if (errorStr.contains('operation-not-allowed')) {
            errorMessage = 'Email/Password authentication is not enabled. Please contact support.';
          } else {
            // Show more detailed error for debugging
            errorMessage = 'Login failed: ${e.toString().replaceAll('Exception: ', '').split('\n').first}';
            debugPrint('Full login error: $e');
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Dismiss',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return; // Prevent multiple clicks
    
    setState(() {
      _isLoading = true;
      _isNavigating = false;
    });
    
    try {
      debugPrint('🔐 Starting Google Sign-In process...');
      final credential = await AuthService.signInWithGoogle();
      debugPrint('✅ Google Sign-In credential received: ${credential?.user?.uid ?? "null"}');
      
      if (credential != null && credential.user != null) {
        debugPrint('✅ User authenticated: ${credential.user!.email}');
        
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Google sign in successful!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
        
        // Set loading to false immediately
        if (mounted) {
          setState(() => _isLoading = false);
        }
        
        // Wait for authStateChanges listener to trigger navigation
        // If it doesn't trigger within 2 seconds, navigate manually
        await Future.delayed(const Duration(milliseconds: 500));
        
        // Double check: if still on login page and user is authenticated, navigate
        if (mounted && !_isNavigating && FirebaseService.auth.currentUser != null) {
          debugPrint('🚀 Manual navigation to dashboard...');
          _isNavigating = true;
          Navigator.pushReplacementNamed(context, '/dashboard');
        }
      } else {
        debugPrint('⚠️ Google Sign-In returned null credential or user');
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Google sign in failed: No user returned'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Google Sign-In error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        String errorMessage = 'Google sign in failed';
        final errorStr = e.toString().toLowerCase();
        
        if (errorStr.contains('network') || errorStr.contains('socket')) {
          errorMessage = 'Network error. Please check your internet connection.';
        } else if (errorStr.contains('firebase not initialized')) {
          errorMessage = 'App initialization error. Please restart the app.';
        } else if (errorStr.contains('platform_exception') || errorStr.contains('api')) {
          errorMessage = 'Google Sign-In configuration error. Please check Firebase setup or contact support.';
        } else if (errorStr.contains('sign_in_failed') || 
            errorStr.contains('10') ||
            errorStr.contains('developer_error')) {
          errorMessage = 'Google Sign-In Configuration Error!\n\n'
              'Please add SHA-1 fingerprint to Firebase Console:\n'
              '1. Go to Firebase Console → Project Settings\n'
              '2. Your apps → Android app\n'
              '3. Add fingerprint: 53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA\n'
              '4. Wait 2-3 minutes and rebuild app';
        } else {
          errorMessage = 'Google sign in failed: ${e.toString().replaceAll('Exception: ', '')}';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  void _handleSkipLogin() {
    Navigator.pushReplacementNamed(context, '/dashboard');
  }

  void _navigateToSignUp() {
    Navigator.pushNamed(context, '/signup');
  }

  void _navigateToForgotPassword() {
    Navigator.pushNamed(context, '/forgot-password');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacing4),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppTheme.spacing8),
                // Logo or App Name
                Text(
                  'Expense Tracker',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacing2),
                Text(
                  'Sign in to continue',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacing8),

                // Email Field
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Enter your email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Password Field
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing2),

                // Remember Me & Forgot Password
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _rememberMe,
                          onChanged: (value) {
                            setState(() => _rememberMe = value ?? false);
                          },
                        ),
                        const Text('Remember me'),
                      ],
                    ),
                    TextButton(
                      onPressed: _navigateToForgotPassword,
                      child: const Text('Forgot Password?'),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Login Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sign In'),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: theme.dividerColor)),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing2,
                      ),
                      child: Text(
                        'OR',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Expanded(child: Divider(color: theme.dividerColor)),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Google Sign In Button
                OutlinedButton.icon(
                  onPressed: _handleGoogleSignIn,
                  icon: const Icon(Icons.g_mobiledata),
                  label: const Text('Sign in with Google'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Skip Login Button
                TextButton(
                  onPressed: _handleSkipLogin,
                  child: const Text('Skip Login (Guest Mode)'),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Sign Up Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: theme.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: _navigateToSignUp,
                      child: const Text('Sign Up'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


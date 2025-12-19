import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firebase_service.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  StreamSubscription<User?>? _authStateSubscription;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final credential = await AuthService.signUpWithEmailPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
        );

        if (credential != null && credential.user != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushReplacementNamed(context, '/dashboard');
        } else {
          throw Exception('Failed to create account');
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Sign up failed';
          final errorStr = e.toString().toLowerCase();
          
          if (errorStr.contains('email-already-in-use')) {
            errorMessage = 'Email already registered. Please sign in instead.';
          } else if (errorStr.contains('weak-password')) {
            errorMessage = 'Password is too weak. Please use at least 6 characters.';
          } else if (errorStr.contains('invalid-email')) {
            errorMessage = 'Invalid email address. Please check and try again.';
          } else if (errorStr.contains('network') || errorStr.contains('socket')) {
            errorMessage = 'Network error. Please check your internet connection.';
          } else if (errorStr.contains('firebase not initialized')) {
            errorMessage = 'App initialization error. Please restart the app.';
          } else if (errorStr.contains('operation-not-allowed')) {
            errorMessage = 'Email/Password authentication is not enabled. Please contact support.';
          } else {
            errorMessage = 'Sign up failed: ${e.toString().replaceAll('Exception: ', '')}';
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
        
        // Double check: if still on signup page and user is authenticated, navigate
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Up'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacing4),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppTheme.spacing4),
                Text(
                  'Create Account',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacing2),
                Text(
                  'Sign up to get started',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing8),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing4),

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
                const SizedBox(height: AppTheme.spacing4),

                // Confirm Password Field
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Confirm your password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => 
                          _obscureConfirmPassword = !_obscureConfirmPassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing6),

                // Sign Up Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleSignUp,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sign Up'),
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
                  label: const Text('Sign up with Google'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Login Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: theme.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Sign In'),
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


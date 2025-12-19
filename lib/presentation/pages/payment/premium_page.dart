import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/models/activity_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/hive_helper.dart';

class PremiumPage extends ConsumerStatefulWidget {
  const PremiumPage({super.key});

  @override
  ConsumerState<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends ConsumerState<PremiumPage> {
  late PaymentService _paymentService;
  bool _isPremium = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _paymentService = PaymentService();
    _checkPremiumStatus();
    _initializePayment();
  }

  Future<void> _checkPremiumStatus() async {
    setState(() => _isLoading = true);
    try {
      final prefs = HiveHelper.box;
      _isPremium = prefs.get('is_premium', defaultValue: false) as bool;

      // Also check from Firestore if authenticated
      if (FirebaseService.isAuthenticated) {
        final userId = FirebaseService.currentUser!.uid;
        final userDoc = await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .get();
        
        if (userDoc.exists) {
          final data = userDoc.data();
          _isPremium = data?['isPremium'] == true;
          await prefs.put('is_premium', _isPremium);
        }
      }
    } catch (e) {
      debugPrint('Error checking premium status: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _initializePayment() {
    _paymentService.initialize(
      onSuccess: (PaymentSuccessResponse response) async {
        debugPrint('Payment Success: ${response.paymentId}');
        
        try {
          // Mark as premium
          final prefs = HiveHelper.box;
          await prefs.put('is_premium', true);

          // Save to Firestore if authenticated
          if (FirebaseService.isAuthenticated) {
            final userId = FirebaseService.currentUser!.uid;
            
            // Update user document
            await FirebaseService.firestore
                .collection(AppConstants.usersCollection)
                .doc(userId)
                .update({
              'isPremium': true,
              'premiumSince': DateTime.now().toIso8601String(),
              'updatedAt': DateTime.now().toIso8601String(),
            });

            // Save payment record
            await FirebaseService.firestore
                .collection(AppConstants.paymentsCollection)
                .add({
              'userId': userId,
              'amount': 499.0,
              'currency': 'INR',
              'paymentId': response.paymentId,
              'orderId': response.orderId,
              'signature': response.signature,
              'plan': 'premium',
              'status': 'success',
              'createdAt': DateTime.now().toIso8601String(),
            });

            // Log premium activation activity
            try {
              await ActivityService.logActivity(ActivityModel(
                userId: userId,
                type: ActivityType.premiumActivated,
                timestamp: DateTime.now(),
                screenName: 'Premium Page',
                inputData: {
                  'paymentId': response.paymentId ?? '',
                  'orderId': response.orderId ?? '',
                  'amount': 499.0,
                },
                notes: 'Premium subscription activated successfully',
              ));
            } catch (e) {
              debugPrint('Failed to log premium activity: $e');
            }
          }

          // Show notification
          final notificationService = NotificationService();
          await notificationService.showPaymentSuccessNotification();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('🎉 Premium activated successfully!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
            setState(() => _isPremium = true);
          }
        } catch (e) {
          debugPrint('Error saving premium status: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Payment successful but failed to activate premium: $e'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      },
      onFailure: (PaymentFailureResponse response) {
        debugPrint('Payment Failed: ${response.message}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Payment failed: ${response.message ?? "Unknown error"}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      onExternalWallet: (ExternalWalletResponse response) {
        debugPrint('External Wallet: ${response.walletName}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('External wallet selected: ${response.walletName}'),
            ),
          );
        }
      },
    );
  }

  Future<void> _purchasePremium() async {
    try {
      final user = FirebaseService.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to purchase premium'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Generate order ID
      final orderId = const Uuid().v4();
      final amount = 499.0; // ₹499

      await _paymentService.initiatePremiumPayment(
        orderId: orderId,
        userId: user.uid,
        userName: user.displayName ?? 'User',
        userEmail: user.email ?? '',
        userContact: user.phoneNumber ?? '9999999999',
        amount: amount,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to initiate payment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _paymentService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _isPremium
              ? _buildPremiumActiveView(theme)
              : _buildPremiumPurchaseView(theme),
    );
  }

  Widget _buildPremiumActiveView(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacing4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTheme.spacing8),
          Icon(
            Icons.verified,
            size: 80,
            color: Colors.green,
          ),
          const SizedBox(height: AppTheme.spacing4),
          Text(
            'Premium Active!',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacing2),
          Text(
            'You have access to all premium features',
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacing8),
          _buildFeatureCard(theme, 'Unlimited Scans', Icons.document_scanner, true, 
              'Scan unlimited receipts and documents'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Full AI Summaries', Icons.auto_awesome, true,
              'Get detailed AI summaries'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Auto Trip Tracking', Icons.location_on, true,
              'Automatic GPS-based trip tracking'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Ad-Free Experience', Icons.block, true,
              'No advertisements'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Cloud Backup & Sync', Icons.cloud_sync, true,
              'Automatic backup and sync'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Advanced Analytics', Icons.analytics, true,
              'Detailed insights and reports'),
        ],
      ),
    );
  }

  Widget _buildPremiumPurchaseView(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacing4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTheme.spacing4),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacing6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(Icons.star, size: 60, color: Colors.white),
                const SizedBox(height: AppTheme.spacing4),
                Text(
                  'Upgrade to Premium',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacing2),
                Text(
                  'Unlock all features',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacing6),
          
          // Price
          Container(
            padding: const EdgeInsets.all(AppTheme.spacing4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.primary, width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '₹499',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  'One-time payment',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacing6),

          // Features
          Text(
            'Premium Features:',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacing4),
          _buildFeatureCard(theme, 'Unlimited Document Scans', Icons.document_scanner, false, 
              'Scan unlimited receipts, bills, and documents'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Full AI-Powered Summaries', Icons.auto_awesome, false,
              'Get detailed AI summaries of all your scanned documents'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Automatic Trip Tracking', Icons.location_on, false,
              'Track business trips automatically with GPS'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Ad-Free Experience', Icons.block, false,
              'Enjoy the app without any advertisements'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Priority Support', Icons.support_agent, false,
              'Get priority customer support for all your queries'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Cloud Backup & Sync', Icons.cloud_sync, false,
              'Automatic backup and sync across all your devices'),
          const SizedBox(height: AppTheme.spacing3),
          _buildFeatureCard(theme, 'Advanced Analytics', Icons.analytics, false,
              'Get detailed insights and expense reports'),
          const SizedBox(height: AppTheme.spacing6),

          // Purchase Button
          ElevatedButton(
            onPressed: _purchasePremium,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Upgrade to Premium - ₹499',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: AppTheme.spacing2),
          Text(
            'Secure payment via Razorpay',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(ThemeData theme, String title, IconData icon, bool isActive, [String? description]) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacing4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? Colors.green : theme.colorScheme.outline.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isActive ? Colors.green : theme.colorScheme.primary,
            size: 28,
          ),
          const SizedBox(width: AppTheme.spacing4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isActive)
            const Icon(Icons.check_circle, color: Colors.green),
        ],
      ),
    );
  }
}


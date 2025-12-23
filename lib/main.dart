import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/firebase_service.dart';
import 'core/services/admob_service.dart';
import 'core/utils/hive_helper.dart';
import 'presentation/pages/auth/login_page.dart';
import 'presentation/pages/auth/signup_page.dart';
import 'presentation/pages/auth/forgot_password_page.dart';
import 'presentation/pages/dashboard/dashboard_page.dart';
import 'presentation/pages/scanner/scanner_page.dart';
import 'presentation/pages/scanner/document_history_page.dart';
import 'presentation/pages/scanner/document_detail_page.dart';
import 'presentation/pages/expenses/expense_form_page.dart';
import 'presentation/pages/trips/trip_tracking_page.dart';
import 'presentation/pages/activities/activity_center_page.dart';
import 'presentation/pages/profile/profile_page.dart';
import 'presentation/pages/profile/edit_profile_page.dart';
import 'presentation/pages/notifications/notifications_page.dart';
import 'presentation/pages/help/help_support_page.dart';
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Initialize Firebase (with error handling)
    await FirebaseService.initialize();
    
    // Initialize Notifications
    await NotificationService().initialize();
    
    // Initialize AdMob
    await AdMobService.initialize();
  } catch (e) {
    debugPrint('Initialization error: $e');
  }
  
  try {
    // Initialize Hive
    await HiveHelper.init();
    await HiveHelper.openBoxes();
  } catch (e) {
    debugPrint('Hive init error: $e');
  }
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);
    
    return MaterialApp(
      title: 'Expense Tracker & Scanner',
      debugShowCheckedModeBanner: false,
      theme: theme,
      themeMode: themeNotifier.themeMode,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignUpPage(),
        '/forgot-password': (context) => const ForgotPasswordPage(),
        '/dashboard': (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return DashboardPage(
            successMessage: args is Map<String, dynamic> ? args['message'] : null,
          );
        },
        '/scanner': (context) => const ScannerPage(),
        '/expense-form': (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return ExpenseFormPage(
            initialData: args is Map<String, dynamic> ? args : null,
          );
        },
        '/trip-tracking': (context) => const TripTrackingPage(),
        '/document-history': (context) => const DocumentHistoryPage(),
        '/activity-center': (context) => const ActivityCenterPage(),
        '/profile': (context) => const ProfilePage(),
        '/edit-profile': (context) => const EditProfilePage(),
        '/notifications': (context) => const NotificationsPage(),
        '/help-support': (context) => const HelpSupportPage(),
            '/document-detail': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              if (args is Map<String, dynamic> && args['document'] != null) {
                return DocumentDetailPage(
                  document: args['document'] as Map<String, dynamic>,
                );
              }
              // Fallback: return empty document if no arguments
              return DocumentDetailPage(
                document: {},
              );
            },
          },
    );
  }
}

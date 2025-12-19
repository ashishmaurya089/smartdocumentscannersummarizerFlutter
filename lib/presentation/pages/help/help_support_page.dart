import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';

class HelpSupportPage extends ConsumerStatefulWidget {
  const HelpSupportPage({super.key});

  @override
  ConsumerState<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends ConsumerState<HelpSupportPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacing4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  children: [
                    Icon(
                      Icons.help_outline,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: AppTheme.spacing4),
                    Text(
                      'How can we help you?',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    Text(
                      'Find answers to common questions or contact our support team',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing6),

            // Quick Help Topics
            _buildSectionTitle(theme, 'Quick Help Topics'),
            _buildHelpCard(
              theme,
              'Getting Started',
              'Learn how to use the app',
              Icons.play_circle_outline,
              () => _showGettingStarted(context, theme),
            ),
            _buildHelpCard(
              theme,
              'Document Scanning',
              'How to scan and process documents',
              Icons.document_scanner,
              () => _showDocumentScanningHelp(context, theme),
            ),
            _buildHelpCard(
              theme,
              'Expense Tracking',
              'Track and manage your expenses',
              Icons.receipt_long,
              () => _showExpenseTrackingHelp(context, theme),
            ),
            _buildHelpCard(
              theme,
              'Account & Settings',
              'Manage your account and preferences',
              Icons.settings,
              () => _showAccountHelp(context, theme),
            ),
            _buildHelpCard(
              theme,
              'Troubleshooting',
              'Common issues and solutions',
              Icons.build,
              () => _showTroubleshootingHelp(context, theme),
            ),

            const SizedBox(height: AppTheme.spacing6),

            // Contact Support
            _buildSectionTitle(theme, 'Contact Support'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.email),
                    title: const Text('Email Support'),
                    subtitle: const Text('support@expensetracker.app'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _launchEmail(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone),
                    title: const Text('Phone Support'),
                    subtitle: const Text('+1 (555) 123-4567'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _launchPhone(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacing6),

            // Resources
            _buildSectionTitle(theme, 'Resources'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.article),
                    title: const Text('FAQ'),
                    subtitle: const Text('Frequently asked questions'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showFAQ(context, theme),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showPrivacyPolicy(context, theme),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.description),
                    title: const Text('Terms of Service'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showTermsOfService(context, theme),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacing6),

            // App Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  children: [
                    Text(
                      AppConstants.appName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing1),
                    Text(
                      'Version ${AppConstants.appVersion}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    Text(
                      '© 2024 Expense Tracker & Scanner. All rights reserved.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacing2),
      child: Text(
        title,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHelpCard(
    ThemeData theme,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacing2),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showGettingStarted(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Getting Started'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpItem('1. Sign Up or Login', 'Create an account or sign in with Google'),
              _buildHelpItem('2. Scan Documents', 'Use the camera to scan receipts and bills'),
              _buildHelpItem('3. Track Expenses', 'Add expenses manually or from scanned documents'),
              _buildHelpItem('4. View Dashboard', 'See your total expenses and deductions'),
              _buildHelpItem('5. Export Reports', 'Generate PDF or CSV reports for tax filing'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDocumentScanningHelp(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Document Scanning'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpItem('Camera Scan', 'Tap the camera icon to capture a document'),
              _buildHelpItem('Gallery Import', 'Select an existing image from your gallery'),
              _buildHelpItem('OCR Processing', 'Text is automatically extracted from images'),
              _buildHelpItem('AI Summary', 'Get structured data extraction (Premium feature)'),
              _buildHelpItem('Save & Organize', 'All documents are saved and searchable'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showExpenseTrackingHelp(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Expense Tracking'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpItem('Add Expense', 'Manually add expenses with categories'),
              _buildHelpItem('Attach Receipt', 'Take a photo of your receipt'),
              _buildHelpItem('Categories', 'Organize by Fuel, Food, Parking, etc.'),
              _buildHelpItem('View Totals', 'See total expenses and estimated deductions'),
              _buildHelpItem('Export Data', 'Generate reports for tax purposes'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAccountHelp(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Account & Settings'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpItem('Edit Profile', 'Update your name, email, and profile picture'),
              _buildHelpItem('Auto Backup', 'Enable automatic data backup to cloud'),
              _buildHelpItem('Theme Customization', 'Choose from 14 color themes'),
              _buildHelpItem('Notifications', 'Manage push notification preferences'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTroubleshootingHelp(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Troubleshooting'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHelpItem('App Crashes', 'Try restarting the app or clearing cache'),
              _buildHelpItem('Scan Not Working', 'Ensure camera permissions are granted'),
              _buildHelpItem('Sync Issues', 'Check your internet connection'),
              _buildHelpItem('Login Problems', 'Reset password or try Google Sign-In'),
              _buildHelpItem('Data Missing', 'Check if you\'re logged in and sync is enabled'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacing3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  void _showFAQ(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Frequently Asked Questions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFAQItem('How do I scan a document?', 'Tap the "Scan Document" button, then use your camera or select from gallery.'),
              _buildFAQItem('Is my data secure?', 'Yes, all data is encrypted and stored securely. We use Firebase for authentication and data storage.'),
              _buildFAQItem('Can I use the app offline?', 'Yes, the app works offline. Data syncs automatically when you\'re connected.'),
              _buildFAQItem('How do I export my data?', 'Go to Dashboard → Export Reports to generate PDF or CSV files.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacing3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            answer,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: SingleChildScrollView(
          child: const Text(
            'We respect your privacy. Your data is encrypted and stored securely. We do not share your personal information with third parties. For the complete privacy policy, please visit our website.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTermsOfService(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms of Service'),
        content: SingleChildScrollView(
          child: const Text(
            'By using this app, you agree to our terms of service. The app is provided "as is" without warranties. Users are responsible for the accuracy of their data. For complete terms, please visit our website.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchEmail() async {
    try {
      final Uri emailUri = Uri(
        scheme: 'mailto',
        path: 'support@expensetracker.app',
        query: 'subject=Support Request&body=',
      );
      if (await url_launcher.canLaunchUrl(emailUri)) {
        await url_launcher.launchUrl(emailUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Email: support@expensetracker.app')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email: support@expensetracker.app')),
        );
      }
    }
  }

  Future<void> _launchPhone() async {
    try {
      final Uri phoneUri = Uri(scheme: 'tel', path: '+15551234567');
      if (await url_launcher.canLaunchUrl(phoneUri)) {
        await url_launcher.launchUrl(phoneUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Phone: +1 (555) 123-4567')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Phone: +1 (555) 123-4567')),
        );
      }
    }
  }
}


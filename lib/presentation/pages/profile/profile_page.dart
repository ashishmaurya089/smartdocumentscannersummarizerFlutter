import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:async';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/hive_helper.dart';
import '../../../data/repositories/document_repository.dart';
import '../../../data/repositories/expense_repository.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _notificationsEnabled = true;
  bool _autoBackup = false;
  int _scanQuality = 85;
  String? _profileImagePath;
  AppColorScheme _selectedColorScheme = AppColorScheme.blue;
  ThemeMode _selectedThemeMode = ThemeMode.system;
  bool _isPremium = false;
  Timer? _backupTimer;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _setupAutoBackup();
  }

  @override
  void dispose() {
    _backupTimer?.cancel();
    super.dispose();
  }

  void _setupAutoBackup() {
    // Check for auto backup every hour
    _backupTimer = Timer.periodic(const Duration(hours: 1), (timer) async {
      final prefs = HiveHelper.box;
      final autoBackupEnabled =
          prefs.get('auto_backup', defaultValue: false) as bool;

      if (autoBackupEnabled && FirebaseService.isAuthenticated) {
        final isNeeded = await BackupService.isBackupNeeded();
        if (isNeeded) {
          await BackupService.performAutoBackup();
        }
      }
    });
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = HiveHelper.box;
      final themeNotifier = ref.read(themeProvider.notifier);

      // Load local settings first
      final notificationsEnabled = prefs.get(
        'notifications_enabled',
        defaultValue: true,
      );
      final autoBackup = prefs.get('auto_backup', defaultValue: false);
      final scanQuality = prefs.get('scan_quality', defaultValue: 85);
      final profileImagePath = prefs.get('profile_image_path');
      final selectedColorScheme = themeNotifier.currentScheme;
      final selectedThemeMode = themeNotifier.themeMode;
      var isPremium = prefs.get('is_premium', defaultValue: false) as bool;

      // Check from Firestore if authenticated
      if (FirebaseService.isAuthenticated) {
        try {
          final userId = FirebaseService.currentUser!.uid;
          final userDoc = await FirebaseService.firestore
              .collection(AppConstants.usersCollection)
              .doc(userId)
              .get();
          if (userDoc.exists) {
            final data = userDoc.data();
            isPremium = data?['isPremium'] == true;
            await prefs.put('is_premium', isPremium);
          }
        } catch (e) {
          // Use local value if Firestore check fails
        }
      }

      // Update state with all loaded values
      if (mounted) {
        setState(() {
          _notificationsEnabled = notificationsEnabled;
          _autoBackup = autoBackup;
          _scanQuality = scanQuality;
          _profileImagePath = profileImagePath?.toString();
          _selectedColorScheme = selectedColorScheme;
          _selectedThemeMode = selectedThemeMode;
          _isPremium = isPremium;
        });
      }
    } catch (e) {
      // Use defaults if loading fails
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = HiveHelper.box;
      await prefs.put('notifications_enabled', _notificationsEnabled);
      await prefs.put('auto_backup', _autoBackup);
      await prefs.put('scan_quality', _scanQuality);
      if (_profileImagePath != null) {
        await prefs.put('profile_image_path', _profileImagePath);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save settings: $e')));
      }
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (image != null) {
        setState(() {
          _profileImagePath = image.path;
        });
        await _saveSettings();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseService.currentUser;
    final isAuthenticated = FirebaseService.isAuthenticated;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacing4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _pickProfileImage,
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        backgroundImage:
                            _profileImagePath != null &&
                                File(_profileImagePath!).existsSync()
                            ? FileImage(File(_profileImagePath!))
                            : user?.photoURL != null
                            ? NetworkImage(user!.photoURL!)
                            : null,
                        child:
                            _profileImagePath == null && user?.photoURL == null
                            ? Icon(
                                Icons.person,
                                size: 40,
                                color: theme.colorScheme.onPrimaryContainer,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacing4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? user?.email ?? 'Guest User',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing1),
                          Text(
                            user?.email ?? 'Not signed in',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing1),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacing2,
                              vertical: AppTheme.spacing1,
                            ),
                            decoration: BoxDecoration(
                              color: (_isPremium && isAuthenticated)
                                  ? Colors.green.withOpacity(0.2)
                                  : Colors.grey.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              (_isPremium && isAuthenticated)
                                  ? 'Premium'
                                  : 'Free',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isAuthenticated
                                    ? Colors.green
                                    : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: _pickProfileImage,
                      tooltip: 'Change profile picture',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),

            // Statistics
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing3),
                    FutureBuilder<Map<String, dynamic>>(
                      future: _loadStatistics(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final stats = snapshot.data ?? {};
                        return Row(
                          children: [
                            Expanded(
                              child: _buildStatItem(
                                theme,
                                'Documents',
                                '${stats['documents'] ?? 0}',
                                Icons.description,
                              ),
                            ),
                            Expanded(
                              child: _buildStatItem(
                                theme,
                                'Expenses',
                                '${stats['expenses'] ?? 0}',
                                Icons.receipt,
                              ),
                            ),
                            Expanded(
                              child: _buildStatItem(
                                theme,
                                'Total Saved',
                                '₹${stats['total'] ?? '0.00'}',
                                Icons.currency_rupee,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),

            // Settings Sections
            _buildSectionTitle(theme, 'Appearance'),
            _buildSettingsCard(theme, [
              ListTile(
                leading: const Icon(Icons.palette),
                title: const Text('Color Theme'),
                subtitle: Text(_selectedColorScheme.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showColorThemePicker(context),
              ),
              ListTile(
                leading: Icon(
                  _selectedThemeMode == ThemeMode.light
                      ? Icons.light_mode
                      : _selectedThemeMode == ThemeMode.dark
                      ? Icons.dark_mode
                      : Icons.brightness_auto,
                ),
                title: const Text('Theme Mode'),
                subtitle: Text(
                  _selectedThemeMode == ThemeMode.light
                      ? 'Light'
                      : _selectedThemeMode == ThemeMode.dark
                      ? 'Dark'
                      : 'System Default',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showThemeModePicker(context),
              ),
            ]),

            const SizedBox(height: AppTheme.spacing4),
            _buildSectionTitle(theme, 'General Settings'),
            _buildSettingsCard(theme, [
              _buildSwitchTile(
                theme,
                'Notifications',
                'Enable push notifications',
                Icons.notifications,
                _notificationsEnabled,
                (value) {
                  setState(() => _notificationsEnabled = value);
                  _saveSettings();
                },
              ),
              _buildSwitchTile(
                theme,
                'Auto Backup',
                'Automatically backup your data to cloud',
                Icons.backup,
                _autoBackup,
                (value) async {
                  setState(() => _autoBackup = value);
                  await _saveSettings();

                  if (value) {
                    // Perform immediate backup when enabled
                    if (FirebaseService.isAuthenticated) {
                      final result = await BackupService.performManualBackup();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result['success'] == true
                                  ? 'Backup completed successfully'
                                  : 'Backup failed. Please try again.',
                            ),
                            backgroundColor: result['success'] == true
                                ? Colors.green
                                : Colors.red,
                          ),
                        );
                      }
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please login to enable auto backup'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        setState(() => _autoBackup = false);
                        await _saveSettings();
                      }
                    }
                  }
                },
              ),
            ]),

            const SizedBox(height: AppTheme.spacing4),
            _buildSectionTitle(theme, 'Scanner Settings'),
            _buildSettingsCard(theme, [
              ListTile(
                leading: const Icon(Icons.high_quality),
                title: const Text('Scan Quality'),
                subtitle: Text('$_scanQuality%'),
                trailing: SizedBox(
                  width: 200,
                  child: Slider(
                    value: _scanQuality.toDouble(),
                    min: 50,
                    max: 100,
                    divisions: 10,
                    label: '$_scanQuality%',
                    onChanged: (value) {
                      setState(() => _scanQuality = value.toInt());
                      _saveSettings();
                    },
                  ),
                ),
              ),
            ]),

            const SizedBox(height: AppTheme.spacing4),
            _buildSectionTitle(theme, 'Account'),
            _buildSettingsCard(theme, [
              if (isAuthenticated) ...[
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('Edit Profile'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final result = await Navigator.pushNamed(
                      context,
                      '/edit-profile',
                    );
                    if (result == true && mounted) {
                      // Profile was updated, reload settings
                      _loadSettings();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile updated successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.storage),
                title: const Text('Storage & Data'),
                subtitle: const Text('Manage your storage'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _showStorageDialog(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.help),
                title: const Text('Help & Support'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushNamed(context, '/help-support');
                },
              ),
              ListTile(
                leading: const Icon(Icons.info),
                title: const Text('About'),
                subtitle: Text('Version ${AppConstants.appVersion}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _showAboutDialog(context);
                },
              ),
              if (isAuthenticated)
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: _signOut,
                ),
            ]),

            const SizedBox(height: AppTheme.spacing6),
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
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(ThemeData theme, List<Widget> children) {
    return Card(child: Column(children: children));
  }

  Widget _buildSwitchTile(
    ThemeData theme,
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool>? onChanged,
  ) {
    return Opacity(
      opacity: onChanged != null ? 1.0 : 0.5,
      child: SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildStatItem(
    ThemeData theme,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 32),
        const SizedBox(height: AppTheme.spacing1),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  Future<Map<String, dynamic>> _loadStatistics() async {
    try {
      final documents = await DocumentRepository.getAllDocuments();
      final expenses = await ExpenseRepository.getAllExpenses();
      final total = ExpenseRepository.getTotalExpenses(expenses);
      return {
        'documents': documents.length,
        'expenses': expenses.length,
        'total': total.toStringAsFixed(2),
      };
    } catch (e) {
      return {'documents': 0, 'expenses': 0, 'total': '0.00'};
    }
  }

  void _showStorageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Storage & Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Local Storage: Used for offline access'),
            const SizedBox(height: AppTheme.spacing2),
            const Text('Cloud Storage: Synced across devices'),
            const SizedBox(height: AppTheme.spacing2),
            ElevatedButton(
              onPressed: () async {
                // Clear local cache
                await HiveHelper.clearGuestData();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cache cleared')),
                  );
                }
              },
              child: const Text('Clear Cache'),
            ),
          ],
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

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: AppConstants.appVersion,
      applicationIcon: const Icon(Icons.description, size: 48),
      children: [
        const Text('Smart Document Scanner & Expense Tracker'),
        const SizedBox(height: AppTheme.spacing2),
        const Text(
          'Track your expenses and scan documents with AI-powered summaries.',
        ),
      ],
    );
  }

  void _showColorThemePicker(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Color Theme'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
            ),
            itemCount: AppColorScheme.values.length,
            itemBuilder: (context, index) {
              final scheme = AppColorScheme.values[index];
              final isSelected = _selectedColorScheme == scheme;

              return GestureDetector(
                onTap: () {
                  setState(() => _selectedColorScheme = scheme);
                  ref.read(themeProvider.notifier).setColorScheme(scheme);
                  Navigator.pop(context);
                  _saveSettings();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? scheme.primary : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        scheme.name,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? scheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_circle,
                          color: scheme.primary,
                          size: 16,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showThemeModePicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme Mode'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Row(
                children: [
                  Icon(Icons.light_mode),
                  SizedBox(width: 8),
                  Text('Light'),
                ],
              ),
              value: ThemeMode.light,
              groupValue: _selectedThemeMode,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedThemeMode = value);
                  ref.read(themeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                  _saveSettings();
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Row(
                children: [
                  Icon(Icons.dark_mode),
                  SizedBox(width: 8),
                  Text('Dark'),
                ],
              ),
              value: ThemeMode.dark,
              groupValue: _selectedThemeMode,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedThemeMode = value);
                  ref.read(themeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                  _saveSettings();
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Row(
                children: [
                  Icon(Icons.brightness_auto),
                  SizedBox(width: 8),
                  Text('System Default'),
                ],
              ),
              value: ThemeMode.system,
              groupValue: _selectedThemeMode,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedThemeMode = value);
                  ref.read(themeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                  _saveSettings();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

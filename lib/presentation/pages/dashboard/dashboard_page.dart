import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/document_repository.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/models/activity_model.dart';

class DashboardPage extends ConsumerStatefulWidget {
  final String? successMessage;

  const DashboardPage({super.key, this.successMessage});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  double _totalExpenses = 0.0;
  double _totalMiles = 0.0;
  double _estimatedDeduction = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    // Show success message if provided (when navigated from expense form)
    if (widget.successMessage != null && widget.successMessage!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(widget.successMessage!),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        });
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload when coming back to this page
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  @override
  void didUpdateWidget(DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload if success message changed (navigated with arguments)
    if (widget.successMessage != null && 
        widget.successMessage != oldWidget.successMessage) {
      _loadDashboardData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && widget.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(widget.successMessage!),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        });
      });
    }
  }

  Future<void> _loadDashboardData() async {
    try {
      final expenses = await ExpenseRepository.getAllExpenses();
      // Load documents for recent activity
      await DocumentRepository.getAllDocuments();

      setState(() {
        _totalExpenses = ExpenseRepository.getTotalExpenses(expenses);
        // Calculate estimated deduction (simplified: expenses * 0.3)
        _estimatedDeduction = _totalExpenses * 0.3;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/notifications');
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.account_circle_outlined),
            itemBuilder: (context) => [
              if (FirebaseService.isAuthenticated) ...[
                PopupMenuItem(
                  child: const Row(
                    children: [
                      Icon(Icons.person, size: 20),
                      SizedBox(width: 8),
                      Text('Profile'),
                    ],
                  ),
                  onTap: () async {
                    await Future.delayed(Duration.zero);
                    if (context.mounted) {
                      Navigator.pushNamed(context, '/profile');
                    }
                  },
                ),
                PopupMenuItem(
                  child: const Row(
                    children: [
                      Icon(Icons.logout, size: 20),
                      SizedBox(width: 8),
                      Text('Sign Out'),
                    ],
                  ),
                  onTap: () async {
                    await Future.delayed(Duration.zero);
                    await FirebaseService.auth.signOut();
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (route) => false,
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacing4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Stats Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimated Deduction',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    _isLoading
                        ? const CircularProgressIndicator()
                        : Text(
                            '₹ ${_estimatedDeduction.toStringAsFixed(2)}',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                    const SizedBox(height: AppTheme.spacing4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMiniStat(
                            theme,
                            'Total Miles',
                            '${_totalMiles.toStringAsFixed(2)} km',
                            Icons.straighten,
                          ),
                        ),
                        Expanded(
                          child: _buildMiniStat(
                            theme,
                            'Expenses',
                            '₹ ${_totalExpenses.toStringAsFixed(2)}',
                            Icons.currency_rupee,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),

            // Quick Actions
            Text(
              'Quick Actions',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacing2),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    theme,
                    'Scan Document',
                    Icons.document_scanner,
                    AppTheme.primaryColor,
                    () {
                      Navigator.pushNamed(context, '/scanner');
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacing2),
                Expanded(
                  child: _buildActionCard(
                    context,
                    theme,
                    'Add Expense',
                    Icons.add_circle_outline,
                    AppTheme.secondaryColor,
                    () async {
                      // Navigate to expense form and wait for result
                      debugPrint('Navigating to expense form...');
                      final result = await Navigator.pushNamed(
                        context,
                        '/expense-form',
                      );
                      
                      debugPrint('Received result from expense form: $result');
                      
                      // If expense was saved, refresh dashboard and show message
                      if (result != null && result is Map<String, dynamic>) {
                        debugPrint('Result is valid map: ${result.toString()}');
                        if (result['success'] == true) {
                          debugPrint('Expense saved successfully. Refreshing dashboard...');
                          // Refresh dashboard data
                          await _loadDashboardData();
                          
                          // Show success message
                          if (mounted && result['message'] != null) {
                            debugPrint('Showing success message: ${result['message']}');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(result['message']),
                                backgroundColor: Colors.green,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        }
                      } else {
                        debugPrint('No result or invalid result. Refreshing anyway...');
                        // Just refresh in case something changed
                        _loadDashboardData();
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing2),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    theme,
                    'Track Trip',
                    Icons.location_on,
                    AppTheme.warningColor,
                    () {
                      Navigator.pushNamed(context, '/trip-tracking');
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacing2),
                Expanded(
                  child: _buildActionCard(
                    context,
                    theme,
                    'History',
                    Icons.history,
                    AppTheme.errorColor,
                    () {
                      Navigator.pushNamed(context, '/document-history');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing2),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    theme,
                    'Activities',
                    Icons.timeline,
                    Colors.purple,
                    () {
                      Navigator.pushNamed(context, '/activity-center');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing6),

            // Recent Activity
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Activity',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: _loadDashboardData,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing2),
            RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: FutureBuilder<List<dynamic>>(
                future: _loadRecentActivity(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(AppTheme.spacing4),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    );
                  }

                  final items = snapshot.data ?? [];
                  if (items.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.spacing4),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.history,
                                size: 48,
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.5,
                                ),
                              ),
                              const SizedBox(height: AppTheme.spacing2),
                              Text(
                                'No recent activity',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length > 5 ? 5 : items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: AppTheme.spacing2,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: item['type'] == 'expense'
                                ? theme.colorScheme.secondaryContainer
                                : theme.colorScheme.primaryContainer,
                            child: Icon(
                              item['icon'] as IconData? ??
                                  (item['type'] == 'expense'
                                      ? Icons.receipt
                                      : Icons.description),
                              color: item['type'] == 'expense'
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            item['title'] ?? 'Item',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['subtitle'] ?? ''),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(item['date']),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                          trailing: Text(
                            item['amount'] ?? '',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          onTap: () async {
                            if (item['type'] == 'document' ||
                                item['type'].toString().contains('scan') ||
                                item['type'].toString().contains('ocr')) {
                              Navigator.pushNamed(context, '/document-history');
                            } else if (item['type'] == 'expense' ||
                                item['type'].toString().contains('expense')) {
                              // Navigate to expense form and wait for result
                              final result = await Navigator.pushNamed(
                                context,
                                '/expense-form',
                              );
                              
                              // If expense was saved, refresh dashboard
                              if (result != null && result is Map<String, dynamic>) {
                                if (result['success'] == true) {
                                  await _loadDashboardData();
                                  if (mounted && result['message'] != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(result['message']),
                                        backgroundColor: Colors.green,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                }
                              } else {
                                _loadDashboardData();
                              }
                            } else if (item['activityId'] != null) {
                              Navigator.pushNamed(context, '/activity-center');
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(
    ThemeData theme,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: AppTheme.spacing1),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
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

  Widget _buildActionCard(
    BuildContext context,
    ThemeData theme,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacing4),
          child: Column(
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: AppTheme.spacing2),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadRecentActivity() async {
    try {
      final List<Map<String, dynamic>> activities = [];

      // Get activities from ActivityService (most reliable)
      try {
        final allActivities = await ActivityService.getAllActivities();
        for (var activity in allActivities.take(10)) {
          String title = _getActivityTitle(activity);
          String subtitle = activity.screenName;
          String amount = '';
          IconData icon = _getActivityIcon(activity.type);

          // Extract amount from activity data if available
          if (activity.inputData.containsKey('amount')) {
            final amt = activity.inputData['amount'];
            if (amt != null) {
              amount = '₹${amt.toString()}';
            }
          } else if (activity.outputData != null &&
              activity.outputData!.containsKey('totalAmount')) {
            final amt = activity.outputData!['totalAmount'];
            if (amt != null) {
              amount = '₹${amt.toString()}';
            }
          }

          activities.add({
            'type': activity.type.toString(),
            'title': title,
            'subtitle': subtitle,
            'amount': amount,
            'date': activity.timestamp,
            'icon': icon,
            'activityId': activity.id,
          });
        }
      } catch (e) {
        debugPrint('Error loading activities: $e');
      }

      // Fallback: Add expenses if activities are empty
      if (activities.isEmpty) {
        try {
          final expenses = await ExpenseRepository.getAllExpenses();
          for (var expense in expenses.take(5)) {
            activities.add({
              'type': 'expense',
              'title': expense.category,
              'subtitle': 'Expense',
              'amount': '₹${expense.amount.toStringAsFixed(2)}',
              'date': expense.date,
              'icon': Icons.receipt,
            });
          }
        } catch (e) {
          debugPrint('Error loading expenses: $e');
        }
      }

      // Fallback: Add documents if still empty
      if (activities.isEmpty) {
        try {
          final documents = await DocumentRepository.getAllDocuments();
          for (var doc in documents.take(5)) {
            activities.add({
              'type': 'document',
              'title': doc.title ?? 'Document',
              'subtitle': doc.documentType ?? 'Document',
              'amount': doc.totalAmount != null
                  ? '₹${doc.totalAmount!.toStringAsFixed(2)}'
                  : '',
              'date': doc.createdAt,
              'icon': Icons.description,
            });
          }
        } catch (e) {
          debugPrint('Error loading documents: $e');
        }
      }

      // Sort by date (newest first)
      activities.sort((a, b) {
        final dateA = a['date'] as DateTime;
        final dateB = b['date'] as DateTime;
        return dateB.compareTo(dateA);
      });

      // Return top 5
      return activities.take(5).toList();
    } catch (e) {
      debugPrint('Error in _loadRecentActivity: $e');
      return [];
    }
  }

  String _getActivityTitle(ActivityModel activity) {
    switch (activity.type) {
      case ActivityType.scan:
        return 'Document Scanned';
      case ActivityType.ocr:
        return 'OCR Completed';
      case ActivityType.summary:
        return 'Summary Generated';
      case ActivityType.tripStart:
        return 'Trip Started';
      case ActivityType.tripStop:
        return 'Trip Stopped';
      case ActivityType.expenseAdd:
        return 'Expense Added';
      case ActivityType.expenseEdit:
        return 'Expense Edited';
      case ActivityType.pdfExport:
        return 'PDF Exported';
      case ActivityType.reportExport:
        return 'Report Exported';
      case ActivityType.payment:
        return 'Payment Processed';
      case ActivityType.premiumActivated:
        return 'Premium Activated';
      default:
        return 'Activity';
    }
  }

  IconData _getActivityIcon(ActivityType type) {
    switch (type) {
      case ActivityType.scan:
        return Icons.document_scanner;
      case ActivityType.ocr:
        return Icons.text_fields;
      case ActivityType.summary:
        return Icons.summarize;
      case ActivityType.tripStart:
      case ActivityType.tripStop:
        return Icons.location_on;
      case ActivityType.expenseAdd:
      case ActivityType.expenseEdit:
        return Icons.receipt;
      case ActivityType.pdfExport:
        return Icons.picture_as_pdf;
      case ActivityType.reportExport:
        return Icons.description;
      case ActivityType.payment:
      case ActivityType.premiumActivated:
        return Icons.payment;
      default:
        return Icons.event;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'Just now';
        }
        return '${difference.inMinutes} min ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

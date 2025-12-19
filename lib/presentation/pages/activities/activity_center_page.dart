import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/activity_model.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/theme/app_theme.dart';
import 'activity_detail_page.dart';

class ActivityCenterPage extends ConsumerStatefulWidget {
  const ActivityCenterPage({super.key});

  @override
  ConsumerState<ActivityCenterPage> createState() => _ActivityCenterPageState();
}

class _ActivityCenterPageState extends ConsumerState<ActivityCenterPage> {
  List<ActivityModel> _activities = [];
  List<ActivityModel> _filteredActivities = [];
  bool _isLoading = true;
  String _searchQuery = '';
  ActivityType? _selectedFilter;
  final Map<ActivityType, String> _filterLabels = {
    ActivityType.scan: 'Scans',
    ActivityType.ocr: 'OCR',
    ActivityType.summary: 'Summaries',
    ActivityType.tripStart: 'Trip Starts',
    ActivityType.tripStop: 'Trip Stops',
    ActivityType.expenseAdd: 'Expenses',
    ActivityType.pdfExport: 'PDF Exports',
    ActivityType.reportExport: 'Reports',
    ActivityType.payment: 'Payments',
  };

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload activities when returning to this page
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadActivities();
      }
    });
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    try {
      final activities = await ActivityService.getAllActivities();
      setState(() {
        _activities = activities;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load activities: ${e.toString()}')),
        );
      }
    }
  }

  void _applyFilters() {
    var filtered = _activities;

    // Apply type filter
    if (_selectedFilter != null) {
      filtered = filtered.where((a) => a.type == _selectedFilter).toList();
    }

    // Apply search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        return a.screenName.toLowerCase().contains(query) ||
            (a.notes?.toLowerCase().contains(query) ?? false) ||
            a.inputData.toString().toLowerCase().contains(query) ||
            (a.outputData?.toString().toLowerCase().contains(query) ?? false);
      }).toList();
    }

    setState(() => _filteredActivities = filtered);
  }

  Future<void> _deleteActivity(ActivityModel activity) async {
    if (activity.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Activity?'),
        content: const Text('Are you sure you want to delete this activity?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ActivityService.deleteActivity(activity.id!);
        _loadActivities();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Activity deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: ${e.toString()}')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Center'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadActivities,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacing4),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search activities...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _applyFilters();
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedFilter == null,
                  onSelected: (selected) {
                    setState(() {
                      _selectedFilter = null;
                      _applyFilters();
                    });
                  },
                ),
                const SizedBox(width: 8),
                ...ActivityType.values.map((type) {
                  if (!_filterLabels.containsKey(type)) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_filterLabels[type]!),
                      selected: _selectedFilter == type,
                      onSelected: (selected) {
                        setState(() {
                          _selectedFilter = selected ? type : null;
                          _applyFilters();
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacing2),

          // Activities List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredActivities.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.history,
                              size: 64,
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                            const SizedBox(height: AppTheme.spacing4),
                            Text(
                              _searchQuery.isEmpty && _selectedFilter == null
                                  ? 'No activities yet'
                                  : 'No activities found',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadActivities,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacing4,
                          ),
                          itemCount: _filteredActivities.length,
                          itemBuilder: (context, index) {
                            return _buildActivityCard(
                              context,
                              theme,
                              _filteredActivities[index],
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(
    BuildContext context,
    ThemeData theme,
    ActivityModel activity,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacing2),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ActivityDetailPage(activity: activity),
            ),
          ).then((_) => _loadActivities());
        },
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacing4),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getActivityColor(activity.type).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getActivityIcon(activity.type),
                  color: _getActivityColor(activity.type),
                ),
              ),
              const SizedBox(width: AppTheme.spacing4),

              // Activity Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getActivityTitle(activity),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activity.screenName,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(activity.timestamp),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        if (activity.attachments.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Icon(
                            Icons.attachment,
                            size: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${activity.attachments.length}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Actions
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: Colors.red,
                onPressed: () => _deleteActivity(activity),
              ),
            ],
          ),
        ),
      ),
    );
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
        return Icons.play_arrow;
      case ActivityType.tripStop:
        return Icons.stop;
      case ActivityType.expenseAdd:
        return Icons.add_shopping_cart;
      case ActivityType.expenseEdit:
        return Icons.edit;
      case ActivityType.pdfExport:
        return Icons.picture_as_pdf;
      case ActivityType.reportExport:
        return Icons.description;
      case ActivityType.payment:
        return Icons.payment;
      case ActivityType.premiumActivated:
        return Icons.star;
      case ActivityType.backup:
        return Icons.backup;
      case ActivityType.sync:
        return Icons.sync;
      default:
        return Icons.event;
    }
  }

  Color _getActivityColor(ActivityType type) {
    switch (type) {
      case ActivityType.scan:
      case ActivityType.ocr:
        return Colors.blue;
      case ActivityType.summary:
        return Colors.purple;
      case ActivityType.tripStart:
      case ActivityType.tripStop:
        return Colors.green;
      case ActivityType.expenseAdd:
      case ActivityType.expenseEdit:
        return Colors.orange;
      case ActivityType.pdfExport:
      case ActivityType.reportExport:
        return Colors.red;
      case ActivityType.payment:
      case ActivityType.premiumActivated:
        return Colors.amber;
      default:
        return Colors.grey;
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
      case ActivityType.backup:
        return 'Backup Completed';
      case ActivityType.sync:
        return 'Sync Completed';
      default:
        return 'Activity';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}


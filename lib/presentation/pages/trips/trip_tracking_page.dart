import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';

class TripTrackingPage extends ConsumerStatefulWidget {
  const TripTrackingPage({super.key});

  @override
  ConsumerState<TripTrackingPage> createState() => _TripTrackingPageState();
}

class _TripTrackingPageState extends ConsumerState<TripTrackingPage> {
  bool _isTracking = false;
  DateTime? _startTime;
  double _distance = 0.0; // in km
  Duration _duration = Duration.zero;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Tracking'),
      ),
      body: Column(
        children: [
          // Status Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacing6),
            margin: const EdgeInsets.all(AppTheme.spacing4),
            decoration: BoxDecoration(
              color: _isTracking 
                  ? theme.colorScheme.primaryContainer 
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isTracking 
                    ? theme.colorScheme.primary 
                    : theme.dividerColor,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _isTracking ? Icons.location_on : Icons.location_off,
                  size: 64,
                  color: _isTracking 
                      ? theme.colorScheme.primary 
                      : theme.colorScheme.onSurface.withOpacity(0.5),
                ),
                const SizedBox(height: AppTheme.spacing4),
                Text(
                  _isTracking ? 'Tracking Active' : 'Not Tracking',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _isTracking 
                        ? theme.colorScheme.primary 
                        : null,
                  ),
                ),
                if (_isTracking && _startTime != null) ...[
                  const SizedBox(height: AppTheme.spacing2),
                  Text(
                    'Started: ${DateFormat('HH:mm').format(_startTime!)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),

          // Stats
          if (_isTracking || _distance > 0) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing4),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      theme,
                      'Distance',
                      '${_distance.toStringAsFixed(2)} km',
                      Icons.straighten,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacing2),
                  Expanded(
                    child: _buildStatCard(
                      theme,
                      'Duration',
                      _formatDuration(_duration),
                      Icons.timer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),
          ],

          const Spacer(),

          // Action Button
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacing4),
            child: SizedBox(
              width: double.infinity,
              height: 72,
              child: ElevatedButton(
                onPressed: _isTracking ? _stopTracking : _startTracking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isTracking 
                      ? theme.colorScheme.error 
                      : theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isTracking ? Icons.stop : Icons.play_arrow,
                      size: 32,
                    ),
                    const SizedBox(width: AppTheme.spacing2),
                    Text(
                      _isTracking ? 'STOP TRACKING' : 'START TRACKING',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    ThemeData theme,
    String label,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing4),
        child: Column(
          children: [
            Icon(icon, size: 32, color: theme.colorScheme.primary),
            const SizedBox(height: AppTheme.spacing2),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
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
        ),
      ),
    );
  }

  void _startTracking() {
    setState(() {
      _isTracking = true;
      _startTime = DateTime.now();
      _distance = 0.0;
      _duration = Duration.zero;
    });
    // TODO: Start location tracking
  }

  void _stopTracking() {
    setState(() {
      _isTracking = false;
    });
    // TODO: Stop tracking and save trip
    _showSaveDialog();
  }

  void _showSaveDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Trip?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Distance: ${_distance.toStringAsFixed(2)} km'),
            Text('Duration: ${_formatDuration(_duration)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Save trip
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}


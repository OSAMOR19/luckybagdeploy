import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../config/session_config.dart';
import '../../features/auth/providers/auth_provider.dart';

class SessionStatusWidget extends StatefulWidget {
  final bool showInDebug;

  const SessionStatusWidget({
    Key? key,
    this.showInDebug = false,
  }) : super(key: key);

  @override
  State<SessionStatusWidget> createState() => _SessionStatusWidgetState();
}

class _SessionStatusWidgetState extends State<SessionStatusWidget> {
  Timer? _timer;
  int _remainingTime = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _updateRemainingTime();
      }
    });
    _updateRemainingTime();
  }

  Future<void> _updateRemainingTime() async {
    if (mounted) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final remainingTime = await authProvider.getRemainingSessionTime();
      setState(() {
        _remainingTime = remainingTime;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Only show in debug mode or when explicitly requested
    if (!widget.showInDebug && !kDebugMode) {
      return const SizedBox.shrink();
    }

    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        if (!authProvider.isLoggedIn) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.all(8.0),
          margin: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: _getStatusColor(),
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getStatusIcon(),
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Session: ${_formatTime(_remainingTime)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (_remainingTime <=
                  SessionConfig.sessionWarningThresholdMinutes)
                const SizedBox(width: 8),
              if (_remainingTime <=
                  SessionConfig.sessionWarningThresholdMinutes)
                const Icon(
                  Icons.warning,
                  color: Colors.orange,
                  size: 16,
                ),
            ],
          ),
        );
      },
    );
  }

  Color _getStatusColor() {
    if (_remainingTime <= SessionConfig.sessionWarningThresholdMinutes) {
      return Colors.orange.withOpacity(0.8);
    } else if (_remainingTime <= SessionConfig.autoExtendThresholdMinutes) {
      return Colors.blue.withOpacity(0.8);
    } else {
      return Colors.green.withOpacity(0.8);
    }
  }

  IconData _getStatusIcon() {
    if (_remainingTime <= SessionConfig.sessionWarningThresholdMinutes) {
      return Icons.warning;
    } else if (_remainingTime <= SessionConfig.autoExtendThresholdMinutes) {
      return Icons.info;
    } else {
      return Icons.check_circle;
    }
  }

  String _formatTime(int minutes) {
    if (minutes <= 0) return 'Expired';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    return '${hours}h ${remainingMinutes}m';
  }
}

class SessionConfig {
  // Session duration in minutes
  static const int defaultSessionDurationMinutes = 30;

  // Warning threshold - show warning when session is about to expire (in minutes)
  static const int sessionWarningThresholdMinutes = 5;

  // Auto-extend session when app is paused (in minutes)
  static const int autoExtendThresholdMinutes = 10;

  // Maximum session extension time (in minutes)
  static const int maxSessionExtensionMinutes = 60;

  // Whether to show session expiry warnings
  static const bool showSessionWarnings = true;

  // Whether to auto-extend session on app pause
  static const bool autoExtendOnPause = true;
}


















# Session Persistence Implementation

This document explains how session persistence has been implemented in the Flutter app to prevent users from being logged out immediately when they minimize, close, or leave the app.

## Overview

The app now maintains user sessions for a configurable duration (default: 30 minutes) using a combination of secure storage and shared preferences. Users will remain logged in even when the app is minimized or closed, as long as their session hasn't expired.

## Key Components

### 1. SessionService (`lib/core/services/session_service.dart`)

The core service that manages session timing and persistence:

- **Secure Storage**: Uses `flutter_secure_storage` for sensitive data (tokens)
- **Shared Preferences**: Fallback storage for non-sensitive data
- **Session Timing**: Tracks login time and validates session duration
- **Auto-extension**: Can extend sessions when users are active

**Key Methods:**
- `saveSession()`: Saves user session with timestamp
- `isSessionValid()`: Checks if current session is still valid
- `extendSession()`: Extends session by updating login time
- `getRemainingSessionTime()`: Returns remaining session time in minutes

### 2. AuthProvider (`lib/features/auth/providers/auth_provider.dart`)

Updated to integrate with SessionService:

- **Session Restoration**: Automatically restores valid sessions on app startup
- **Session Validation**: Checks session validity before restoring state
- **Automatic Cleanup**: Clears expired sessions automatically

**Key Changes:**
- `initAuthState()`: Now checks session validity before restoring auth state
- `_saveAuthData()`: Uses SessionService instead of direct SharedPreferences
- `logout()`: Properly clears session data

### 3. Session Configuration (`lib/core/config/session_config.dart`)

Centralized configuration for session settings:

```dart
class SessionConfig {
  static const int defaultSessionDurationMinutes = 30;
  static const int sessionWarningThresholdMinutes = 5;
  static const int autoExtendThresholdMinutes = 10;
  static const bool autoExtendOnPause = true;
}
```

### 4. App Lifecycle Management (`lib/main.dart`)

Enhanced app lifecycle handling:

- **App Resume**: Checks session validity when app comes to foreground
- **App Pause**: Extends session when app goes to background
- **App Detach**: Clears cache only when app is terminated

## How It Works

### 1. User Login
When a user logs in:
1. Authentication token and user data are saved via `SessionService.saveSession()`
2. Login timestamp is recorded
3. Session duration is set (default: 30 minutes)

### 2. App Minimized/Background
When the app goes to background:
1. `AppLifecycleState.paused` is triggered
2. If session is still valid, it's automatically extended
3. User remains logged in

### 3. App Resume
When the app comes to foreground:
1. `AppLifecycleState.resumed` is triggered
2. Session validity is checked
3. If expired, user is automatically logged out
4. If valid, user continues with their session

### 4. Session Expiry
When a session expires:
1. `AuthProvider.initAuthState()` detects expired session
2. All local state is cleared
3. User is redirected to login screen
4. No manual logout required

## Configuration

### Session Duration
To change the session duration, modify `SessionConfig.defaultSessionDurationMinutes`:

```dart
// Change from 30 minutes to 60 minutes
static const int defaultSessionDurationMinutes = 60;
```

### Warning Thresholds
Configure when warnings should appear:

```dart
// Show warning when session expires in 10 minutes
static const int sessionWarningThresholdMinutes = 10;

// Auto-extend when session expires in 15 minutes
static const int autoExtendThresholdMinutes = 15;
```

### Auto-extension
Control automatic session extension:

```dart
// Disable auto-extension on app pause
static const bool autoExtendOnPause = false;
```

## Security Features

1. **Secure Storage**: Sensitive data (tokens) stored in encrypted storage
2. **Fallback Storage**: Non-sensitive data in SharedPreferences for reliability
3. **Automatic Cleanup**: Expired sessions are automatically cleared
4. **Session Validation**: Time-based validation prevents session hijacking

## Debug Features

### Session Status Widget
A debug widget shows session status and remaining time:

```dart
// Add to any screen for debugging
SessionStatusWidget(showInDebug: true)
```

### Console Logging
Debug information is logged to console:
- Session restoration status
- Session expiry detection
- Auto-extension events
- Error handling

## Testing Session Persistence

1. **Login to the app**
2. **Minimize the app** (press home button)
3. **Wait for 5-10 minutes**
4. **Return to the app** - you should still be logged in
5. **Wait for 30+ minutes**
6. **Return to the app** - you should be logged out automatically

## Troubleshooting

### Users Still Getting Logged Out
1. Check `SessionConfig.defaultSessionDurationMinutes` value
2. Verify `flutter_secure_storage` is working on the device
3. Check console logs for session-related errors

### Session Not Persisting
1. Ensure `SessionService.saveSession()` is called after login
2. Verify app lifecycle methods are working
3. Check if device is clearing app data automatically

### Performance Issues
1. Session checks are performed asynchronously
2. Storage operations are optimized with fallbacks
3. Timer updates are limited to 30-second intervals

## Future Enhancements

1. **Biometric Authentication**: Add fingerprint/face ID for session extension
2. **Server-side Validation**: Validate tokens with backend on resume
3. **User Preferences**: Allow users to set their own session duration
4. **Activity Tracking**: Extend sessions based on user activity patterns
5. **Multi-device Sync**: Synchronize sessions across user devices

## Files Modified

- `lib/core/services/session_service.dart` (NEW)
- `lib/core/config/session_config.dart` (NEW)
- `lib/core/widgets/session_status_widget.dart` (NEW)
- `lib/features/auth/providers/auth_provider.dart` (UPDATED)
- `lib/main.dart` (UPDATED)
- `lib/features/splash/screens/splash_screen.dart` (UPDATED)
- `lib/features/onboarding/providers/onboarding_provider.dart` (UPDATED)

## Dependencies

The implementation uses these existing dependencies:
- `flutter_secure_storage: ^8.0.0` (for secure token storage)
- `shared_preferences: ^2.2.0` (for fallback storage)
- `provider: ^6.0.5` (for state management)

No additional dependencies were added.


















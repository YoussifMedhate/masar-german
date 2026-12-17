import 'package:flutter/services.dart';

/// The daily reminder's real state on this phone.
class ReminderStatus {
  const ReminderStatus({
    required this.available,
    this.enabled = false,
    this.mode = 'off',
    this.hour = 20,
    this.minute = 0,
    this.permission = false,
    this.exact = false,
    this.battery = false,
    this.sdk = 0,
  });

  /// False when the native bridge is missing (an old build, or a test).
  final bool available;
  final bool enabled;

  /// off, exact or inexact — what the phone is actually doing.
  final String mode;
  final int hour;
  final int minute;

  /// Whether notifications may be posted at all.
  final bool permission;

  /// Whether the phone allows exact alarms.
  final bool exact;

  /// Whether the app is exempt from battery optimisation.
  final bool battery;
  final int sdk;

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// A real Android alarm and system notification, through a small native bridge.
/// Every call degrades to "not available" instead of throwing, so the settings
/// screen can say the truth rather than guess.
class Reminders {
  static const _channel = MethodChannel('masar/notifications');

  /// Called when a notification tap asks the app to open the daily plan.
  static void Function()? onOpenDailyPlan;

  static bool _listening = false;

  static void listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openTarget') onOpenDailyPlan?.call();
      return null;
    });
  }

  static Future<ReminderStatus> status() async {
    try {
      final data = await _channel.invokeMapMethod<String, Object?>('status');
      if (data == null) return const ReminderStatus(available: false);
      return ReminderStatus(
        available: true,
        enabled: data['enabled'] == true,
        mode: '${data['mode'] ?? 'off'}',
        hour: (data['hour'] as num?)?.toInt() ?? 20,
        minute: (data['minute'] as num?)?.toInt() ?? 0,
        permission: data['permission'] == true,
        exact: data['exact'] == true,
        battery: data['battery'] == true,
        sdk: (data['sdk'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return const ReminderStatus(available: false);
    }
  }

  /// Turns the reminder on and returns the mode the phone granted.
  static Future<String> enable({int hour = 20, int minute = 0}) async {
    try {
      final mode = await _channel.invokeMethod<String>('enable', {
        'hour': hour,
        'minute': minute,
      });
      return mode ?? 'off';
    } catch (_) {
      return 'off';
    }
  }

  /// Saves a new time and moves the alarm to it right away when the reminder
  /// is on. Returns the mode the phone is using afterwards.
  static Future<String> setTime({required int hour, required int minute}) async {
    try {
      final mode = await _channel.invokeMethod<String>('setTime', {
        'hour': hour,
        'minute': minute,
      });
      return mode ?? 'off';
    } catch (_) {
      return 'off';
    }
  }

  static Future<void> disable() async {
    try {
      await _channel.invokeMethod<String>('disable');
    } catch (_) {
      // Nothing to do: the card reloads and shows the real state.
    }
  }

  /// Asks for POST_NOTIFICATIONS on Android 13+, and returns whether it landed.
  static Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestExact() async {
    try {
      await _channel.invokeMethod<bool>('requestExact');
    } catch (_) {}
  }

  static Future<void> requestBattery() async {
    try {
      await _channel.invokeMethod<bool>('requestBattery');
    } catch (_) {}
  }

  static Future<void> openSystemSettings() async {
    try {
      await _channel.invokeMethod<bool>('openSettings');
    } catch (_) {}
  }

  /// Shows one now, so he can see it works before trusting it.
  static Future<void> fireNow() async {
    try {
      await _channel.invokeMethod<bool>('fireNow');
    } catch (_) {}
  }

  /// What a notification tap asked for, if the app was opened from one.
  static Future<String?> takeTarget() async {
    try {
      return await _channel.invokeMethod<String>('takeTarget');
    } catch (_) {
      return null;
    }
  }
}

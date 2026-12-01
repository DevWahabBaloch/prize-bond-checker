import 'dart:convert';

import 'package:prize_bond_checking_app/config/strings/notifications_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:crypto/crypto.dart';
import 'package:awesome_notifications/awesome_notifications.dart' hide NotificationModel;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/notification_model.dart';
import '../models/draw_result_model.dart';
import 'auth_service.dart';

class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime timestamp;
  bool isRead;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
  });
}

enum NotificationType { win, newDraw, resultsAvailable, general }

class NotificationService {
  static const drawChannelKey = NotificationsStrings.drawChannelKey;
  static const _winChannelKey = NotificationsStrings.winChannelKey;
  static const _generalChannelKey = NotificationsStrings.generalChannelKey;
  static const _resultsChannelKey = NotificationsStrings.resultsChannelKey;

  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() => _instance;

  NotificationService._internal();

  static NotificationType _typeFromIndex(int i) {
    switch (i) {
      case 0:
        return NotificationType.win;
      case 1:
        return NotificationType.newDraw;
      case 2:
        return NotificationType.resultsAvailable;
      default:
        return NotificationType.general;
    }
  }

  static int _indexFromType(NotificationType t) {
    switch (t) {
      case NotificationType.win:
        return 0;
      case NotificationType.newDraw:
        return 1;
      case NotificationType.resultsAvailable:
        return 2;
      case NotificationType.general:
        return 3;
    }
  }

  AppNotification _toApp(NotificationModel m) => AppNotification(
    id: m.id,
    type: _typeFromIndex(m.typeIndex),
    title: m.title,
    body: m.body,
    timestamp: m.timestamp,
    isRead: m.isRead,
  );

  List<AppNotification> notifications(AccountStorage account) {
    if (!AuthService.canUseStorage(account)) return [];
    return account.notifications.values.map(_toApp).toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  int unreadCount(AccountStorage account) {
    if (!AuthService.canUseStorage(account)) return 0;
    return account.notifications.values.where((n) => !n.isRead).length;
  }

  Future<void> markAsRead(AccountStorage account, String id) async {
    if (!AuthService.canUseStorage(account)) return;
    for (final entry in account.notifications.values.where((n) => n.id == id && !n.isRead)) {
      entry.isRead = true;
      if (!AuthService.canUseStorage(account)) return;
      await account.notifications.update(entry);
    }
  }

  Future<void> markAllAsRead(AccountStorage account) async {
    if (!AuthService.canUseStorage(account)) return;
    for (final entry in account.notifications.values.where((n) => !n.isRead)) {
      entry.isRead = true;
      if (!AuthService.canUseStorage(account)) return;
      await account.notifications.update(entry);
    }
  }

  Future<void> deleteNotification(AccountStorage account, String id) async {
    if (!AuthService.canUseStorage(account)) return;
    await account.notifications.deleteWhere((notification) => notification.id == id);
  }

  Future<void> clearAll(AccountStorage account) async {
    if (!AuthService.canUseStorage(account)) return;
    await account.notifications.clear();
  }

  bool _deviceNotificationsReady = false;
  Future<bool>? _deviceInitialization;

  Future<bool> prepareDeviceNotifications({bool refresh = false}) {
    if (_deviceInitialization case final pending?) return pending;
    if (_deviceNotificationsReady && !refresh) return Future.value(true);
    return _deviceInitialization = _initializeChannels().whenComplete(() => _deviceInitialization = null);
  }

  Future<void> initializeDeviceNotifications() async {
    try {
      await _initializeDeviceNotifications();
    } catch (error, stackTrace) {
      debugPrint('${NotificationsStrings.deviceNotificationsCouldNotStart}$error${StringTokens.newLine}$stackTrace');
    }
  }

  Future<bool> _initializeChannels() async {
    _deviceNotificationsReady = await AwesomeNotifications().initialize(null, [
      NotificationChannel(
        channelKey: _winChannelKey,
        channelName: NotificationsStrings.prizeBondWins,
        channelDescription: NotificationsStrings.notificationsWhenYourBondWinsAPrize,
        defaultPrivacy: NotificationPrivacy.Private,
        defaultColor: AppColors.brandBlue,
        importance: NotificationImportance.High,
        channelShowBadge: true,
        ledColor: Colors.yellow,
      ),

      NotificationChannel(
        channelKey: drawChannelKey,
        channelName: NotificationsStrings.drawAnnouncements,
        channelDescription: NotificationsStrings.upcomingDrawSchedulesAndReminders,
        defaultPrivacy: NotificationPrivacy.Private,
        defaultColor: AppColors.brandPurple,
        importance: NotificationImportance.Default,
        channelShowBadge: true,
      ),

      NotificationChannel(
        channelKey: _resultsChannelKey,
        channelName: NotificationsStrings.resultsAvailable,
        channelDescription: NotificationsStrings.notificationsWhenNewDrawResultsArePublished,
        defaultColor: const Color(0xFF059669),
        importance: NotificationImportance.Default,
        channelShowBadge: true,
      ),

      NotificationChannel(
        channelKey: _generalChannelKey,
        channelName: NotificationsStrings.accountUpdates,
        channelDescription: NotificationsStrings.generalAccountAndAppStatusNotifications,
        defaultColor: AppColors.brandBlue,
        importance: NotificationImportance.Default,
        channelShowBadge: true,
      ),
    ], debug: false);
    return _deviceNotificationsReady;
  }

  Future<void> _initializeDeviceNotifications() async {
    if (!await prepareDeviceNotifications(refresh: true)) return;
    final device = AwesomeNotifications();
    final prefs = await SharedPreferences.getInstance();
    await _dismissLegacyPrivateAlerts(device, prefs);

    const permissionKey = NotificationsStrings.permissionKey;
    final alreadyRequested = prefs.getBool(permissionKey) ?? prefs.getBool(NotificationsStrings.drawNotifSeeded) ?? false;
    if (!alreadyRequested && !await device.isNotificationAllowed() && await prefs.setBool(permissionKey, true)) {
      await device.requestPermissionToSendNotifications();
    }
  }

  Future<void> _dismissLegacyPrivateAlerts(AwesomeNotifications device, SharedPreferences prefs) async {
    const migrationKey = NotificationsStrings.migrationKey;
    if (prefs.getBool(migrationKey) == true) return;

    try {
      await device.dismissNotificationsByChannelKey(_winChannelKey);
      await device.dismissNotificationsByChannelKey(_generalChannelKey);
      await prefs.setBool(migrationKey, true);
    } catch (error) {
      debugPrint('${NotificationsStrings.couldNotDismissTheLegacyDeviceAlerts}$error');
    }
  }

  Future<void> _deliverToDevice(AccountStorage account, NotificationType type, NotificationContent content) async {
    if (!_deviceNotificationsReady) return;
    final device = AwesomeNotifications();
    try {
      if (!await device.isNotificationAllowed() || !AuthService.canUseStorage(account)) return;
      final preferences = await AuthService.getAllNotifPrefs(account);
      final allowed = switch (type) {
        NotificationType.win => preferences[NotificationsStrings.win2] == true,
        NotificationType.newDraw || NotificationType.resultsAvailable => preferences[NotificationsStrings.draw2] == true,
        NotificationType.general => true,
      };
      if (preferences[NotificationsStrings.all2] == true && allowed && AuthService.canUseStorage(account)) {
        await device.createNotification(content: content);
      }
    } catch (error, stackTrace) {
      debugPrint('${NotificationsStrings.deviceNotificationCouldNotBeDelivered}$error${StringTokens.newLine}$stackTrace');
    }
  }

  Future<void> _publishDrawNotice(
    AccountStorage account, {
    required NotificationType type,
    required String title,
    required String body,
    required String channel,
    required String deviceTitle,
    required String deviceBody,
    required NotificationCategory category,
    required String? eventId,
  }) async {
    if (!AuthService.canUseStorage(account)) return;
    final model = NotificationModel()
      ..id = eventId ?? const Uuid().v4()
      ..typeIndex = _indexFromType(type)
      ..title = title
      ..body = body
      ..timestamp = DateTime.now()
      ..isRead = false;

    if (eventId == null) {
      await account.notifications.add(model);
    } else if (!await account.notifications.addIfAbsent(eventId, model)) {
      return;
    }
    if (!AuthService.canUseStorage(account)) return;
    final digest = sha256.convert(utf8.encode('${account.accountId}${StringTokens.pipe}${model.id}')).toString();
    await _deliverToDevice(
      account,
      type,
      NotificationContent(
        id: int.parse(digest.substring(0, 7), radix: 16),
        channelKey: channel,
        title: deviceTitle,
        body: deviceBody,
        notificationLayout: type == NotificationType.win ? NotificationLayout.BigText : NotificationLayout.Default,
        category: category,
      ),
    );
  }

  Future<void> showWinNotification(
    AccountStorage account, {
    required String bondNumber,
    required String denomination,
    required String city,
    String? drawNumber,
    String? eventId,
  }) async {
    if (!AuthService.canUseStorage(account)) return;
    if (eventId != null) {
      final legacyBody = '${NotificationsStrings.bond}$bondNumber${StringTokens.spaceOpenParen}$denomination${NotificationsStrings.wonAPrizeInTheDrawHeld}$city${StringTokens.exclamationMark}';
      if (account.notifications.values.any(
        (notice) => notice.typeIndex == _indexFromType(NotificationType.win) && notice.body == legacyBody,
      )) {
        return;
      }
    }
    final draw = drawNumber == null ? NotificationsStrings.aDraw : '${NotificationsStrings.drawNumberPrefix}$drawNumber';
    await _publishDrawNotice(
      account,
      type: NotificationType.win,
      title: NotificationsStrings.congratulationsYouWon,
      body: '${NotificationsStrings.bond}$bondNumber${StringTokens.spaceOpenParen}$denomination${NotificationsStrings.matchedAPrizeIn}$draw${NotificationsStrings.heldIn}$city${StringTokens.periodSpace}${AppConfig.simulatedResultsLabel}${StringTokens.period}',
      channel: _winChannelKey,
      deviceTitle: NotificationsStrings.savedBondUpdate,
      deviceBody: NotificationsStrings.unlockTheAppToViewYourAccount,
      category: NotificationCategory.Reminder,
      eventId: eventId,
    );
  }

  Future<void> showNewDrawNotification(
    AccountStorage account, {
    required String denomination,
    required String date,
    required String city,
    String? eventId,
  }) {
    final body = '${NotificationsStrings.sample}$denomination${NotificationsStrings.drawScheduledFor}$date${NotificationsStrings.inText}$city${StringTokens.period}';
    return _publishDrawNotice(
      account,
      type: NotificationType.newDraw,
      title: NotificationsStrings.newDrawAnnounced,
      body: body,
      channel: drawChannelKey,
      deviceTitle: NotificationsStrings.newDrawAnnounced,
      deviceBody: body,
      category: NotificationCategory.Event,
      eventId: eventId,
    );
  }

  Future<void> recordDrawReminder(AccountStorage account, DrawResult draw, int notificationId) async {
    if (!AuthService.canUseStorage(account)) return;
    final key = '${NotificationsStrings.drawReminder}$notificationId';
    await account.notifications.addIfAbsent(
      key,
      NotificationModel()
        ..id = key
        ..typeIndex = _indexFromType(NotificationType.newDraw)
        ..title = NotificationsStrings.drawReminderSet
        ..body = '${NotificationsStrings.reminderSetForTheSample}${draw.denomination}${NotificationsStrings.drawOn}${draw.drawDate}${NotificationsStrings.inText}${draw.city}${StringTokens.period}'
        ..timestamp = DateTime.now()
        ..isRead = false,
    );
  }

  Future<void> showResultsAvailableNotification(
    AccountStorage account, {
    required String denomination,
    required String date,
    required String city,
    String? eventId,
  }) {
    final body = '${NotificationsStrings.simulated}$denomination${NotificationsStrings.resultsFor}$date${StringTokens.spaceOpenParen}$city${NotificationsStrings.areAvailableTapToCheckYourBonds}';
    return _publishDrawNotice(
      account,
      type: NotificationType.resultsAvailable,
      title: NotificationsStrings.resultsAvailableNotice,
      body: body,
      channel: _resultsChannelKey,
      deviceTitle: NotificationsStrings.resultsAvailableNotice,
      deviceBody: body,
      category: NotificationCategory.Status,
      eventId: eventId,
    );
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/reminder_notifications.dart';
import '../domain/reminder_plan.dart';
import '../providers/reminder_providers.dart';

/// Phần "Nhắc học hằng ngày" trong màn hình Tài khoản: công tắc bật/tắt và dòng chọn giờ.
class ReminderTile extends ConsumerStatefulWidget {
  const ReminderTile({super.key});

  @override
  ConsumerState<ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<ReminderTile> {
  /// Đang lưu thì khóa công tắc để không bấm được hai lần.
  bool _saving = false;

  /// Người dùng gạt công tắc.
  Future<void> _onSwitchChanged(bool turnOn) async {
    if (turnOn) {
      await _save(ReminderTime.defaultTime);
    } else {
      await _save(null);
    }
  }

  /// Người dùng chạm vào dòng "Giờ nhắc".
  Future<void> _pickTime(ReminderTime current) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'Chọn giờ nhắc học',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      // Luôn dùng kiểu 24 giờ để khớp với dòng "20:00" trên màn hình, kể cả khi máy để kiểu AM/PM.
      builder: (BuildContext pickerContext, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(pickerContext).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) {
      return;
    }
    await _save(ReminderTime(hour: picked.hour, minute: picked.minute));
  }

  /// [time] là null khi tắt nhắc học.
  Future<void> _save(ReminderTime? time) async {
    setState(() {
      _saving = true;
    });

    final ReminderSettings settings = ref.read(reminderSettingsProvider.notifier);
    final ReminderSaveResult result;
    try {
      if (time == null) {
        result = await settings.turnOff();
      } else {
        result = await settings.turnOn(time);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
        });
        _showMessage('Không lưu được cài đặt nhắc học. Thử lại sau.');
      }
      return;
    }

    // Trong lúc chờ, người dùng có thể đã rời màn hình này.
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
    });

    if (result == ReminderSaveResult.permissionDenied) {
      await _explainPermission();
    } else if (result == ReminderSaveResult.savedOnPhoneOnly) {
      _showMessage('Đã lưu trên máy này. Chưa lưu được lên tài khoản vì mất mạng.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Người dùng từ chối quyền: giải thích và cho nút mở Cài đặt.
  /// Từ chối hai lần thì Android không hiện hộp xin quyền nữa, chỉ còn cách bật trong Cài đặt.
  Future<void> _explainPermission() async {
    final bool? openSettings = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Chưa được phép gửi thông báo'),
          content: const Text(
            'EWU cần quyền thông báo để nhắc bạn học. '
            'Mở Cài đặt, bật thông báo cho EWU, rồi quay lại bật nhắc học.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Mở Cài đặt'),
            ),
          ],
        );
      },
    );
    if (openSettings == true) {
      await ref.read(reminderNotificationsProvider).openSettings();
    }
  }

  /// Chỉ có trong bản debug, dùng khi quay video: 10 giây đủ để thoát ra màn hình chính.
  void _sendTest() {
    final ReminderNotifications notifications = ref.read(reminderNotificationsProvider);
    Timer(const Duration(seconds: 10), notifications.showTest);
    _showMessage('Thông báo thử sẽ hiện sau 10 giây.');
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ReminderTime?> settings = ref.watch(reminderSettingsProvider);

    if (settings.hasError) {
      return ListTile(
        leading: const Icon(Icons.notifications_outlined),
        title: const Text('Nhắc học hằng ngày'),
        subtitle: const Text('Không tải được cài đặt. Chạm để thử lại.'),
        onTap: () => ref.invalidate(reminderSettingsProvider),
      );
    }

    final ReminderTime? time = settings.value;
    final bool canChange = !settings.isLoading && !_saving;

    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: const Text('Nhắc học hằng ngày'),
          subtitle: const Text('Chỉ nhắc khi còn thẻ cần ôn'),
          value: time != null,
          onChanged: canChange ? _onSwitchChanged : null,
        ),
        if (time != null)
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(time.toText()),
            subtitle: const Text('Giờ nhắc. Điện thoại có thể báo trễ để tiết kiệm pin.'),
            trailing: const Icon(Icons.edit_outlined),
            enabled: canChange,
            onTap: () => _pickTime(time),
          ),
        if (kDebugMode && time != null)
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Gửi thử nhắc học sau 10 giây'),
            onTap: _sendTest,
          ),
      ],
    );
  }
}

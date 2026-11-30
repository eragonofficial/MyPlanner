import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/supabase_service.dart';

class DailyReminderSettingsSheet extends StatefulWidget {
  final LocalStorageService localStorage;

  const DailyReminderSettingsSheet({super.key, required this.localStorage});

  static Future<void> show(BuildContext context, LocalStorageService localStorage) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DailyReminderSettingsSheet(localStorage: localStorage),
    );
  }

  @override
  State<DailyReminderSettingsSheet> createState() => _DailyReminderSettingsSheetState();
}

class _DailyReminderSettingsSheetState extends State<DailyReminderSettingsSheet> {
  late bool _isEnabled;
  late TimeOfDay _reminderTime;
  late int _intervalHours;
  late TextEditingController _messageController;
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    _isEnabled = widget.localStorage.isDailyReminderEnabled();
    _intervalHours = widget.localStorage.getReminderIntervalHours();
    final timeStr = widget.localStorage.getDailyReminderTime();
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts.first) ?? 9;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    _reminderTime = TimeOfDay(hour: hour, minute: minute);
    _messageController = TextEditingController(
      text: widget.localStorage.getDailyReminderMessage() ?? '',
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hourStr = time.hour.toString().padLeft(2, '0');
    final minStr = time.minute.toString().padLeft(2, '0');
    return '$hourStr:$minStr';
  }

  Future<void> _pickTime() async {
    final theme = Theme.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      builder: (context, child) {
        return Theme(
          data: theme,
          child: child!,
        );
      },
    );

    if (picked != null && picked != _reminderTime) {
      setState(() {
        _reminderTime = picked;
      });
      if (_isEnabled) {
        await _applySchedule();
      }
    }
  }

  Future<void> _toggleEnabled(bool value) async {
    setState(() {
      _isEnabled = value;
    });

    if (value) {
      if (!kIsWeb) {
        await _notificationService.requestPermissions();
      }
      await _applySchedule();
    } else {
      await widget.localStorage.setDailyReminderEnabled(false);
      if (!kIsWeb) {
        await _notificationService.cancelDailyReminder();
        await _notificationService.cancelHourlyPlanReminders();
      }
      await SupabaseService.syncUserReminderPreferences(
        enabled: false,
        time: _formatTimeOfDay(_reminderTime),
        message: _messageController.text.trim(),
      );
    }
  }

  Future<void> _changeInterval(int hours) async {
    setState(() {
      _intervalHours = hours;
    });
    await widget.localStorage.setReminderIntervalHours(hours);
    if (_isEnabled) {
      await _applySchedule();
    }
  }

  Future<void> _applySchedule() async {
    final timeStr = _formatTimeOfDay(_reminderTime);
    final customMsg = _messageController.text.trim();

    await widget.localStorage.setDailyReminderEnabled(true);
    await widget.localStorage.setDailyReminderTime(timeStr);
    await widget.localStorage.setReminderIntervalHours(_intervalHours);
    if (customMsg.isNotEmpty) {
      await widget.localStorage.setDailyReminderMessage(customMsg);
    }

    if (!kIsWeb) {
      final title = LocaleKeys.dailyReminderTitle.tr();
      final body = customMsg.isNotEmpty
          ? customMsg
          : LocaleKeys.dailyReminderDefaultMsg.tr();

      await _notificationService.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
        title: title,
        body: body,
      );
    }

    await SupabaseService.syncUserReminderPreferences(
      enabled: true,
      time: timeStr,
      message: customMsg,
    );

    if (mounted) {
      final colorScheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colorScheme.surface,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            LocaleKeys.reminderEnabledFor.tr(args: [timeStr]),
            style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: colorScheme.outlineVariant, width: 0.8),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.notifications_active_rounded, color: colorScheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleKeys.dailyReminderTitle.tr(),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                      ),
                      Text(
                        LocaleKeys.dailyReminderSubtitle.tr(),
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Toggle Card
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  _isEnabled
                      ? LocaleKeys.taskCompleted.tr()
                      : LocaleKeys.taskPending.tr(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _isEnabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
                  ),
                ),
                subtitle: Text(
                  LocaleKeys.reminderEnabledFor.tr(args: [_formatTimeOfDay(_reminderTime)]),
                  style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                ),
                value: _isEnabled,
                activeThumbColor: colorScheme.primary,
                onChanged: _toggleEnabled,
              ),
            ),

            if (_isEnabled) ...[
              const SizedBox(height: 16),

              // Hourly / 2-Hourly Plan Reminder Frequency Selector
              Text(
                LocaleKeys.reminderIntervalTitle.tr(),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _changeInterval(1),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _intervalHours == 1
                              ? colorScheme.primary.withValues(alpha: 0.14)
                              : colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _intervalHours == 1
                                ? colorScheme.primary
                                : colorScheme.outlineVariant,
                            width: _intervalHours == 1 ? 1.4 : 0.8,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 20,
                              color: _intervalHours == 1
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              LocaleKeys.reminderEvery1Hour.tr(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _intervalHours == 1
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: _intervalHours == 1
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _changeInterval(2),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _intervalHours == 2
                              ? colorScheme.primary.withValues(alpha: 0.14)
                              : colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _intervalHours == 2
                                ? colorScheme.primary
                                : colorScheme.outlineVariant,
                            width: _intervalHours == 2 ? 1.4 : 0.8,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.update_rounded,
                              size: 20,
                              color: _intervalHours == 2
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              LocaleKeys.reminderEvery2Hours.tr(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _intervalHours == 2
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: _intervalHours == 2
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Active Window (08:00 - 22:00) & Quiet Hours Note
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: colorScheme.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.wb_sunny_rounded, color: colorScheme.secondary, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            LocaleKeys.reminderActiveWindow.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.nights_stay_rounded, color: colorScheme.onSurfaceVariant, size: 15),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            LocaleKeys.reminderQuietHours.tr(),
                            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Preferred Daily Overview Time Picker Row
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, color: colorScheme.primary, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            LocaleKeys.dailyReminderTime.tr(),
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          _formatTimeOfDay(_reminderTime),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Custom message input
              Text(
                LocaleKeys.customMessage.tr(),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _messageController,
                style: TextStyle(color: colorScheme.onSurface, fontSize: 13),
                decoration: InputDecoration(
                  hintText: LocaleKeys.customMessageHint.tr(),
                  prefixIcon: Icon(Icons.edit_note_rounded, color: colorScheme.onSurfaceVariant, size: 20),
                ),
                onChanged: (_) => _applySchedule(),
              ),
            ],

            if (kIsWeb) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: colorScheme.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        LocaleKeys.dailyReminderWebNotice.tr(),
                        style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Save / Close Button
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                LocaleKeys.save.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/services/audio_player_service.dart';
import '../../pomodoro/models/pomodoro_state.dart';

/// A live interactive mini-sandbox where visitors can check off sample tasks,
/// watch animated progress rings, and test Pomodoro timer with ambient audio
/// (1-time guest trial) before signing in.
class InteractiveTryLiveWidget extends StatefulWidget {
  final VoidCallback onStartPlanning;

  const InteractiveTryLiveWidget({super.key, required this.onStartPlanning});

  @override
  State<InteractiveTryLiveWidget> createState() => _InteractiveTryLiveWidgetState();
}

class _InteractiveTryLiveWidgetState extends State<InteractiveTryLiveWidget>
    with SingleTickerProviderStateMixin {
  static const String _keyGuestTrialUsed = 'landing_pomodoro_guest_trial_used';
  static const String _keyGuestTrialStarted = 'landing_pomodoro_guest_trial_started';

  int _activeTab = 0; // 0 = Planner, 1 = Pomodoro

  // Planner state
  final List<bool> _taskStates = [true, false, false];

  // Pomodoro & Audio state
  final AudioPlayerService _audioService = AudioPlayerService();
  bool _isTimerRunning = false;
  bool _trialExhausted = false;
  bool _hasStartedTrialInSession = false;
  int _pomodoroSeconds = 25 * 60;
  Timer? _timer;
  int _selectedSoundIndex = 0;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _audioService.addListener(_onAudioUpdate);
    _loadTrialState();
  }

  void _onAudioUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadTrialState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final used = prefs.getBool(_keyGuestTrialUsed) ?? false;
      final started = prefs.getBool(_keyGuestTrialStarted) ?? false;
      if (used || started) {
        if (!used) {
          await prefs.setBool(_keyGuestTrialUsed, true);
        }
        if (mounted) {
          setState(() => _trialExhausted = true);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _audioService.removeListener(_onAudioUpdate);
    _audioService.dispose();
    super.dispose();
  }

  void _toggleTask(int index) {
    setState(() {
      _taskStates[index] = !_taskStates[index];
    });
  }

  void _togglePomodoroTimer() {
    if (_trialExhausted) {
      _showTrialLimitDialog();
      return;
    }

    if (!_isTimerRunning && !_hasStartedTrialInSession) {
      _hasStartedTrialInSession = true;
      setState(() => _isTimerRunning = true);

      // Unlock and play selected ambient sound synchronously inside user gesture
      if (!_audioService.hasActiveSounds) {
        final sound = AmbientSound.values[_selectedSoundIndex];
        _audioService.playSound(sound.keyName, assetPath: sound.assetPath);
      }

      SharedPreferences.getInstance().then((prefs) {
        prefs.setBool(_keyGuestTrialStarted, true);
      });

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_pomodoroSeconds > 1) {
          setState(() => _pomodoroSeconds--);
        } else {
          _completeOrEndTrial();
        }
      });
    } else if (_isTimerRunning) {
      // Ending the active trial session finishes the 1-time guest allowance
      _completeOrEndTrial();
    }
  }

  void _completeOrEndTrial() {
    _timer?.cancel();
    _audioService.stopAll();
    setState(() {
      _isTimerRunning = false;
      _pomodoroSeconds = 25 * 60;
      _trialExhausted = true;
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool(_keyGuestTrialUsed, true);
    });
    if (mounted) {
      _showTrialLimitDialog();
    }
  }

  void _onSelectSound(int index) {
    if (_trialExhausted) {
      _showTrialLimitDialog();
      return;
    }

    final sound = AmbientSound.values[index];
    setState(() => _selectedSoundIndex = index);

    if (_audioService.isSoundActive(sound.keyName)) {
      _audioService.pauseSound(sound.keyName);
      return;
    }

    for (final activeKey in _audioService.activeSoundKeys.toList()) {
      if (activeKey != sound.keyName) {
        _audioService.pauseSound(activeKey);
      }
    }
    _audioService.playSound(sound.keyName, assetPath: sound.assetPath);
  }

  void _showTrialLimitDialog() {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.45)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accentAmber.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_clock_rounded,
                color: AppColors.accentAmber,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                LocaleKeys.trialLimitTitle.tr(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LocaleKeys.trialLimitMsg.tr(),
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              LocaleKeys.cancel.tr(),
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onStartPlanning();
            },
            icon: const Icon(Icons.login_rounded, size: 16),
            label: Text(
              LocaleKeys.trialLimitCta.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimer(int totalSecs) {
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _taskStates.where((c) => c).length;
    final progress = completedCount / _taskStates.length;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(maxWidth: 820),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surface.withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: isDark ? 0.15 : 0.10),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top macOS-style window header bar & Tab toggles
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width < 480 ? 12 : 18,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
              ),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Window dots
                    Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFFF5F56), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFFFBD2E), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF27C93F), shape: BoxShape.circle)),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app_rounded, color: colorScheme.primary, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            LocaleKeys.landingTryLive.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Segmented Tab Switcher (Planner vs Pomodoro)
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildTabButton(
                        title: LocaleKeys.periodDaily.tr(),
                        icon: Icons.checklist_rounded,
                        isSelected: _activeTab == 0,
                        onTap: () {
                          _audioService.stopAll();
                          setState(() => _activeTab = 0);
                        },
                      ),
                      const SizedBox(width: 4),
                      _buildTabButton(
                        title: LocaleKeys.landingSandboxPomodoro.tr(),
                        icon: Icons.timer_outlined,
                        isSelected: _activeTab == 1,
                        onTap: () => setState(() => _activeTab = 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Body Content (Planner or Pomodoro preview)
          Padding(
            padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 480 ? 14 : 22),
            child: _activeTab == 0
                ? _buildPlannerPreview(completedCount, progress)
                : _buildPomodoroPreview(),
          ),

          // Bottom Callout Bar with Shimmer CTA
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width < 480 ? 14 : 20,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
              ),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, color: colorScheme.secondary, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        LocaleKeys.landingLivePreview.tr(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: widget.onStartPlanning,
                  icon: const Icon(Icons.rocket_launch_rounded, size: 16),
                  label: Text(
                    LocaleKeys.landingStartFreeCta.tr(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannerPreview(int completedCount, double progress) {
    final tasks = [
      LocaleKeys.landingSandboxTask1.tr(),
      LocaleKeys.landingSandboxTask2.tr(),
      LocaleKeys.landingSandboxTask3.tr(),
    ];
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // Live Progress Header
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 3.5,
                          backgroundColor: colorScheme.surfaceContainerHigh,
                          valueColor: AlwaysStoppedAnimation<Color>(colorScheme.secondary),
                        ),
                        Center(
                          child: Text(
                            '${(progress * 100).toInt()}%',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.completedCount.tr(args: [
                            '$completedCount',
                            '${_taskStates.length}',
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          DateFormat.yMMMd(context.locale.toString()).format(DateTime.now()),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.secondary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.4)),
              ),
              child: Text(
                progress == 1.0
                    ? LocaleKeys.taskCompleted.tr()
                    : LocaleKeys.taskPending.tr(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.secondary,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Interactive Tasks List
        Column(
          children: List.generate(tasks.length, (i) {
            final isDone = _taskStates[i];
            final cardBg = isDone
                ? AppColors.getCompletedCardBg(isDark)
                : colorScheme.surfaceContainerLow;
            final cardTextColor = isDone
                ? AppColors.getCompletedTextColor(isDark)
                : colorScheme.onSurface;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _toggleTask(i),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDone
                          ? colorScheme.secondary.withValues(alpha: 0.6)
                          : colorScheme.outlineVariant,
                      width: 1.2,
                    ),
                    boxShadow: isDone
                        ? [
                            BoxShadow(
                              color: colorScheme.secondary.withValues(alpha: 0.14),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone ? AppColors.primaryGreen : Colors.transparent,
                          border: Border.all(
                            color: isDone
                                ? AppColors.primaryGreen
                                : colorScheme.outline,
                            width: 1.8,
                          ),
                        ),
                        child: isDone
                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tasks[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: cardTextColor,
                            decoration: isDone ? TextDecoration.lineThrough : null,
                            decorationColor: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.drag_indicator_rounded,
                        size: 16,
                        color: isDone
                            ? colorScheme.secondary.withValues(alpha: 0.7)
                            : colorScheme.outline,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildPomodoroPreview() {
    const sounds = AmbientSound.values;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // 1-Time Guest Trial Status Badge or Lock Banner
        if (!_trialExhausted)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 13,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    LocaleKeys.trialBadgeAvailable.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accentAmber.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.accentAmber,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        LocaleKeys.trialLimitTitle.tr(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  LocaleKeys.trialLimitMsg.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: widget.onStartPlanning,
                    icon: const Icon(Icons.login_rounded, size: 16),
                    label: Text(
                      LocaleKeys.trialLimitCta.tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Pomodoro circular timer with pulsing breathing ring
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: _togglePomodoroTimer,
              child: Opacity(
                opacity: _trialExhausted ? 0.45 : 1.0,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final glowRadius = _isTimerRunning
                        ? 8.0 + 8.0 * _pulseController.value
                        : 4.0;
                    return Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _trialExhausted
                            ? LinearGradient(
                                colors: isDark
                                    ? const [Color(0xFF475569), Color(0xFF334155)]
                                    : const [Color(0xFF94A3B8), Color(0xFF64748B)],
                              )
                            : AppColors.focusGradient,
                        boxShadow: [
                          BoxShadow(
                            color: _trialExhausted
                                ? Colors.transparent
                                : AppColors.primaryGreen.withValues(
                                    alpha: _isTimerRunning ? 0.45 : 0.2,
                                  ),
                            blurRadius: glowRadius,
                            spreadRadius: _isTimerRunning ? 3 : 1,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _trialExhausted
                                ? Icons.lock_rounded
                                : (_isTimerRunning
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded),
                            color: Colors.white,
                            size: 28,
                          ),
                          Text(
                            _formatTimer(_pomodoroSeconds),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Mini 7 Ambient Sounds dock (real audible playback + gesture unlock)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (int index = 0; index < sounds.length; index++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => _onSelectSound(index),
                    borderRadius: BorderRadius.circular(12),
                    child: Builder(
                      builder: (context) {
                        final sound = sounds[index];
                        final isSelected = _selectedSoundIndex == index;
                        final isPlaying = _audioService.isSoundActive(sound.keyName);
                        final isBuffering = _audioService.isSoundBuffering(sound.keyName);

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isPlaying
                                ? colorScheme.secondary.withValues(alpha: 0.2)
                                : (isSelected
                                    ? colorScheme.primary.withValues(alpha: 0.14)
                                    : colorScheme.surfaceContainer),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPlaying
                                  ? colorScheme.secondary
                                  : (isSelected
                                      ? colorScheme.primary.withValues(alpha: 0.6)
                                      : colorScheme.outlineVariant),
                              width: isPlaying ? 1.3 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                sound.icon,
                                size: 15,
                                color: isPlaying
                                    ? colorScheme.secondary
                                    : (isSelected
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                sound.labelKey.tr(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: (isPlaying || isSelected)
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isPlaying
                                      ? colorScheme.secondary
                                      : (isSelected
                                          ? colorScheme.onSurface
                                          : colorScheme.onSurfaceVariant),
                                ),
                              ),
                              if (isPlaying) ...[
                                const SizedBox(width: 5),
                                if (isBuffering)
                                  SizedBox(
                                    width: 10,
                                    height: 10,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        colorScheme.secondary,
                                      ),
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 13,
                                    color: colorScheme.secondary,
                                  ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

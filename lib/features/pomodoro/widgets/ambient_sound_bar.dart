import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../shared/widgets/bouncy_button.dart';
import '../models/pomodoro_state.dart';
import 'glass_card.dart';

class AmbientSoundBar extends StatelessWidget {
  final Set<AmbientSound> activeSounds;
  final Function(AmbientSound) onToggleSound;
  final VoidCallback onClearAllSounds;
  final double volume;
  final ValueChanged<double> onVolumeChanged;
  final bool isPaused;
  final bool Function(AmbientSound)? isSoundBuffering;

  const AmbientSoundBar({
    super.key,
    required this.activeSounds,
    required this.onToggleSound,
    required this.onClearAllSounds,
    required this.volume,
    required this.onVolumeChanged,
    this.isPaused = false,
    this.isSoundBuffering,
  });

  @override
  Widget build(BuildContext context) {
    final hasActive = activeSounds.isNotEmpty;
    final isVeryNarrow = MediaQuery.sizeOf(context).width < 360;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentGreen = colorScheme.secondary;

    return GlassCard(
      margin: EdgeInsets.symmetric(
        horizontal: isVeryNarrow ? 12 : 16,
        vertical: 8,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row: Title, active count badge, master volume slider, mute all
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      size: 18,
                      color: accentGreen,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        LocaleKeys.ambientTitle.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (hasActive) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: accentGreen.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: accentGreen, width: 0.8),
                        ),
                        child: Text(
                          '${activeSounds.length}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: accentGreen,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Volume Slider & Mute All Controls
              if (hasActive) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mute / Clear all button
                    IconButton(
                      icon: Icon(
                        Icons.volume_off_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      tooltip: LocaleKeys.soundNone.tr(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: onClearAllSounds,
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.volume_down_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    SizedBox(
                      width: isVeryNarrow ? 56 : 80,
                      height: 20,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          trackHeight: 2,
                          activeTrackColor: accentGreen,
                          inactiveTrackColor: isDark
                              ? AppColors.glassSurfaceLight
                              : colorScheme.surfaceContainerHigh,
                          thumbColor: accentGreen,
                          overlayShape: SliderComponentShape.noOverlay,
                        ),
                        child: Slider(
                          value: volume,
                          min: 0.0,
                          max: 1.0,
                          onChanged: onVolumeChanged,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),

          const SizedBox(height: 12),

          // Horizontal scrollable multi-ambient sound buttons dock
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: AmbientSound.values.map((sound) {
                final isSelected = activeSounds.contains(sound);
                final isBuffering = isSoundBuffering != null && isSoundBuffering!(sound);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: BouncyButton(
                    onTap: () => onToggleSound(sound),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accentGreen.withValues(alpha: 0.16)
                            : (isDark
                                ? AppColors.glassSurface
                                : colorScheme.surfaceContainer),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? accentGreen
                              : (isDark
                                  ? AppColors.glassBorder
                                  : colorScheme.outlineVariant),
                          width: isSelected ? 1.4 : 0.8,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: accentGreen.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sound.icon,
                            size: 18,
                            color: isSelected
                                ? accentGreen
                                : colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            sound.labelKey.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected
                                  ? accentGreen
                                  : colorScheme.onSurface,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            if (isBuffering)
                              const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primaryGreen,
                                  ),
                                ),
                              )
                            else if (isPaused)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.amber,
                                ),
                              )
                            else
                              const _MiniEqualizerBars(),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A lightweight, continuous animated 3-bar sound equalizer widget
class _MiniEqualizerBars extends StatefulWidget {
  const _MiniEqualizerBars();

  @override
  State<_MiniEqualizerBars> createState() => _MiniEqualizerBarsState();
}

class _MiniEqualizerBarsState extends State<_MiniEqualizerBars>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        final val = _animController.value;
        // Sine wave calculations for 3 staggered bars
        final bar1Height = 4.0 + 8.0 * (0.5 + 0.5 * math.sin(val * 2 * math.pi));
        final bar2Height = 4.0 + 9.0 * (0.5 + 0.5 * math.sin((val + 0.33) * 2 * math.pi));
        final bar3Height = 4.0 + 7.0 * (0.5 + 0.5 * math.sin((val + 0.66) * 2 * math.pi));

        return SizedBox(
          width: 14,
          height: 14,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildBar(bar1Height),
              _buildBar(bar2Height),
              _buildBar(bar3Height),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBar(double height) {
    return Container(
      width: 2.5,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.4),
            blurRadius: 2,
          ),
        ],
      ),
    );
  }
}

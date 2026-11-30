import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_keys.dart';
import '../models/note_model.dart';

class TrashNoteCard extends StatefulWidget {
  final NoteModel note;
  final VoidCallback onRestore;
  final VoidCallback onPermanentDelete;

  const TrashNoteCard({
    super.key,
    required this.note,
    required this.onRestore,
    required this.onPermanentDelete,
  });

  @override
  State<TrashNoteCard> createState() => _TrashNoteCardState();
}

class _TrashNoteCardState extends State<TrashNoteCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final locale = context.locale.toString();
    final targetDateStr = DateFormat.yMMMd(locale).format(note.targetDate);
    final deletedAtStr = note.deletedAt != null
        ? DateFormat.yMMMd(locale).add_Hm().format(note.deletedAt!)
        : null;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final restoreColor =
        isDark ? AppColors.primaryGreen : const Color(0xFF047857);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -2.0 : 0.0, 0),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? colorScheme.surface
              : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.accentRed.withValues(
              alpha: _isHovered ? 0.55 : (isDark ? 0.28 : 0.35),
            ),
            width: _isHovered ? 1.2 : 1.0,
          ),
          boxShadow: [
            if (_isHovered)
              BoxShadow(
                color: AppColors.accentRed.withValues(alpha: isDark ? 0.16 : 0.10),
                blurRadius: 14,
                offset: const Offset(0, 4),
              )
            else if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Red Trash indicator strip
                Container(
                  width: 5,
                  color: AppColors.accentRed.withValues(alpha: 0.7),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2, right: 10),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.accentRed.withValues(alpha: 0.85),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    note.title,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  if (note.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      note.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Responsive Metadata Pills (Period, Priority, Date, Deleted Timestamp)
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Original Period Badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: colorScheme.primary.withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                note.periodType.labelKey.tr(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                            // Priority Pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: note.priority.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: note.priority.color.withValues(alpha: 0.38),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                note.priority.labelKey.tr(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: note.priority.color,
                                ),
                              ),
                            ),
                            // Target Date
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  targetDateStr,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            // Deleted Timestamp
                            if (deletedAtStr != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.history_toggle_off_rounded,
                                    size: 13,
                                    color: AppColors.accentRed.withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    deletedAtStr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Responsive Action Buttons (Restore & Permanent Delete)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: widget.onRestore,
                              icon: Icon(
                                Icons.restore_from_trash_rounded,
                                size: 16,
                                color: restoreColor,
                              ),
                              label: Text(
                                LocaleKeys.restorePlan.tr(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: restoreColor,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    restoreColor.withValues(alpha: 0.10),
                                side: BorderSide(
                                  color: restoreColor.withValues(alpha: 0.45),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: widget.onPermanentDelete,
                              icon: const Icon(
                                Icons.delete_forever_rounded,
                                size: 16,
                                color: AppColors.accentRed,
                              ),
                              label: Text(
                                LocaleKeys.deletePermanently.tr(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accentRed,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    AppColors.accentRed.withValues(alpha: 0.08),
                                side: BorderSide(
                                  color:
                                      AppColors.accentRed.withValues(alpha: 0.4),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:keepgo/models/task.dart';
import 'package:keepgo/logic/ranking.dart';
import 'package:keepgo/utils/app_theme.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final Widget trailing;
  final Color stripe;
  final String? subtitle;
  final Importance? importance;
  final VoidCallback? onTap;

  const TaskCard({
    super.key,
    required this.task,
    required this.trailing,
    required this.stripe,
    this.subtitle,
    this.importance,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final showPill = importance != null && importance != Importance.low;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A383C44), // the deep blue at 10%
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 8, color: stripe), // the category color
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: task.isDone
                                      ? AppColors.muted
                                      : AppColors.ink,
                                  decoration: task.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              if (subtitle != null || showPill)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    children: [
                                      if (subtitle != null)
                                        Text(
                                          subtitle!,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      if (subtitle != null && showPill)
                                        const SizedBox(width: 8),
                                      if (showPill)
                                        ImportancePill(level: importance!),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        trailing,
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

class ImportancePill extends StatelessWidget {
  final Importance level;

  const ImportancePill({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final high = level == Importance.high;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: high ? AppColors.primary : AppColors.tint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        high ? 'Important' : 'Medium',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: high ? AppColors.accent : AppColors.ink,
        ),
      ),
    );
  }
}

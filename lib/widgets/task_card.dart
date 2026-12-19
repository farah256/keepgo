import 'package:flutter/material.dart';
import 'package:slothy/models/task.dart';
import 'package:slothy/logic/ranking.dart';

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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            color: const Color(0xFFF6F6F6),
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: task.isDone
                                        ? Colors.grey
                                        : Colors.black,
                                    decoration: task.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                if (subtitle != null || showPill)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        if (subtitle != null)
                                          Text(
                                            subtitle!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: high ? Colors.black : Colors.transparent,
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        high ? 'Important' : 'Medium',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: high ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
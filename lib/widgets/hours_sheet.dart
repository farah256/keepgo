import 'package:flutter/material.dart';
import 'package:keepgo/utils/app_theme.dart';

// Closes with the number of hours. Skip = 0 hours.
// Closing by tapping outside returns null (= cancel).
class HoursSheet extends StatefulWidget {
  final String title;

  const HoursSheet({super.key, required this.title});

  @override
  State<HoursSheet> createState() => _HoursSheetState();
}

class _HoursSheetState extends State<HoursSheet> {
  final controller = TextEditingController();

  static const options = {
    5: '5 min',
    10: '10 min',
    15: '15 min',
    30: '30 min',
    45: '45 min',
    60: '1 h',
    90: '1.5 h',
    120: '2 h',
    180: '3 h',
  };
  void submitCustom() {
    final value = double.tryParse(controller.text.trim().replaceAll(',', '.'));
    if (value == null || value < 0) return;
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How long did it take?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(widget.title, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final option in options.entries)
                ActionChip(
                  label: Text(option.value),
                  onPressed: () => Navigator.pop(context, option.key / 60),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onSubmitted: (_) => submitCustom(),
                  decoration: const InputDecoration(hintText: 'Other (hours)'),
                ),
              ),
              TextButton(
                onPressed: submitCustom,
                child: const Text(
                  'OK',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.pop(context, 0.0),
              child: const Text(
                'Skip',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

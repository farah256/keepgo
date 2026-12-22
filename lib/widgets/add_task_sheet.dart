import 'package:flutter/material.dart';
import 'package:keepgo/models/category.dart';
import 'package:keepgo/utils/app_theme.dart';

class AddTaskSheet extends StatefulWidget {
  final List<Category> categories;
  final void Function(String title, int? categoryId) onAdd;

  const AddTaskSheet({
    super.key,
    required this.categories,
    required this.onAdd,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  int? selectedCategoryId; // optional. Stays selected for the next task.

  void submit(String text) {
    final title = text.trim();
    if (title.isEmpty) return;

    widget.onAdd(title, selectedCategoryId);
    controller.clear();
    focusNode.requestFocus();
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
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
          TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'What is on your mind?',
              border: InputBorder.none,
            ),
            onSubmitted: submit,
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final c in widget.categories)
                ChoiceChip(
                  label: Text(c.name),
                  avatar: CircleAvatar(
                    radius: 6,
                    backgroundColor: Color(c.color),
                  ),
                  selected: selectedCategoryId == c.id,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: selectedCategoryId == c.id
                        ? Colors.white
                        : AppColors.primary,
                  ),
                  showCheckmark: false,
                  onSelected: (picked) {
                    setState(() {
                      selectedCategoryId = picked ? c.id : null;
                    });
                    focusNode.requestFocus();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

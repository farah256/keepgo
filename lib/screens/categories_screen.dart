import 'dart:math';
import 'package:flutter/material.dart';
import 'package:keepgo/models/category.dart';
import 'package:keepgo/data/database.dart';
import 'package:keepgo/utils/app_theme.dart';
import 'package:keepgo/utils/colors.dart';
import 'package:keepgo/utils/refresh.dart';
import 'package:keepgo/widgets/screen_header.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Category> categories = [];
  final nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    dataVersion.addListener(onRefresh);
    load();
  }

  @override
  void dispose() {
    dataVersion.removeListener(onRefresh);
    nameController.dispose();
    super.dispose();
  }

  void onRefresh() {
    load();
  }

  Future<void> load() async {
    final list = await TaskDatabase.instance.getCategories();
    if (!mounted) return;
    setState(() {
      categories = list;
    });
  }

  Future<void> add() async {
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    await TaskDatabase.instance.insertCategory(
      name,
      5,
      randomThemeColor(categories.map((c) => c.color).toList()),
    );
    nameController.clear();
    await load();
  }

  Future<void> changePriority(Category c, int delta) async {
    setState(() {
      c.priority = max(1, min(10, c.priority + delta));
    });
    await TaskDatabase.instance.saveCategory(c);
  }

  Future<void> newColor(Category c) async {
    final others = categories.where((x) => x != c).map((x) => x.color).toList();
    setState(() {
      c.color = randomThemeColor(others);
    });
    await TaskDatabase.instance.saveCategory(c);
  }

  Future<void> remove(Category c) async {
    await TaskDatabase.instance.deleteCategory(c);
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(title: 'Categories'),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Text(
                  'Priority 10 = most important. Higher priority tasks '
                  'appear first in Chaos.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),

              Expanded(
                child: ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final c = categories[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => newColor(c),
                            child: Container(
                              width: 22,
                              height: 22,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: Color(c.color),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              c.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                          IconButton(
                            onPressed: () => changePriority(c, -1),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '${c.priority}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          IconButton(
                            onPressed: () => changePriority(c, 1),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                          IconButton(
                            onPressed: () => remove(c),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => add(),
                        decoration: const InputDecoration(
                          hintText: 'New category',
                        ),
                      ),
                    ),
                    IconButton(onPressed: add, icon: const Icon(Icons.add)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

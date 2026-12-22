import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keepgo/data/backup.dart';
import 'package:keepgo/utils/app_theme.dart';
import 'package:keepgo/widgets/screen_header.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String message = '';

  Future<void> copyBackup() async {
    final text = await Backup.export();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      message =
          'Copied (${(text.length / 1024).ceil()} KB). '
          'Now paste it into a notes app, or send it to yourself.';
    });
  }

  Future<void> restoreBackup() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clip?.text ?? '';
    if (text.isEmpty) {
      setState(
        () => message = 'The clipboard is empty. Copy your backup text first.',
      );
      return;
    }
    if (!mounted) return;

    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace everything?'),
        content: const Text(
          'Everything on this phone will be replaced by the backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Replace',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
    if (sure != true) return;

    final error = await Backup.restore(text);
    if (!mounted) return;
    setState(() {
      message = error ?? 'Restored. Go back to see your data.';
    });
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
              const ScreenHeader(title: 'Backup'),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, 24),
                child: Text(
                  'Your data lives only on this phone. Copy a backup now and '
                  'then, and keep the text somewhere safe.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: copyBackup,
                  child: const Text('Copy backup'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: restoreBackup,
                  child: const Text('Restore from clipboard'),
                ),
              ),
              Padding(padding: const EdgeInsets.all(12), child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}

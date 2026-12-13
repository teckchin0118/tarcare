import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';

class StudentSettingsPage extends StatelessWidget {
  const StudentSettingsPage({super.key});

  Widget themeOption(
    BuildContext context,
    ThemeMode current,
    ThemeMode value,
    IconData icon,
    String title,
    String subtitle,
  ) {
    final selected = current == value;
    return ListTile(
      onTap: () => ThemeController.change(value),
      leading: IconTile(icon: icon, color: AppColors.primary, size: 36),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: context.faint, fontSize: 12)),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? context.accent : context.faint,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.mode,
        builder: (context, mode, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Theme',
                  style: TextStyle(fontWeight: FontWeight.bold, color: context.faint),
                ),
              ),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    themeOption(context, mode, ThemeMode.light, Icons.light_mode_outlined,
                        'Light', 'Always use the light look'),
                    const Divider(height: 1),
                    themeOption(context, mode, ThemeMode.dark, Icons.dark_mode_outlined,
                        'Dark', 'Always use the dark look'),
                    const Divider(height: 1),
                    themeOption(context, mode, ThemeMode.system, Icons.brightness_auto_outlined,
                        'Auto', 'Follow the phone setting'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

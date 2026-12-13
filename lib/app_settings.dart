import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';

String themeModeLabel(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'Light';
    case ThemeMode.dark:
      return 'Dark';
    case ThemeMode.system:
      return 'Auto';
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeController.mode,
                  builder: (context, mode, child) {
                    return ListTile(
                      leading: const IconTile(icon: Icons.palette_outlined, color: AppColors.primary, size: 36),
                      title: const Text('Theme'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(themeModeLabel(mode), style: TextStyle(color: context.faint)),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ThemeSettingsPage()),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ThemeSettingsPage extends StatelessWidget {
  const ThemeSettingsPage({super.key});

  Widget themeOption(
      BuildContext context,
      ThemeMode current,
      ThemeMode value,
      IconData icon,
      String subtitle,
      ) {
    final selected = current == value;
    return ListTile(
      onTap: () => ThemeController.change(value),
      leading: IconTile(icon: icon, color: AppColors.primary, size: 36),
      title: Text(themeModeLabel(value), style: const TextStyle(fontWeight: FontWeight.w600)),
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
      appBar: AppBar(title: const Text('Theme')),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.mode,
        builder: (context, mode, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    themeOption(context, mode, ThemeMode.light, Icons.light_mode_outlined,
                        'Always use the light look'),
                    const Divider(height: 1),
                    themeOption(context, mode, ThemeMode.dark, Icons.dark_mode_outlined,
                        'Always use the dark look'),
                    const Divider(height: 1),
                    themeOption(context, mode, ThemeMode.system, Icons.brightness_auto_outlined,
                        'Follow the phone setting'),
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
import 'package:flutter/material.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/local_db.dart';

class AppColors {
  static const primary = Color(0xFF146C5E);
  static const primarySoft = Color(0xFFE3F0EC);
  static const navy = Color(0xFF13212E);
  static const background = Color(0xFFF1F3F1);
  static const border = Color(0xFFE2E6E3);
  static const text = Color(0xFF13212E);
  static const muted = Color(0xFF6B7672);
  static const points = Color(0xFFF2B33D);
  static const critical = Color(0xFFD64545);
  static const high = Color(0xFFE8762B);
  static const medium = Color(0xFFD99A1E);
  static const low = Color(0xFF2E9E5B);
}

class Palette {
  const Palette({
    required this.page,
    required this.surface,
    required this.line,
    required this.ink,
    required this.faint,
    required this.soft,
    required this.track,
  });

  final Color page;
  final Color surface;
  final Color line;
  final Color ink;
  final Color faint;
  final Color soft;
  final Color track;

  static const light = Palette(
    page: AppColors.background,
    surface: Colors.white,
    line: AppColors.border,
    ink: AppColors.text,
    faint: AppColors.muted,
    soft: AppColors.primarySoft,
    track: Color(0xFFE6EAE7),
  );

  static const dark = Palette(
    page: Color(0xFF0F171E),
    surface: Color(0xFF1A242D),
    line: Color(0xFF2C3943),
    ink: Color(0xFFE7ECEA),
    faint: Color(0xFF9AA6A2),
    soft: Color(0xFF173A34),
    track: Color(0xFF26323C),
  );
}

extension AppPalette on BuildContext {
  Palette get palette {
    return Theme.of(this).brightness == Brightness.dark ? Palette.dark : Palette.light;
  }

  Color get page => palette.page;
  Color get surface => palette.surface;
  Color get line => palette.line;
  Color get ink => palette.ink;
  Color get faint => palette.faint;
  Color get soft => palette.soft;
  Color get track => palette.track;
  Color get accent => Theme.of(this).colorScheme.primary;
}

class ThemeController {
  static final mode = ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> load() async {
    final saved = await LocalDb.readCache('theme_mode');
    switch (saved?.data) {
      case 'light':
        mode.value = ThemeMode.light;
      case 'dark':
        mode.value = ThemeMode.dark;
      default:
        mode.value = ThemeMode.system;
    }
  }

  static Future<void> change(ThemeMode value) async {
    mode.value = value;
    await LocalDb.saveCache('theme_mode', value.name);
  }
}

ThemeData buildAppTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? Palette.dark : Palette.light;

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: brightness,
    primary: dark ? const Color(0xFF3FA796) : AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.navy,
    surface: p.surface,
    onSurface: p.ink,
    error: AppColors.critical,
  );

  final roundedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: p.line),
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.page,
    appBarTheme: AppBarTheme(
      backgroundColor: p.page,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: p.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      errorMaxLines: 3,
      helperMaxLines: 3,
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: roundedBorder,
      enabledBorder: roundedBorder,
      focusedBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.critical),
      ),
      focusedErrorBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.critical, width: 1.5),
      ),
      prefixIconColor: p.faint,
      suffixIconColor: p.faint,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        backgroundColor: p.surface,
        minimumSize: const Size(64, 50),
        side: BorderSide(color: p.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      shape: const StadiumBorder(),
      side: BorderSide(color: p.line),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      color: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return dark ? AppColors.primary : AppColors.navy;
        }
        return p.surface;
      }),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return p.ink;
        }),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: p.surface,
      indicatorColor: p.soft,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: scheme.primary,
          );
        }
        return TextStyle(fontSize: 12, color: p.faint);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: scheme.primary);
        }
        return IconThemeData(color: p.faint);
      }),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.track,
        selectedBackgroundColor: p.surface,
        selectedForegroundColor: p.ink,
        foregroundColor: p.faint,
        side: BorderSide.none,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      showDragHandle: true,
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: p.line,
    ),
    listTileTheme: ListTileThemeData(iconColor: scheme.primary),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF2C3943) : AppColors.navy,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      actionTextColor: AppColors.points,
      closeIconColor: Colors.white70,
    ),
  );
}

class CategoryLook {
  const CategoryLook(this.icon, this.background, this.foreground);

  final IconData icon;
  final Color background;
  final Color foreground;
}

CategoryLook categoryLook(String? icon) {
  switch (icon) {
    case 'bolt':
      return const CategoryLook(Icons.bolt, Color(0xFFF6DCCB), Color(0xFFC0582E));
    case 'water':
      return const CategoryLook(Icons.water_damage_outlined, Color(0xFFD6E4F4), Color(0xFF3E6FA8));
    case 'snowflake':
      return const CategoryLook(Icons.ac_unit, Color(0xFFD3E7EA), Color(0xFF3D7F8C));
    case 'drop':
      return const CategoryLook(Icons.water_drop_outlined, Color(0xFFD6E4F4), Color(0xFF3E6FA8));
    case 'flask':
      return const CategoryLook(Icons.science_outlined, Color(0xFFE4DCF1), Color(0xFF6B57A0));
    case 'chair':
      return const CategoryLook(Icons.chair_outlined, Color(0xFFEDE3D1), Color(0xFF8A6F45));
    default:
      return const CategoryLook(Icons.build_outlined, AppColors.primarySoft, AppColors.primary);
  }
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.icon, this.size = 56});

  final String? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = categoryLook(icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: look.background,
        borderRadius: BorderRadius.circular(size / 4),
      ),
      child: Icon(look.icon, color: look.foreground, size: size * 0.5),
    );
  }
}

class SeverityPill extends StatelessWidget {
  const SeverityPill({super.key, required this.severity});

  final String severity;

  @override
  Widget build(BuildContext context) {
    final color = severityColor(severity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 5),
          Text(
            severityLabel(severity),
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.status, this.label});

  final String status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label ?? statusLabel(status),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class PointsBadge extends StatelessWidget {
  const PointsBadge({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.points, shape: BoxShape.circle),
      child: Text(
        'P',
        style: TextStyle(
          fontSize: size * 0.55,
          fontWeight: FontWeight.bold,
          color: AppColors.navy,
        ),
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, this.size = 40});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size / 3.5),
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

class StepBar extends StatelessWidget implements PreferredSizeWidget {
  const StepBar({super.key, required this.step, required this.total});

  final int step;
  final int total;

  @override
  Size get preferredSize => const Size.fromHeight(14);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                decoration: BoxDecoration(
                  color: i < step ? AppColors.primary : context.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

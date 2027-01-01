import 'package:flutter/material.dart';
import '../theme/theme_controller.dart';

class ThemeSelectorCard extends StatelessWidget {
  final bool compact;

  const ThemeSelectorCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        final current = themeController.themeMode;

        if (compact) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aparência',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('Sistema', style: TextStyle(fontSize: 11.5)),
                        icon: Icon(Icons.brightness_auto, size: 16),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Claro', style: TextStyle(fontSize: 11.5)),
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Escuro', style: TextStyle(fontSize: 11.5)),
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                    ],
                    selected: {current},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        themeController.setThemeMode(selection.first);
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        }

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.palette_outlined, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    const Text(
                      'Aparência e Tema do Mapa',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Por padrão, o app e o mapa acompanham automaticamente o tema do seu dispositivo.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('Sistema'),
                        icon: Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Claro'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Escuro'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {current},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        themeController.setThemeMode(selection.first);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showThemePickerSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return AnimatedBuilder(
        animation: themeController,
        builder: (context, _) {
          final current = themeController.themeMode;
          final bottomInset = MediaQuery.of(context).viewPadding.bottom;

          return SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      'Aparência do aplicativo',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    groupValue: current,
                    secondary: const Icon(Icons.brightness_auto),
                    title: const Text('Padrão do sistema'),
                    subtitle: const Text(
                      'Alterna automaticamente conforme o dispositivo',
                    ),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeController.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    groupValue: current,
                    secondary: const Icon(Icons.light_mode_outlined),
                    title: const Text('Claro'),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeController.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    groupValue: current,
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Escuro'),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeController.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

// tabs/settings_tab.dart
import 'package:flutter/material.dart';
import '../utils/preferences.dart';

class SettingsTab extends StatefulWidget {
  final void Function(ThemeMode) themeSetter;
  const SettingsTab({super.key, required this.themeSetter});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late bool isDark;
  late int boardSize;
  late bool soundOn;

  @override
  void initState() {
    super.initState();
    isDark = Preferences.isDarkMode;
    boardSize = Preferences.boardSize;
    soundOn = Preferences.soundOn;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark Theme'),
            value: isDark,
            onChanged: (val) {
              setState(() => isDark = val);
              Preferences.isDarkMode = val;
              widget.themeSetter(val ? ThemeMode.dark : ThemeMode.light);
            },
          ),
          ListTile(
            title: const Text('Board Size'),
            subtitle: Text('$boardSize x $boardSize'),
            trailing: DropdownButton<int>(
              value: boardSize,
              onChanged: (val) {
                if (val != null) {
                  setState(() => boardSize = val);
                  Preferences.boardSize = val;
                }
              },
              items: const [4, 5, 6].map((size) => DropdownMenuItem(
                value: size,
                child: Text('${size}x$size'),
              )).toList(),
            ),
          ),
          SwitchListTile(
            title: const Text('Sound Effects'),
            value: soundOn,
            onChanged: (val) {
              setState(() => soundOn = val);
              Preferences.soundOn = val;
            },
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'dna_screen.dart';
import 'ideas_screen.dart';
import 'radar_screen.dart';
import 'scripts_screen.dart';
import 'studio_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [IdeasScreen(), RadarScreen(), ScriptsScreen(), StudioScreen(), DnaScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.lightbulb_outline), selectedIcon: Icon(Icons.lightbulb), label: 'Ideas'),
          NavigationDestination(icon: Icon(Icons.radar_outlined), selectedIcon: Icon(Icons.radar), label: 'Radar'),
          NavigationDestination(icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Scripts'),
          NavigationDestination(icon: Icon(Icons.movie_edit), label: 'Studio'),
          NavigationDestination(icon: Icon(Icons.fingerprint), label: 'My DNA'),
        ],
      ),
    );
  }
}

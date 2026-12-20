import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../widgets/common.dart';
import 'script_editor_screen.dart';

class ScriptsScreen extends StatelessWidget {
  const ScriptsScreen({super.key});

  Future<void> _newBlank(BuildContext context) async {
    final c = TextEditingController();
    final idea = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('What is the video about?'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Your idea')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Write script')),
        ],
      ),
    );
    if (idea == null || idea.isEmpty || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScriptEditorScreen.fromIdea(idea: idea)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Scripts')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('new_script'),
        onPressed: () => _newBlank(context),
        icon: const Icon(Icons.add),
        label: const Text('New script'),
      ),
      body: s.scripts.isEmpty
          ? const EmptyState(icon: Icons.edit_note, title: 'No scripts yet', subtitle: 'Pick an idea and tap "Write script", or start a new one.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: s.scripts
                  .map((sc) => Card(
                        child: ListTile(
                          title: Text(sc.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${sc.platform} • hook score ${sc.hooks.isEmpty ? '-' : sc.hooks[sc.selectedHook].score}'),
                          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => s.deleteScript(sc.id)),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScriptEditorScreen(script: sc))),
                        ),
                      ))
                  .toList(),
            ),
    );
  }
}

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'editor_screen.dart';

class StudioScreen extends StatelessWidget {
  const StudioScreen({super.key});

  Future<void> _newFromGallery(BuildContext context) async {
    final files = await ImagePicker().pickMultiVideo();
    if (files.isEmpty || !context.mounted) return;
    final s = context.read<AppState>();
    final p = VideoProject(
      id: const Uuid().v4(),
      title: 'Video ${s.projects.length + 1}',
      clips: files.map((f) => f.path).toList(),
    );
    await s.upsertProject(p);
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorScreen(projectId: p.id)));
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: const Text('Studio')),
        body: const EmptyState(
          icon: Icons.phone_iphone,
          title: 'Studio runs in the app',
          subtitle: "Teleprompter filming, rough cuts, captions and export use your phone's camera and on-device video engine. Install the iPhone or Android app to use them.",
        ),
      );
    }
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Studio')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('new_project'),
        onPressed: () => _newFromGallery(context),
        icon: const Icon(Icons.video_call),
        label: const Text('New from gallery'),
      ),
      body: s.projects.isEmpty
          ? const EmptyState(
              icon: Icons.movie_edit,
              title: 'No videos yet',
              subtitle: 'Film with the teleprompter from any script, or import clips from your gallery.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: s.projects
                  .map((p) => Card(
                        child: ListTile(
                          leading: Icon(p.exportPath != null ? Icons.check_circle : Icons.movie_outlined,
                              color: p.exportPath != null ? Colors.green : null),
                          title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${p.clips.length} clip(s)${p.exportPath != null ? ' • exported' : ''}'),
                          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => s.deleteProject(p.id)),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorScreen(projectId: p.id))),
                        ),
                      ))
                  .toList(),
            ),
    );
  }
}

import 'package:creatordna/core/app_state.dart';
import 'package:creatordna/core/config.dart';
import 'package:creatordna/core/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('persists DNA, ideas and scripts across restarts', () async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppState(prefs);
    expect(s.onboarded, isFalse);
    await s.saveDna(CreatorDna(name: 'Ana', niche: 'fitness', audience: 'busy moms'));
    await s.addIdeas([Idea(id: '1', title: 'Idea one', hook: 'hook')]);
    await s.upsertScript(Script(id: 's1', title: 'Script', body: 'body', cta: 'follow'));

    final again = AppState(prefs);
    expect(again.dna!.name, 'Ana');
    expect(again.ideas.single.title, 'Idea one');
    expect(again.scripts.single.body, 'body');
  });

  test('free quotas block after limit, Pro is unlimited', () async {
    final s = AppState(await SharedPreferences.getInstance());
    expect(s.canUse('ideas'), isTrue);
    await s.recordUse('ideas', AppConfig.freeIdeasPerDay);
    expect(s.canUse('ideas'), isFalse);
    for (var i = 0; i < AppConfig.freeExportsPerMonth; i++) {
      await s.recordUse('export');
    }
    expect(s.canUse('export'), isFalse);
    expect(s.canUse('radar'), isTrue);
    await s.setPro(true);
    expect(s.canUse('ideas'), isTrue);
    expect(s.canUse('export'), isTrue);
  });

  test('demo mode when no backend, reset clears everything', () async {
    final s = AppState(await SharedPreferences.getInstance());
    expect(s.demoMode, isTrue);
    await s.setBackend('https://x.workers.dev', 'k');
    expect(s.demoMode, isFalse);
    await s.saveDna(CreatorDna(name: 'A', niche: 'n'));
    await s.resetAll();
    expect(s.onboarded, isFalse);
  });
}

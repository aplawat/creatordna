import 'package:creatordna/core/app_state.dart';
import 'package:creatordna/core/models.dart';
import 'package:creatordna/main.dart';
import 'package:creatordna/services/demo_ai.dart';
import 'package:creatordna/services/subscription_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return AppState(await SharedPreferences.getInstance());
}

Widget _app(AppState s) => CreatorDnaApp(state: s, subscriptions: SubscriptionService(s));

void main() {
  testWidgets('onboarding builds Creator DNA in demo mode and opens home', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await _state();
    await tester.pumpWidget(_app(s));
    expect(find.text('Welcome to CreatorDNA'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('name')), 'Priya');
    await tester.enterText(find.byKey(const Key('niche')), 'Home workouts');
    await tester.enterText(find.byKey(const Key('captions')), 'Stop doing crunches! Try this 5 min core routine 🔥\n\nWhy your squats hurt your knees?');
    await tester.ensureVisible(find.byKey(const Key('build_dna')));
    await tester.tap(find.byKey(const Key('build_dna')));
    await tester.pumpAndSettle();

    expect(s.dna, isNotNull);
    expect(s.dna!.voiceTraits, isNotEmpty);
    expect(find.text('Ideas'), findsWidgets);
  });

  testWidgets('generates ideas and records quota usage', (tester) async {
    final s = await _state();
    await s.saveDna(CreatorDna(name: 'Priya', niche: 'Home workouts'));
    await tester.pumpWidget(_app(s));
    await tester.tap(find.byKey(const Key('generate_ideas')));
    await tester.pumpAndSettle();
    expect(s.ideas.length, 5);
    expect(s.usedToday('ideas'), 5);
  });

  testWidgets('Sameness Radar scores an idea offline', (tester) async {
    final s = await _state();
    await s.saveDna(CreatorDna(name: 'Priya', niche: 'fitness'));
    await tester.pumpWidget(_app(s));
    await tester.tap(find.text('Radar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('radar_input')), '5 fitness tips nobody tells you');
    await tester.tap(find.byKey(const Key('radar_check')));
    await tester.pumpAndSettle();
    expect(s.usedToday('radar'), 1);
    expect(find.textContaining('Saturated'), findsOneWidget);
  });

  test('demo AI writes a full script with scored hooks', () async {
    final script = await DemoAiClient(latency: Duration.zero)
        .writeScript(CreatorDna(name: 'P', niche: 'cooking'), 'Budget meal prep');
    expect(script.hooks.length, greaterThanOrEqualTo(3));
    expect(script.hooks.every((h) => h.score > 0), isTrue);
    expect(script.body, isNotEmpty);
    expect(script.shotList, isNotEmpty);
  });
}

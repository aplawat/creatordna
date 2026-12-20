import 'package:creatordna/core/app_state.dart';
import 'package:creatordna/core/models.dart';
import 'package:creatordna/features/paywall_screen.dart';
import 'package:creatordna/main.dart';
import 'package:creatordna/services/insights.dart';
import 'package:creatordna/services/subscription_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _link = 'https://docs.google.com/forms/d/e/1FAIpQLSabc/viewform?usp=pp_url'
    '&entry.111=type&entry.222=email&entry.333=price&entry.444=rating&entry.555=message';

Future<AppState> _onboarded() async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState(await SharedPreferences.getInstance());
  await s.saveDna(CreatorDna(name: 'Priya', niche: 'fitness'));
  return s;
}

void main() {
  final requests = <http.Request>[];

  setUp(() {
    requests.clear();
    Insights.client = MockClient((r) async {
      requests.add(r);
      return http.Response('ok', 200);
    });
    Insights.formLink = _link;
    Insights.goatCounterCode = 'creatordna';
  });

  tearDown(() {
    Insights.formLink = '';
    Insights.goatCounterCode = '';
  });

  test('parses a Google Form pre-filled link', () {
    final t = FormTarget.parse(_link)!;
    expect(t.submitUri.toString(), 'https://docs.google.com/forms/d/e/1FAIpQLSabc/formResponse');
    expect(t.fields, {'type': 'entry.111', 'email': 'entry.222', 'price': 'entry.333', 'rating': 'entry.444', 'message': 'entry.555'});
    expect(FormTarget.parse(''), isNull);
    expect(FormTarget.parse('https://example.com/viewform?entry.1=email'), isNull);
  });

  test('track sends a GoatCounter event hit', () async {
    await Insights.track('use_ideas');
    expect(requests.single.url.host, 'creatordna.goatcounter.com');
    expect(requests.single.url.queryParameters['p'], endsWith('/use_ideas'));
    expect(requests.single.url.queryParameters['e'], 'true');
  });

  testWidgets('paywall collects waitlist email and price', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await _onboarded();
    await tester.pumpWidget(CreatorDnaApp(state: s, subscriptions: SubscriptionService(s)));
    await tester.tap(find.text('My DNA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start your 7-day free trial'));
    await tester.pumpAndSettle();
    expect(find.byType(PaywallScreen), findsOneWidget);
    expect(find.text('Pro is coming soon'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('waitlist_email')), 'priya@example.com');
    await tester.tap(find.text('\$4.99/month'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('join_waitlist')));
    await tester.tap(find.byKey(const Key('join_waitlist')));
    await tester.pumpAndSettle();

    final form = requests.firstWhere((r) => r.method == 'POST');
    expect(form.bodyFields, {'entry.111': 'pro_waitlist', 'entry.222': 'priya@example.com', 'entry.333': '\$4.99/month'});
    expect(s.waitlisted, isTrue);
    expect(find.text("You're on the early-access list"), findsOneWidget);
  });

  testWidgets('feedback sheet sends rating and comment', (tester) async {
    final s = await _onboarded();
    await tester.pumpWidget(CreatorDnaApp(state: s, subscriptions: SubscriptionService(s)));
    await tester.tap(find.byKey(const Key('open_feedback')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('star_4')));
    await tester.enterText(find.byKey(const Key('feedback_message')), 'Love the Radar');
    await tester.tap(find.byKey(const Key('send_feedback')));
    await tester.pumpAndSettle();

    final form = requests.firstWhere((r) => r.method == 'POST');
    expect(form.bodyFields, {'entry.111': 'feedback', 'entry.444': '4', 'entry.555': 'Love the Radar'});
    expect(find.text('Thanks! Your feedback was sent.'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_state.dart';
import 'features/home_shell.dart';
import 'features/onboarding_screen.dart';
import 'services/insights.dart';
import 'services/subscription_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(prefs);
  final subs = SubscriptionService(state);
  subs.init();
  unawaited(Insights.track('app_open'));
  runApp(CreatorDnaApp(state: state, subscriptions: subs));
}

const brand = Color(0xFF7C3AED);

ThemeData buildTheme(Brightness b) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: brand, brightness: b),
      cardTheme: const CardThemeData(elevation: 0.5, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)))),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );

class CreatorDnaApp extends StatelessWidget {
  const CreatorDnaApp({super.key, required this.state, required this.subscriptions});
  final AppState state;
  final SubscriptionService subscriptions;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider.value(value: subscriptions),
      ],
      child: MaterialApp(
        title: 'CreatorDNA',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: Consumer<AppState>(
          builder: (_, s, _) => s.onboarded ? const HomeShell() : const OnboardingScreen(),
        ),
      ),
    );
  }
}

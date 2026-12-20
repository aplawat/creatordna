import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';

/// Where a Google Form's pre-filled link sends answers, and which entry id holds each field.
class FormTarget {
  FormTarget(this.submitUri, this.fields);
  final Uri submitUri;
  final Map<String, String> fields;

  static const fieldNames = {'type', 'email', 'price', 'rating', 'message'};

  /// Parses a "Get pre-filled link" URL whose answers are the field names themselves.
  static FormTarget? parse(String link) {
    final uri = Uri.tryParse(link.trim());
    if (uri == null || !uri.path.contains('/forms/') || !uri.path.endsWith('/viewform')) return null;
    final fields = <String, String>{};
    uri.queryParameters.forEach((k, v) {
      final name = v.trim().toLowerCase();
      if (k.startsWith('entry.') && fieldNames.contains(name)) fields[name] = k;
    });
    if (!fields.containsKey('type')) return null;
    final path = uri.path.replaceFirst(RegExp(r'/viewform$'), '/formResponse');
    return FormTarget(Uri(scheme: uri.scheme, host: uri.host, path: path), fields);
  }
}

/// Free demand validation: anonymous event counts (GoatCounter) and Pro-waitlist/feedback answers (Google Form).
/// Both are no-ops until configured in [AppConfig].
class Insights {
  static http.Client client = http.Client();
  static String goatCounterCode = AppConfig.goatCounterCode;
  static String formLink = AppConfig.formLink;
  static final _rnd = Random();

  static String get platform => kIsWeb ? 'web' : defaultTargetPlatform.name;
  static FormTarget? get form => FormTarget.parse(formLink);
  static bool get formsEnabled => form != null;

  static Future<void> track(String event) async {
    if (goatCounterCode.isEmpty) return;
    final uri = Uri.https('$goatCounterCode.goatcounter.com', '/count', {
      'p': '$platform/$event',
      't': event,
      'e': 'true',
      'rnd': '${_rnd.nextInt(1 << 30)}',
    });
    try {
      await client.get(uri).timeout(const Duration(seconds: 8));
    } catch (_) {
      // Browsers hide the cross-origin response; the hit is still recorded.
    }
  }

  /// Sends one form response. Returns false only if forms are off or the request could not be sent.
  static Future<bool> submit(String type, Map<String, String> answers) async {
    final target = form;
    if (target == null) return false;
    final body = <String, String>{target.fields['type']!: type};
    answers.forEach((k, v) {
      final id = target.fields[k];
      if (id != null && v.trim().isNotEmpty) body[id] = v.trim();
    });
    try {
      final res = await client.post(target.submitUri, body: body).timeout(const Duration(seconds: 15));
      return res.statusCode < 400;
    } on http.ClientException {
      // On web, Google Forms sends no CORS headers, so the browser throws after the response is saved.
      return kIsWeb;
    } catch (_) {
      return false;
    }
  }
}

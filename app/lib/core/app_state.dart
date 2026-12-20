import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'models.dart';
import '../services/insights.dart';

/// Local-first state: everything lives on the device (no server, no hosting cost).
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  CreatorDna? dna;
  List<Idea> ideas = [];
  List<Script> scripts = [];
  List<VideoProject> projects = [];
  bool isPro = false;
  bool waitlisted = false;
  String proxyUrlOverride = '';
  String appKeyOverride = '';

  String get proxyUrl => proxyUrlOverride.isNotEmpty ? proxyUrlOverride : AppConfig.proxyUrl;
  String get appKey => appKeyOverride.isNotEmpty ? appKeyOverride : AppConfig.appKey;
  bool get demoMode => proxyUrl.isEmpty;
  bool get onboarded => dna != null;

  void _load() {
    final raw = _prefs.getString('dna');
    dna = raw == null ? null : CreatorDna.fromJson(jsonDecode(raw));
    ideas = decodeList(_prefs.getString('ideas'), Idea.fromJson);
    scripts = decodeList(_prefs.getString('scripts'), Script.fromJson);
    projects = decodeList(_prefs.getString('projects'), VideoProject.fromJson);
    isPro = _prefs.getBool('isPro') ?? false;
    waitlisted = _prefs.getBool('waitlisted') ?? false;
    proxyUrlOverride = _prefs.getString('proxyUrl') ?? '';
    appKeyOverride = _prefs.getString('appKey') ?? '';
  }

  Future<void> saveDna(CreatorDna d) async {
    if (dna == null) unawaited(Insights.track('dna_built'));
    dna = d;
    await _prefs.setString('dna', jsonEncode(d.toJson()));
    notifyListeners();
  }

  Future<void> addIdeas(List<Idea> items) async {
    ideas = [...items, ...ideas];
    await _persistIdeas();
  }

  Future<void> updateIdea(Idea idea) async {
    ideas = ideas.map((i) => i.id == idea.id ? idea : i).toList();
    await _persistIdeas();
  }

  Future<void> deleteIdea(String id) async {
    ideas = ideas.where((i) => i.id != id).toList();
    await _persistIdeas();
  }

  Future<void> _persistIdeas() async {
    await _prefs.setString('ideas', encodeList(ideas, (i) => i.toJson()));
    notifyListeners();
  }

  Future<void> upsertScript(Script s) async {
    final exists = scripts.any((x) => x.id == s.id);
    if (!exists) unawaited(Insights.track('script_created'));
    scripts = exists ? scripts.map((x) => x.id == s.id ? s : x).toList() : [s, ...scripts];
    await _prefs.setString('scripts', encodeList(scripts, (x) => x.toJson()));
    notifyListeners();
  }

  Future<void> deleteScript(String id) async {
    scripts = scripts.where((s) => s.id != id).toList();
    await _prefs.setString('scripts', encodeList(scripts, (x) => x.toJson()));
    notifyListeners();
  }

  Future<void> upsertProject(VideoProject p) async {
    final exists = projects.any((x) => x.id == p.id);
    projects = exists ? projects.map((x) => x.id == p.id ? p : x).toList() : [p, ...projects];
    await _prefs.setString('projects', encodeList(projects, (x) => x.toJson()));
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    projects = projects.where((p) => p.id != id).toList();
    await _prefs.setString('projects', encodeList(projects, (x) => x.toJson()));
    notifyListeners();
  }

  Future<void> setPro(bool value) async {
    isPro = value;
    await _prefs.setBool('isPro', value);
    notifyListeners();
  }

  Future<void> setWaitlisted() async {
    waitlisted = true;
    await _prefs.setBool('waitlisted', true);
    notifyListeners();
  }

  Future<void> setBackend(String url, String key) async {
    proxyUrlOverride = url.trim();
    appKeyOverride = key.trim();
    await _prefs.setString('proxyUrl', proxyUrlOverride);
    await _prefs.setString('appKey', appKeyOverride);
    notifyListeners();
  }

  // ---- Free-tier quotas ----
  String _dayKey(String name) {
    final n = DateTime.now();
    return 'usage_${name}_${n.year}-${n.month}-${n.day}';
  }

  String _monthKey(String name) {
    final n = DateTime.now();
    return 'usage_${name}_${n.year}-${n.month}';
  }

  int usedToday(String name) => _prefs.getInt(_dayKey(name)) ?? 0;
  int usedThisMonth(String name) => _prefs.getInt(_monthKey(name)) ?? 0;

  bool canUse(String name) {
    if (isPro) return true;
    switch (name) {
      case 'ideas':
        return usedToday('ideas') < AppConfig.freeIdeasPerDay;
      case 'radar':
        return usedToday('radar') < AppConfig.freeRadarChecksPerDay;
      case 'export':
        return usedThisMonth('export') < AppConfig.freeExportsPerMonth;
    }
    return true;
  }

  Future<void> recordUse(String name, [int count = 1]) async {
    unawaited(Insights.track('use_$name'));
    final key = name == 'export' ? _monthKey(name) : _dayKey(name);
    await _prefs.setInt(key, (_prefs.getInt(key) ?? 0) + count);
    notifyListeners();
  }

  Future<void> resetAll() async {
    await _prefs.clear();
    _load();
    notifyListeners();
  }
}

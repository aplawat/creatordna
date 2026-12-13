import 'dart:convert';

/// LLMs sometimes wrap JSON in ``` fences or add prose; pull out the first JSON object/array.
dynamic extractJson(String text) {
  var t = text.trim();
  final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(t);
  if (fence != null) t = fence.group(1)!.trim();
  try {
    return jsonDecode(t);
  } catch (_) {}
  final starts = [t.indexOf('{'), t.indexOf('[')].where((i) => i >= 0).toList()..sort();
  if (starts.isEmpty) throw const FormatException('No JSON found in AI response');
  final start = starts.first;
  final close = t[start] == '{' ? '}' : ']';
  final end = t.lastIndexOf(close);
  if (end <= start) throw const FormatException('Unterminated JSON in AI response');
  return jsonDecode(t.substring(start, end + 1));
}

List<String> stringList(dynamic v) =>
    v is List ? v.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList() : <String>[];

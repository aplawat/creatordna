import 'dart:convert';

import 'package:http/http.dart' as http;

class YouTubeVideo {
  final String title;
  final String channel;
  final String description;
  const YouTubeVideo(this.title, this.channel, [this.description = '']);
}

/// Public YouTube data via the Worker (YouTube Data API key stays server-side, free 10k units/day).
class YouTubeService {
  YouTubeService(this.baseUrl, this.appKey, {http.Client? client}) : _http = client ?? http.Client();
  final String baseUrl;
  final String appKey;
  final http.Client _http;

  bool get available => baseUrl.isNotEmpty;

  Future<List<YouTubeVideo>> _get(String path, Map<String, String> params) async {
    if (!available) return [];
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path').replace(queryParameters: params);
    final res = await _http.get(uri, headers: {'X-App-Key': appKey}).timeout(const Duration(seconds: 20));
    if (res.statusCode >= 400) throw Exception('YouTube lookup failed (${res.statusCode})');
    final items = (jsonDecode(res.body)['items'] as List? ?? const []);
    return items
        .map((e) => YouTubeVideo((e['title'] ?? '').toString(), (e['channel'] ?? '').toString(), (e['description'] ?? '').toString()))
        .where((v) => v.title.isNotEmpty)
        .toList();
  }

  /// Top Shorts for a topic - used by Sameness Radar.
  Future<List<YouTubeVideo>> searchShorts(String query) => _get('/v1/youtube/search', {'q': query});

  /// A creator's recent uploads by @handle - used to build Creator DNA.
  Future<List<YouTubeVideo>> channelUploads(String handle) =>
      _get('/v1/youtube/channel', {'handle': handle.replaceAll('@', '').trim()});
}

/// Offline sample corpus so Sameness Radar is testable without network.
List<String> demoCorpus(String topic) {
  final t = topic.toLowerCase();
  return [
    '5 $t tips nobody tells you',
    '$t tips for beginners',
    'Top 5 $t tips you need to know',
    'The best $t hacks of 2026',
    '$t mistakes beginners make',
    'Common $t mistakes to avoid',
    'Day in my life as a $t creator',
    'How I got started with $t',
    '$t routine that changed my life',
    'Things I wish I knew before $t',
  ];
}

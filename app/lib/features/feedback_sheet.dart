import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/insights.dart';
import '../widgets/common.dart';

Future<void> showFeedbackSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const FeedbackSheet(),
    );

class FeedbackSheet extends StatefulWidget {
  const FeedbackSheet({super.key});
  @override
  State<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<FeedbackSheet> {
  int _rating = 0;
  final _message = TextEditingController();
  final _email = TextEditingController();

  Future<void> _send() async {
    if (_rating == 0 && _message.text.trim().isEmpty) throw Exception('Pick a rating or write a comment.');
    final ok = await Insights.submit('feedback', {
      'rating': _rating == 0 ? '' : '$_rating',
      'message': _message.text,
      'email': _email.text,
    });
    if (!ok) throw Exception('Could not send. Check your connection and try again.');
    unawaited(Insights.track('feedback_sent'));
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Thanks! Your feedback was sent.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('How is CreatorDNA working for you?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final n = i + 1;
            return IconButton(
              key: Key('star_$n'),
              iconSize: 36,
              onPressed: () => setState(() => _rating = n),
              icon: Icon(n <= _rating ? Icons.star : Icons.star_border, color: Colors.amber),
            );
          }),
        ),
        TextField(
          key: const Key('feedback_message'),
          controller: _message,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'What would make this a must-have for you?'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email (optional, if you want a reply)'),
        ),
        const SizedBox(height: 12),
        BusyButton(key: const Key('send_feedback'), label: 'Send feedback', icon: Icons.send, onPressed: _send),
      ]),
    );
  }
}

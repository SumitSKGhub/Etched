import 'package:flutter/material.dart';

import '../../../wallet/presentation/utils/format.dart';
import '../../domain/entities/board_message.dart';

class MessageTile extends StatelessWidget {
  const MessageTile({super.key, required this.message});

  final BoardMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = message.timestamp.toLocal();
    final stamp =
        '${time.year}-${_two(time.month)}-${_two(time.day)} '
        '${_two(time.hour)}:${_two(time.minute)}';

    return ListTile(
      title: Text(message.text),
      subtitle: Text(
        '${shortAddress(message.author)} · $stamp',
        style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
      ),
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

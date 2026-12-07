class ChatMessage {
  ChatMessage({required this.fromUser, required this.text, DateTime? time}) : time = time ?? DateTime.now();
  final bool fromUser;
  final String text;
  final DateTime time;
}

class ConversationSummary {
  ConversationSummary({required this.id, required this.title});
  final String id;
  final String title;
}

/// Splits text on ``` fences so code can be shown in its own block.
class TextBlock {
  TextBlock(this.text, {this.isCode = false});
  final String text;
  final bool isCode;
}

List<TextBlock> parseBlocks(String input) {
  final out = <TextBlock>[];
  final parts = input.split('```');
  for (var i = 0; i < parts.length; i++) {
    var p = parts[i];
    final isCode = i.isOdd; // text between a pair of ``` fences
    if (isCode) {
      final nl = p.indexOf('\n');
      if (nl != -1 && !p.substring(0, nl).contains(' ')) p = p.substring(nl + 1); // drop language tag
      out.add(TextBlock(p.trim(), isCode: true));
    } else if (p.trim().isNotEmpty) {
      out.add(TextBlock(p.trim()));
    }
  }
  return out;
}

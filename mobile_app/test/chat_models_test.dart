import 'package:flutter_test/flutter_test.dart';
import 'package:nova_assistant/models/chat_models.dart';

void main() {
  test('splits text and fenced code', () {
    final b = parseBlocks('Hello\n```dart\nprint(1);\n```\nbye');
    expect(b.length, 3);
    expect(b[0].isCode, false);
    expect(b[1].isCode, true);
    expect(b[1].text, 'print(1);');
    expect(b[2].text, 'bye');
  });
  test('plain text is one block', () {
    expect(parseBlocks('just text').length, 1);
  });
}

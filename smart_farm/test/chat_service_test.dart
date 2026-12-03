import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/services/chat_service.dart';

void main() {
  test('ChatService online query test', () async {
    final chat = ChatService();
    final response = await chat.sendMessage('Hello, what should I spray for tomato blight?');
    expect(response.isNotEmpty, isTrue);
    expect(response.contains('Offline Mode'), isFalse);
  });
}

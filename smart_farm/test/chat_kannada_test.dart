import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/services/chat_service.dart';

void main() {
  test('ChatService Kannada test', () async {
    final chat = ChatService();
    final response = await chat.sendMessage('ಟೊಮೆಟೊ ಬೆಳೆಗೆ ಯಾವ ಗೊಬ್ಬರ ಮತ್ತು ಔಷಧಿ ಸಿಂಪಡಿಸಬೇಕು?');
    expect(response.isNotEmpty, isTrue);
    expect(response.contains('Offline Mode'), isFalse);
  });
}

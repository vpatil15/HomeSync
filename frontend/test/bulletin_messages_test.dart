import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/bulletin_board/models/bulletin_message.dart';
import 'package:homesync/features/bulletin_board/presentation/widgets/message_card.dart';

import 'fakes/fake_backend.dart';

void main() {
  final now = DateTime(2026, 11, 30, 15);

  test('day labels read like a chat app', () {
    expect(formatMessageDay(DateTime(2026, 11, 30, 9), now), 'Today');
    expect(formatMessageDay(DateTime(2026, 11, 29, 22), now), 'Yesterday');
    expect(formatMessageDay(DateTime(2026, 11, 26), now), 'Thursday');
    expect(formatMessageDay(DateTime(2026, 11, 20), now), 'Nov 20, 2026');
  });

  test('message times use a 12-hour clock', () {
    expect(formatMessageTime(DateTime(2026, 11, 30, 15, 5)), '3:05 PM');
    expect(formatMessageTime(DateTime(2026, 11, 30, 0, 30)), '12:30 AM');
    expect(formatMessageTime(null), 'Sending...');
  });

  testWidgets('my messages sit on the right in a colored bubble',
      (tester) async {
    final backend = FakeBackend();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MessageCard(
          message: BulletinMessage(
            id: 'm1',
            text: 'Hello house',
            authorId: 'me',
            authorName: 'Vaishnavi',
            createdAt: now,
          ),
          householdId: 'h1',
          repository: backend.services.bulletinBoard,
          isMine: true,
        ),
      ),
    ));

    final bubble = tester.getRect(find.text('Hello house'));
    expect(bubble.center.dx, greaterThan(400));
    // My own name is not shown above my bubble.
    expect(find.text('Vaishnavi'), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai/gemini_question_page.dart';

void main() {
  testWidgets('displays the question and generated Gemini answer', (
    tester,
  ) async {
    String? receivedQuestion;
    await tester.pumpWidget(
      MaterialApp(
        home: GeminiQuestionPage(
          generateAnswer: (question) async {
            receivedQuestion = question;
            return 'Pack comfortable clothes and your booking details.';
          },
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'What should I pack for a hotel stay?',
    );
    await tester.tap(find.text('Ask Gemini'));
    await tester.pumpAndSettle();

    expect(receivedQuestion, 'What should I pack for a hotel stay?');
    expect(find.text('Your question'), findsNWidgets(2));
    expect(find.text('Gemini answer'), findsOneWidget);
    expect(
      find.text('Pack comfortable clothes and your booking details.'),
      findsOneWidget,
    );
  });

  testWidgets('requires a question before calling Gemini', (tester) async {
    var generatedAnswer = false;
    await tester.pumpWidget(
      MaterialApp(
        home: GeminiQuestionPage(
          generateAnswer: (_) async {
            generatedAnswer = true;
            return 'This should not be shown.';
          },
        ),
      ),
    );

    await tester.tap(find.text('Ask Gemini'));
    await tester.pump();

    expect(find.text('Enter a question first.'), findsOneWidget);
    expect(generatedAnswer, isFalse);
  });
}

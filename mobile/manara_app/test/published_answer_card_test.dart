import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manara_app/screens/published_answer_card.dart';

void main() {
  testWidgets('expanding a published answer shows the full question and answer', (tester) async {
    const question = 'السلام عليكم ورحمة الله شيخنا، هذا سؤال طويل ومفصل يشرح المسألة كاملة دون اقتطاع أو إخفاء آخر الكلمات.';
    const answer = 'وعليكم السلام، هذا جواب الشيخ كاملًا مع تفاصيل الحكم حتى آخر الجملة.';
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: PublishedAnswerCard(item: {'question': question, 'answer': answer, 'topic_name': 'الفقه', 'published_number': 42}),
    ))));
    expect(find.text('السؤال كاملًا'), findsNothing);
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.text('السؤال كاملًا'), findsOneWidget);
    expect(find.byWidgetPredicate((widget) => widget is SelectableText && widget.data == question), findsOneWidget);
    expect(find.byWidgetPredicate((widget) => widget is SelectableText && widget.data == answer), findsOneWidget);
    expect(find.textContaining('42'), findsOneWidget);
  });
}

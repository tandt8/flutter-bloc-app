import 'package:flutter_bloc_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TaskBoardApp renders BLoC tasks and enterprise tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskBoardApp());
    await tester.pumpAndSettle();

    expect(find.text('Flutter BLoC Task Studio'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('task_input')),
      'Live code with Devin',
    );
    await tester.tap(find.byKey(const Key('add_task_button')));
    await tester.pumpAndSettle();
    expect(find.text('Live code with Devin'), findsOneWidget);

    // Switch to eKYC & Compliance tab and run eKYC + AML screening
    await tester.tap(find.text('eKYC & Compliance'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit_ekyc_button')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.textContaining('VERIFIED'), findsOneWidget);
    expect(find.textContaining('CLEAR'), findsOneWidget);
  });
}

import 'package:qaada/flutter_material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/widgets/staggered_list.dart';

void main() {
  testWidgets('StaggeredItem renders child and animations work',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaggeredItem(
            index: 0,
            child: Text('Test Item'),
          ),
        ),
      ),
    );

    expect(find.text('Test Item'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('StaggeredListView renders multiple items',
      (WidgetTester tester) async {
    final items = List.generate(3, (i) => Text('Item $i'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaggeredListView(items: items),
        ),
      ),
    );

    expect(find.text('Item 0'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('Item 2'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('StaggeredColumn renders children', (WidgetTester tester) async {
    final children = List.generate(3, (i) => Text('Column Item $i'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaggeredColumn(children: children),
        ),
      ),
    );

    expect(find.text('Column Item 0'), findsOneWidget);
    expect(find.text('Column Item 1'), findsOneWidget);
    expect(find.text('Column Item 2'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/widgets/app_header.dart';

void main() {
  testWidgets('IceScrollHeaderScaffold shows non-zero BackdropFilter on scroll',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: IceScrollHeaderScaffold(
          title: 'Prueba',
          body: ListView.builder(
            itemCount: 40,
            itemBuilder: (_, i) => SizedBox(height: 60, child: Text('Item $i')),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pumpAndSettle();

    final filterFinder = find.byType(BackdropFilter);
    expect(filterFinder, findsOneWidget);
    final size = tester.getSize(filterFinder);
    expect(size.width, greaterThan(0));
    expect(size.height, greaterThan(0));
  });
}

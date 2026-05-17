import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_app/main.dart';

void main() {
  testWidgets('App loads gallery screen', (WidgetTester tester) async {
    await tester.pumpWidget(const GalleryApp());
    expect(find.text('Simple Gallery'), findsOneWidget);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/main.dart';

void main() {
  testWidgets('Home screen renders Malayalam title and switches to English',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: KallanumPolicumApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('കള്ളനും പോലീസും'), findsOneWidget);
    expect(find.text('റൂം തുടങ്ങുക (ഹോസ്റ്റ്)'), findsOneWidget);
    expect(find.text('റൂമിൽ ചേരുക'), findsOneWidget);
    expect(find.text('CREATED BY SHIYAS'), findsOneWidget);

    await tester.tap(find.text('മലയാളം / EN'));
    await tester.pumpAndSettle();

    expect(find.text('Kallanum Policum'), findsOneWidget);
    expect(find.text('Create Room (Host)'), findsOneWidget);
    expect(find.text('Join Room'), findsOneWidget);
  });
}

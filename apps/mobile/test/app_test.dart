import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shikaze/app/app.dart';

void main() {
  testWidgets('ShiKaze home screen renders', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ShiKazeApp()),
    );
    // Skeleton shimmer is intentionally continuous; pump a frame instead of settling animations.
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('ShiKaze'), findsOneWidget);
    expect(find.text('Популярное'), findsOneWidget);
  });
}

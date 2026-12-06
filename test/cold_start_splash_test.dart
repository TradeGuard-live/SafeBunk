import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/widgets/cold_start_splash.dart';

void main() {
  setUp(() {
    ColdStartSplashTracker.resetForTesting();
  });

  testWidgets('plays splash once on cold start and skips when resumed from RAM',
      (tester) async {
    // 1. Cold start: splash animation should display first, then reveal child.
    await tester.pumpWidget(
      const MaterialApp(
        home: ColdStartSplashGate(
          child: Scaffold(body: Center(child: Text('Home Content'))),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    expect(ColdStartSplashTracker.shouldPlay, isFalse);

    // Mid-animation: overlay is still active (child is covered by AbsorbPointer)
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(AbsorbPointer), findsWidgets);

    // Settle past ~3.2s animation + fade-out
    await tester.pumpAndSettle();
    expect(find.text('Home Content'), findsOneWidget);

    // 2. Simulate OS lifecycle pause -> resume while app stays in RAM
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    // Child remains immediately visible without replaying splash
    expect(find.text('Home Content'), findsOneWidget);

    // 3. Simulate Activity recreated while process is still in RAM
    await tester.pumpWidget(
      const MaterialApp(
        home: ColdStartSplashGate(
          key: ValueKey('reopened-while-in-ram'),
          child: Scaffold(body: Center(child: Text('Home Content'))),
        ),
      ),
    );
    await tester.pump();
    // Should already be finished immediately (no splash overlay ColoredBox)
    expect(find.byWidgetPredicate(
      (w) => w is ColoredBox && w.color == const Color(0xFF07121B),
    ), findsNothing);
    expect(find.text('Home Content'), findsOneWidget);
  });
}

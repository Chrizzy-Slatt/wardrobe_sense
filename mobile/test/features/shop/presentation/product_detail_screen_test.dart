import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wardrobe_sense/features/shop/presentation/providers/shop_providers.dart';
import 'package:wardrobe_sense/features/shop/presentation/screens/product_detail_screen.dart';

import '../shop_test_fixtures.dart';

void main() {
  group('ProductDetailScreen Widget Tests', () {
    late FakeCatalogRepository fakeRepository;

    setUp(() {
      fakeRepository = FakeCatalogRepository();
    });

    Widget createTestWidget({String idOrSlug = 'prod-1'}) {
      return ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(fakeRepository),
        ],
        child: MaterialApp(
          home: ProductDetailScreen(idOrSlug: idOrSlug),
        ),
      );
    }

    testWidgets('renders product info, price, and size chips',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('STUDIO MINIMAL'), findsWidgets);
      expect(find.text('Cream Linen Overshirt'), findsOneWidget);
      expect(find.text('Rp 649.000'), findsWidgets);
      expect(find.text('SELECT SIZE'), findsOneWidget);

      // Sizing chips
      expect(find.text('S'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
      expect(find.text('L'), findsOneWidget);
    });

    testWidgets(
        'renders wardrobe compatibility card, breakdown scores, and paired closet items',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Compatibility Card
      expect(find.text('WARDROBE COMPATIBILITY'), findsOneWidget);
      expect(find.text('92% MATCH'), findsOneWidget);
      expect(
        find.textContaining('Seamlessly pairs with 4 items in your wardrobe'),
        findsOneWidget,
      );

      // Metrics
      expect(find.text('Color Harmony'), findsOneWidget);
      expect(find.text('Style Fit'), findsOneWidget);
      expect(find.text('Occasion'), findsOneWidget);
      expect(find.text('95%'), findsOneWidget); // Color Harmony score
      expect(find.text('90%'), findsOneWidget); // Style Fit score

      // Paired items closet rail
      expect(find.text('PAIRS SEAMLESSLY WITH YOUR CLOSET'), findsOneWidget);
      expect(find.text('Relaxed Fit Chinos'), findsOneWidget);
      expect(find.text('White Leather Sneakers'), findsOneWidget);
    });

    testWidgets('tapping Add to Bag shows SnackBar confirmation',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final addToBagButton = find.text('Add to Bag');
      expect(addToBagButton, findsOneWidget);

      await tester.tap(addToBagButton, warnIfMissed: false);
      await tester.pump();

      expect(
        find.textContaining('Added "Cream Linen Overshirt"'),
        findsOneWidget,
      );
    });
  });
}


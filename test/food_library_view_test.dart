import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/features/nutrition/views/food_library_view.dart';
import 'package:setcraft/features/nutrition/views/meal_portion_view.dart';
import 'package:setcraft/features/nutrition/views/saved_meal_editor_view.dart';
import 'package:setcraft/features/nutrition/models/food_catalog_page.dart';
import 'package:setcraft/features/nutrition/models/nutrition_diet_models.dart';
import 'nutrition_view_test.dart' as nutrition show app;

Widget app(Widget child, {String locale = 'en', double scale = 1}) =>
    RepaintBoundary(
        key: const ValueKey('food-window-capture'),
        child: nutrition.app(child, locale: locale, scale: scale));

Future<void> capture(WidgetTester tester, String path) =>
    tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('food-window-capture')))
          .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });

NutritionFoodItemModel food(int n, {String? name}) => NutritionFoodItemModel(
    id: 'food-$n',
    name: name ?? 'Food ${n.toString().padLeft(3, '0')}',
    category: n.isEven ? 'DAIRY' : 'VEGETABLE',
    servingSize: 100,
    servingUnit: 'g',
    caloriesPerServing: 120,
    proteinPerServing: n.isEven ? 20 : 2,
    carbsPerServing: 10,
    fatPerServing: 4,
    fiberPerServing: n.isEven ? 0 : 4);

void phone(WidgetTester tester, {double width = 390}) {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    for (final entry in {
      'Inter': 'assets/fonts/Inter.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf'
    }.entries) {
      await (FontLoader(entry.key)..addFont(rootBundle.load(entry.value)))
          .load();
    }
  });
  testWidgets('One Chicken card opens the exact preparation before logging',
      (tester) async {
    phone(tester);
    final chicken = NutritionFoodItemModel.fromJson({
      'id': 'roast',
      'name': 'Chicken breast — roasted',
      'familyName': 'Chicken',
      'variants': [
        {
          'id': 'roast',
          'name': 'Chicken breast — roasted',
          'caloriesPerServing': 165
        },
        {
          'id': 'stew',
          'name': 'Chicken breast — stewed',
          'caloriesPerServing': 151
        }
      ]
    });
    await tester.pumpWidget(
        app(FoodLibraryView(initialFoods: [chicken], onMealAdded: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Chicken'), findsOneWidget);
    expect(find.text('Chicken breast — stewed'), findsNothing);
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chicken breast — stewed'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<MealPortionView>(find.byType(MealPortionView)).food!.id,
        'stew');
  });

  testWidgets('Library paginates and category filters reset to page one',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(app(FoodLibraryView(
        initialFoods: List.generate(60, food), onMealAdded: () {})));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Everyday food.\nMade simple.'), findsNothing);
    expect(find.text('24 foods per page'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byKey(const ValueKey('food-source-filter')), findsNothing);
    expect(find.byKey(const ValueKey('food-category-filter')), findsNothing);
    await capture(tester, 'build/food-library-preview.png');
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('food-page-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 / 3').last);
    await tester.pumpAndSettle();
    expect(find.text('Food 048'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Preferences'), findsNothing);
    await capture(tester, 'build/food-filter-sheet-preview.png');
    await tester.ensureVisible(find.text('Dairy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dairy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('30 foods'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Successful save returns to nutrition and refreshes once',
      (tester) async {
    phone(tester);
    var refreshes = 0;
    await tester.pumpWidget(app(Scaffold(
        body: Builder(
            builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(CupertinoPageRoute(
                    builder: (_) => FoodLibraryView(
                        initialFoods: [food(0)],
                        onMealAdded: () => refreshes++,
                        saveMeal: (_) async => true))),
                child: const Text('Open library'))))));
    await tester.tap(find.text('Open library'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Food 000'));
    await tester.tap(find.text('Food 000'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log meal'));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(find.text('Open library'), findsOneWidget);
    expect(find.byType(MealPortionView), findsNothing);
    expect(find.byType(FoodLibraryView), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Custom form opens while catalogue request is still pending',
      (tester) async {
    phone(tester);
    final pending = Completer<FoodCatalogPage>();
    await tester.pumpWidget(app(FoodLibraryView(
        onMealAdded: () {},
        pageLoader: (_, __, ___, ____, _____, ______) => pending.future)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('new-food-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Create food'), findsNothing);
    expect(find.text('Create meal'), findsNothing);
    await capture(tester, 'build/new-food-choices-preview.png');
    await tester.tap(find.text('Enter nutrition'));
    for (var frame = 0;
        frame < 12 && find.byType(MealPortionView).evaluate().isEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MealPortionView), findsOneWidget);
    expect(find.text('Food or meal name'), findsOneWidget);
    expect(find.text('Log meal'), findsOneWidget);
    await capture(tester, 'build/quick-entry-preview.png');
    pending.complete(
        const FoodCatalogPage(foods: [], page: 1, total: 0, totalPages: 0));
    await tester.pumpAndSettle();
    final error = tester.takeException();
    if (error is FlutterError) {
      for (final diagnostic in error.diagnostics) {
        debugPrint(diagnostic.toStringDeep());
      }
    }
    expect(error, isNull);
  });
  testWidgets('Combine foods opens the meal builder without logging on cancel',
      (tester) async {
    phone(tester);
    var logged = 0;
    await tester.pumpWidget(app(
        FoodLibraryView(initialFoods: [food(0)], onMealAdded: () => logged++)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-food-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Combine foods'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedMealEditorView), findsOneWidget);
    expect(find.text('New meal'), findsOneWidget);
    expect(find.text('Add food'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Food 000'), findsOneWidget);
    expect(logged, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Old search response cannot replace a newer search',
      (tester) async {
    phone(tester);
    final old = Completer<FoodCatalogPage>(),
        fresh = Completer<FoodCatalogPage>();
    await tester.pumpWidget(app(FoodLibraryView(
        onMealAdded: () {},
        pageLoader: (_, query, ___, ____, _____, ______) {
          if (query == 'old') return old.future;
          if (query == 'new') return fresh.future;
          return Future.value(const FoodCatalogPage(
              foods: [], page: 1, total: 0, totalPages: 0));
        })));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'old');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(find.byType(TextField), 'new');
    await tester.pump(const Duration(milliseconds: 350));
    fresh.complete(FoodCatalogPage(
        foods: [food(1, name: 'New result')],
        page: 1,
        total: 1,
        totalPages: 1));
    await tester.pumpAndSettle();
    old.complete(FoodCatalogPage(
        foods: [food(0, name: 'Old result')],
        page: 1,
        total: 1,
        totalPages: 1));
    await tester.pumpAndSettle();
    expect(find.text('New result'), findsOneWidget);
    expect(find.text('Old result'), findsNothing);
  });
  testWidgets('Narrow library handles larger text', (tester) async {
    phone(tester, width: 320);
    await tester.pumpWidget(app(
        FoodLibraryView(initialFoods: [
          food(0,
              name: 'Greek yoghurt, plain, whole milk, traditional preparation')
        ], onMealAdded: () {}),
        locale: 'de',
        scale: 1.6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capture(tester, 'build/food-library-small-preview.png');
    await tester.tap(find.byKey(const ValueKey('food-filters')));
    await tester.pumpAndSettle();
    await capture(tester, 'build/food-filters-large-preview.png');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('food-search')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Grams save the correct multiplier and disable duplicate submits',
      (tester) async {
    phone(tester);
    Map<String, dynamic>? payload;
    var calls = 0;
    final saved = Completer<bool>();
    await tester.pumpWidget(app(MealPortionView(
        food: food(0),
        saveMeal: (value) {
          payload = value;
          calls++;
          return saved.future;
        })));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '150');
    await tester.pump();
    await tester.tap(find.text('Log meal'));
    await tester.pump();
    expect(payload!['servings'], 1.5);
    expect(calls, 1);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    saved.complete(false);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Could not save. Your entry is still here. Try again.'), 150,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first);
    expect(find.text('Could not save. Your entry is still here. Try again.'),
        findsOneWidget);
    expect((tester.widget<TextField>(find.byType(TextField))).controller!.text,
        '150');
  });
  testWidgets('Custom form keeps inputs through keyboard and scrolling',
      (tester) async {
    phone(tester, width: 360);
    await tester.pumpWidget(app(const MealPortionView(), scale: 1.3));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'My oats');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await capture(tester, 'build/custom-meal-small-preview.png');
    final error = tester.takeException();
    if (error is FlutterError) {
      for (final diagnostic in error.diagnostics) {
        debugPrint(diagnostic.toStringDeep());
      }
    }
    expect(error, isNull);
  });
}

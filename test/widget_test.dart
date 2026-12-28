import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import 'package:custom_trackball/main.dart';

void main() {
  final Finder tooltip =
      find.byKey(const ValueKey<String>('trackball-tooltip'));

  Future<Rect> tapChart(WidgetTester tester, double xFactor) async {
    final Rect chart = tester.getRect(find.byType(SfCartesianChart));
    await tester.tapAt(
      Offset(chart.left + chart.width * xFactor, chart.center.dy),
    );
    // Lets the gesture recognizer timers finish.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    return tester.getRect(tooltip);
  }

  testWidgets('Tooltip straddles the chart edge, also at the edges',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(tooltip, findsNothing);

    final Rect chart = tester.getRect(find.byType(SfCartesianChart));
    for (final double xFactor in <double>[0.15, 0.5, 0.95]) {
      final Rect rect = await tapChart(tester, xFactor);
      expect(rect.top, lessThan(chart.top));
      expect(rect.bottom, greaterThan(chart.top));
      expect((rect.center.dy - chart.top).abs(), lessThanOrEqualTo(1));
      expect(rect.left, greaterThanOrEqualTo(chart.left));
      expect(rect.right, lessThanOrEqualTo(chart.right));
    }
    expect(
        tester.getSize(find.byKey(
          const ValueKey<String>('trackball-tooltip-pointer'),
        )),
        const Size(28, 10));
  });

  testWidgets('Tooltip shows selected quarter values and chart background',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final SfCartesianChart chart =
        tester.widget<SfCartesianChart>(find.byType(SfCartesianChart));
    expect(chart.primaryXAxis.plotOffsetEnd, 50);
    expect(chart.backgroundColor, const Color(0xFFEDF3FC));
    expect(chart.plotAreaBackgroundColor, const Color(0xFFEDF3FC));
    expect(chart.trackballBehavior?.lineColor, const Color(0xFFE4ECF5));
    expect(chart.trackballBehavior?.lineWidth, 56);
    expect(
      chart.trackballBehavior?.markerSettings?.markerVisibility,
      TrackballVisibilityMode.hidden,
    );

    await tapChart(tester, 0.15);
    final SfCartesianChart chartAfterTrackballActivation =
        tester.widget<SfCartesianChart>(find.byType(SfCartesianChart));
    expect(
      chartAfterTrackballActivation
          .trackballBehavior?.markerSettings?.markerVisibility,
      TrackballVisibilityMode.hidden,
    );

    Finder tooltipText(String text) =>
        find.descendant(of: tooltip, matching: find.text(text));
    final Material tooltipMaterial = tester.widget<Material>(tooltip);
    expect(tooltipMaterial.color, const Color(0xFFE4ECF5));
    expect(tooltipMaterial.borderRadius, BorderRadius.circular(14));
    expect(tooltipText('Date'), findsOneWidget);
    expect(tooltipText('Q1 \u201925'), findsOneWidget);
    expect(tooltipText('Estimated'), findsOneWidget);
    expect(tooltipText('\$1.20'), findsOneWidget);
    expect(tooltipText('Actual'), findsOneWidget);
    expect(tooltipText('\$1.32'), findsOneWidget);
    expect(tooltipText('Difference'), findsOneWidget);
    expect(tooltipText('10.00% \u25B2'), findsOneWidget);
    final Text differenceText =
        tester.widget<Text>(tooltipText('10.00% \u25B2'));
    expect(differenceText.style?.color, const Color(0xFF16815F));
    expect(differenceText.style?.fontWeight, FontWeight.w700);

    await tapChart(tester, 0.30);
    expect(tooltipText('Q2 \u201925'), findsOneWidget);
    expect(tooltipText('\$1.35'), findsOneWidget);
    expect(tooltipText('\$1.28'), findsOneWidget);
    expect(tooltipText('5.19% \u25BC'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:syncfusion_flutter_charts/charts.dart';

import 'trackball_tooltip_above_chart.dart';

const Color _tooltipBackgroundColor = Color(0xFFE4ECF5);

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const CustomizedTrackball(),
    );
  }
}

class CustomizedTrackball extends StatefulWidget {
  const CustomizedTrackball({super.key});

  @override
  State<CustomizedTrackball> createState() => _CustomizedTrackballState();
}

class _CustomizedTrackballState extends State<CustomizedTrackball> {
  // Sample data. A quarter without an actual value is an upcoming one.
  final List<QuarterEarning> _earnings = const <QuarterEarning>[
    QuarterEarning('Q1 25', 1.20, 1.32),
    QuarterEarning('Q2 25', 1.35, 1.28),
    QuarterEarning('Q3 25', 1.42, 1.55),
    QuarterEarning('Q4 25', 1.60, 1.71),
    QuarterEarning('Q1 26', 1.66, 1.58),
    QuarterEarning('Q2 26', 1.74, null),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: TrackballTooltipAboveChart(
                lineColor: _tooltipBackgroundColor,
                lineWidth: 56,
                tooltipColor: _tooltipBackgroundColor,
                tooltipBandHeight: 60,
                tooltipBuilder: (BuildContext context, int index) =>
                    _EarningTooltip(earning: _earnings[index]),
                chartBuilder:
                    (BuildContext context, TrackballBehavior behavior) =>
                        _buildChart(behavior),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(TrackballBehavior behavior) {
    return SfCartesianChart(
      // Keep the plot area aligned with the chart widget's top edge.
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      backgroundColor: const Color(0xFFEDF3FC),
      plotAreaBackgroundColor: const Color(0xFFEDF3FC),
      plotAreaBorderWidth: 0,
      trackballBehavior: behavior,
      legend: const Legend(isVisible: true, position: LegendPosition.bottom),
      primaryXAxis: const CategoryAxis(
        plotOffsetEnd: 50,
        plotOffsetStart: 30,
        majorGridLines: MajorGridLines(width: 0),
      ),
      primaryYAxis: NumericAxis(
        minimum: 1,
        maximum: 2,
        interval: 0.25,
        numberFormat: NumberFormat.currency(symbol: r'$'),
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        plotOffsetEnd: 20,
      ),
      series: <CartesianSeries<QuarterEarning, String>>[
        // Every quarter has an estimate, so this series comes first and the
        // trackball always finds a point.
        ScatterSeries<QuarterEarning, String>(
          name: 'Estimate',
          dataSource: _earnings,
          xValueMapper: (QuarterEarning data, int index) => data.quarter,
          yValueMapper: (QuarterEarning data, int index) => data.estimate,
          color: Colors.white,
          borderColor: Colors.blueGrey,
          borderWidth: 2,
          markerSettings: const MarkerSettings(width: 16, height: 16),
        ),
        ScatterSeries<QuarterEarning, String>(
          name: 'Actual',
          dataSource: _earnings,
          xValueMapper: (QuarterEarning data, int index) => data.quarter,
          yValueMapper: (QuarterEarning data, int index) => data.actual,
          color: Colors.blue,
          markerSettings: const MarkerSettings(width: 16, height: 16),
        ),
      ],
    );
  }
}

/// Tooltip content. This is a regular widget, so any design can be used here.
class _EarningTooltip extends StatelessWidget {
  const _EarningTooltip({required this.earning});

  final QuarterEarning earning;

  @override
  Widget build(BuildContext context) {
    final double? actual = earning.actual;
    final double? difference = actual == null || earning.estimate == 0
        ? null
        : (actual - earning.estimate) / earning.estimate * 100;
    return SizedBox(
      width: 228,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _row('Date', _formatQuarter(earning.quarter)),
            _row('Estimated', _format(earning.estimate)),
            _row('Actual', actual == null ? '--' : _format(actual)),
            _row(
              'Difference',
              difference == null
                  ? '--'
                  : '${difference.abs().toStringAsFixed(2)}% '
                      '${difference > 0 ? '\u25B2' : difference < 0 ? '\u25BC' : '\u2014'}',
              valueColor: difference == null || difference == 0
                  ? const Color(0xFF1F252B)
                  : difference > 0
                      ? const Color(0xFF16815F)
                      : const Color(0xFFB54747),
              emphasizeValue: true,
            ),
          ],
        ),
      ),
    );
  }

  String _formatQuarter(String quarter) => quarter.replaceFirst(' ', ' \u2019');

  String _format(double value) => '\$${value.toStringAsFixed(2)}';

  Widget _row(
    String label,
    String value, {
    Color valueColor = const Color(0xFF1F252B),
    bool emphasizeValue = false,
  }) {
    const TextStyle labelStyle = TextStyle(
      color: Color(0xFF1F252B),
      fontSize: 18,
      height: 1.15,
    );
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: labelStyle.copyWith(
            color: valueColor,
            fontWeight: emphasizeValue ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class QuarterEarning {
  const QuarterEarning(this.quarter, this.estimate, this.actual);

  final String quarter;
  final double estimate;
  final double? actual;
}

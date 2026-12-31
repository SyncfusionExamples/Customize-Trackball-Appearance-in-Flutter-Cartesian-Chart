import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:syncfusion_flutter_charts/charts.dart';

import 'quarter_earning.dart';
import 'selectable_scatter_series.dart';
import 'trackball_tooltip_above_chart.dart';

const Color _tooltipBackgroundColor = Color(0xFFE4ECF5);
const Color _beatColor = Color(0xFF568C75);
const Color _missedColor = Color(0xFFB5525C);
const Color _neutralColor = Color(0xFF7B8794);
const Color _estimateColor = Color(0xFF60676D);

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
  final ValueNotifier<int?> _selectedIndex = ValueNotifier<int?>(null);
  CategoryAxisController? _xAxisController;
  final List<QuarterEarning> _earnings = <QuarterEarning>[
    QuarterEarning(
      quarter: 'Q1 25',
      announcementDate: DateTime(2025, 1, 30),
      estimate: 1.20,
      actual: 1.32,
    ),
    QuarterEarning(
      quarter: 'Q2 25',
      announcementDate: DateTime(2025, 4, 30),
      estimate: 1.35,
      actual: 1.28,
    ),
    QuarterEarning(
      quarter: 'Q3 25',
      announcementDate: DateTime(2025, 7, 31),
      estimate: 1.42,
      actual: 1.55,
    ),
    QuarterEarning(
      quarter: 'Q4 25',
      announcementDate: DateTime(2025, 10, 30),
      estimate: 1.60,
      actual: 1.71,
    ),
    QuarterEarning(
      quarter: 'Q1 26',
      announcementDate: DateTime(2026, 1, 29),
      estimate: 1.66,
      actual: 1.58,
    ),
    QuarterEarning(
      quarter: 'Q2 26',
      announcementDate: DateTime(2026, 4, 30),
      estimate: 1.74,
      actual: null,
    ),
  ];

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: TrackballTooltipAboveChart(
                      lineColor: _tooltipBackgroundColor,
                      lineWidth: 56,
                      tooltipColor: _tooltipBackgroundColor,
                      tooltipBandHeight: 60,
                      onSelectionChanged: _handleSelectionChanged,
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
          ),
        ),
      ),
    );
  }

  Widget _buildChart(TrackballBehavior behavior) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SfCartesianChart(
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 46),
              backgroundColor: const Color(0xFFEDF3FC),
              plotAreaBackgroundColor: const Color(0xFFEDF3FC),
              plotAreaBorderWidth: 0,
              trackballBehavior: behavior,
              primaryXAxis: CategoryAxis(
                plotOffsetEnd: 50,
                plotOffsetStart: 30,
                majorGridLines: const MajorGridLines(width: 0),
                axisLabelFormatter: _formatAxisLabel,
                onRendererCreated: (CategoryAxisController controller) {
                  _xAxisController = controller;
                },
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
                SelectableScatterSeries<QuarterEarning, String>(
                  name: 'Estimate',
                  dataSource: _earnings,
                  xValueMapper: (QuarterEarning data, int index) =>
                      data.quarter,
                  yValueMapper: (QuarterEarning data, int index) =>
                      data.estimate,
                  selectionListenable: _selectedIndex,
                  color: Colors.transparent,
                  borderColor: _estimateColor,
                  borderWidth: 2,
                  markerSettings: const MarkerSettings(width: 16, height: 16),
                ),
                SelectableScatterSeries<QuarterEarning, String>(
                  name: 'Actual',
                  dataSource: _earnings,
                  xValueMapper: (QuarterEarning data, int index) =>
                      data.quarter,
                  yValueMapper: (QuarterEarning data, int index) => data.actual,
                  pointColorMapper: (QuarterEarning data, int index) =>
                      _markerColor(data.result),
                  selectionListenable: _selectedIndex,
                  markerSettings: const MarkerSettings(width: 16, height: 16),
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: IgnorePointer(child: _EarningLegend()),
        ),
      ],
    );
  }

  Color _markerColor(EarningResult result) {
    switch (result) {
      case EarningResult.beat:
        return _beatColor;
      case EarningResult.missed:
        return _missedColor;
      case EarningResult.met:
      case EarningResult.unknown:
        return _neutralColor;
    }
  }

  void _handleSelectionChanged(int? selectedIndex) {
    if (_selectedIndex.value == selectedIndex) {
      return;
    }
    _selectedIndex.value = selectedIndex;
    _xAxisController?.axis.axisLabelFormatter =
        (AxisLabelRenderDetails details) => _formatAxisLabel(details);
  }

  ChartAxisLabel _formatAxisLabel(AxisLabelRenderDetails details) {
    final int? selectedIndex = _selectedIndex.value;
    final TextStyle style = selectedIndex == null
        ? details.textStyle
        : details.value.round() == selectedIndex
            ? details.textStyle.copyWith(fontWeight: FontWeight.w600)
            : details.textStyle.copyWith(color: const Color(0xFFA3ABB5));
    return ChartAxisLabel(details.text, style);
  }
}

class _EarningLegend extends StatelessWidget {
  const _EarningLegend();

  static const double _markerSize = 14;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 4,
      children: <Widget>[
        _item(
          'Actual',
          SizedBox(
            width: _markerSize * 1.65 + 3,
            height: _markerSize + 3,
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: 1.5,
                  child: _marker(
                    key: const ValueKey<String>('legend-actual-missed'),
                    color: _missedColor,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: _marker(
                    key: const ValueKey<String>('legend-actual-beat'),
                    color: _beatColor,
                    borderColor: const Color(0xFFEDF3FC),
                    size: _markerSize + 3,
                  ),
                ),
              ],
            ),
          ),
        ),
        _item(
          'Estimated',
          _marker(borderColor: _estimateColor),
        ),
      ],
    );
  }

  Widget _item(String label, Widget marker) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        marker,
      ],
    );
  }

  Widget _marker({
    Key? key,
    Color? color,
    Color? borderColor,
    double size = _markerSize,
  }) {
    return Container(
      key: key,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor, width: 1.5),
      ),
    );
  }
}

/// Tooltip content. This is a regular widget, so any design can be used here.
class _EarningTooltip extends StatelessWidget {
  const _EarningTooltip({required this.earning});

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');

  final QuarterEarning earning;

  @override
  Widget build(BuildContext context) {
    final double? actual = earning.actual;
    final double? difference = earning.differencePercent;
    return SizedBox(
      width: 248,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _row('Date', _dateFormat.format(earning.announcementDate)),
            _row(
              'Estimated',
              earning.estimate == null ? '--' : _format(earning.estimate!),
            ),
            _row('Actual', actual == null ? 'TBA' : _format(actual)),
            _row(
              'Difference',
              difference == null
                  ? '--'
                  : '${difference.abs().toStringAsFixed(2)}% '
                      '${difference > 0 ? '\u25B2' : difference < 0 ? '\u25BC' : '\u2014'}',
              valueColor: difference == null || difference == 0
                  ? const Color(0xFF1F252B)
                  : difference > 0
                      ? _beatColor
                      : _missedColor,
              emphasizeValue: true,
            ),
          ],
        ),
      ),
    );
  }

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
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle.copyWith(
              color: valueColor,
              fontWeight: emphasizeValue ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}

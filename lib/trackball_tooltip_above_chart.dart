import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:syncfusion_flutter_core/core.dart' as sf_core;
import 'package:syncfusion_flutter_core/theme.dart';

import 'selectable_scatter_series.dart';

/// The selected data point index, and its x position relative to the left edge
/// of [TrackballTooltipAboveChart].
typedef TrackballSelection = ({int pointIndex, double anchorX});

/// Shows the trackball tooltip straddling the chart's top edge.
class TrackballTooltipAboveChart extends StatefulWidget {
  const TrackballTooltipAboveChart({
    super.key,
    required this.chartBuilder,
    required this.tooltipBuilder,
    this.onSelectionChanged,
    this.tooltipColor = const Color(0xFF1F2937),
    this.tooltipBandHeight = 96,
    this.lineColor,
    this.lineWidth = 20,
  });

  /// Builds the chart. Assign the given behavior to
  /// [SfCartesianChart.trackballBehavior].
  final Widget Function(BuildContext context, TrackballBehavior behavior)
      chartBuilder;

  /// Builds the tooltip content for the selected data point index.
  final Widget Function(BuildContext context, int pointIndex) tooltipBuilder;
  final ValueChanged<int?>? onSelectionChanged;

  final Color tooltipColor;

  /// Space reserved above the chart and used as the tooltip's vertical anchor.
  /// It is kept while the tooltip is hidden, so the chart does not jump.
  final double tooltipBandHeight;

  final Color? lineColor;
  final double lineWidth;

  @override
  State<TrackballTooltipAboveChart> createState() =>
      _TrackballTooltipAboveChartState();
}

class _TrackballTooltipAboveChartState
    extends State<TrackballTooltipAboveChart> {
  final GlobalKey _hostKey = GlobalKey();
  final ValueNotifier<TrackballSelection?> _selection =
      ValueNotifier<TrackballSelection?>(null);
  late TrackballBehavior _behavior;
  double? _lastWidth;

  @override
  void initState() {
    super.initState();
    _behavior = _createBehavior();
  }

  @override
  void didUpdateWidget(TrackballTooltipAboveChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lineColor != widget.lineColor ||
        oldWidget.lineWidth != widget.lineWidth) {
      _behavior = _createBehavior();
      _onPointChanged(null, null);
    }
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  TrackballBehavior _createBehavior() {
    return _ExternalTooltipTrackballBehavior(
      onPointChanged: _onPointChanged,
      lineColor: widget.lineColor,
      lineWidth: widget.lineWidth,
    );
  }

  void _onPointChanged(int? pointIndex, Offset? globalPosition) {
    if (!mounted) {
      return;
    }

    TrackballSelection? selection;
    final RenderBox? host =
        _hostKey.currentContext?.findRenderObject() as RenderBox?;
    if (pointIndex != null && globalPosition != null && host != null) {
      selection = (
        pointIndex: pointIndex,
        anchorX: host.globalToLocal(globalPosition).dx,
      );
    }

    // The chart can hide the trackball while a frame is being built. Widgets
    // must not be marked dirty at that time, so update after the frame.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _updateSelection(selection);
        }
      });
    } else {
      _updateSelection(selection);
    }
  }

  void _updateSelection(TrackballSelection? selection) {
    final int? previousIndex = _selection.value?.pointIndex;
    _selection.value = selection;
    final int? selectedIndex = selection?.pointIndex;
    if (previousIndex != selectedIndex) {
      widget.onSelectionChanged?.call(selectedIndex);
    }
  }

  /// Point positions are no longer valid after a resize or rotation.
  void _hideOnResize(double width) {
    if (_lastWidth != null && _lastWidth != width) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _behavior.hide();
        }
      });
    }
    _lastWidth = width;
  }

  @override
  Widget build(BuildContext context) {
    // Lets the band grow with the system font size.
    final double bandHeight =
        MediaQuery.textScalerOf(context).scale(widget.tooltipBandHeight);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _hideOnResize(constraints.maxWidth);
        return SizedBox.expand(
          child: Stack(
            key: _hostKey,
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                top: bandHeight,
                child: widget.chartBuilder(context, _behavior),
              ),
              ValueListenableBuilder<TrackballSelection?>(
                valueListenable: _selection,
                builder: (BuildContext context, TrackballSelection? selection,
                    Widget? child) {
                  if (selection == null) {
                    return const SizedBox.shrink();
                  }
                  return Positioned.fill(
                    child: IgnorePointer(
                      child: _TooltipBand(
                        anchorX: selection.anchorX,
                        boundaryY: bandHeight,
                        color: widget.tooltipColor,
                        child: widget.tooltipBuilder(
                          context,
                          selection.pointIndex,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Keeps the built-in gestures, point lookup, and trackball line while using
/// series-styled scatter markers above the line.
class _ExternalTooltipTrackballBehavior extends TrackballBehavior {
  _ExternalTooltipTrackballBehavior({
    required this.onPointChanged,
    super.lineColor,
    super.lineWidth,
  }) : super(
          enable: true,
          activationMode: ActivationMode.singleTap,
          tooltipDisplayMode: TrackballDisplayMode.groupAllPoints,
          // The built-in tooltip is always kept inside the plot area, so it is
          // disabled here and drawn by _TooltipBand.
          tooltipSettings: const InteractiveTooltip(enable: false),
          // Scatter markers are redrawn after the line with their series style.
          markerSettings: const TrackballMarkerSettings(
            markerVisibility: TrackballVisibilityMode.hidden,
          ),
          // Keeps the tooltip visible after the finger is lifted.
          shouldAlwaysShow: true,
        );

  final void Function(int? pointIndex, Offset? globalPosition) onPointChanged;
  final Set<SelectableScatterSeriesRenderer<dynamic, dynamic>>
      _selectedSeriesRenderers =
      <SelectableScatterSeriesRenderer<dynamic, dynamic>>{};

  @override
  void onPaint(
    PaintingContext context,
    Offset offset,
    SfChartThemeData chartThemeData,
    dynamic themeData,
  ) {
    super.onPaint(context, offset, chartThemeData, themeData);
    _drawSelectedScatterMarkers(context.canvas);
  }

  void _drawSelectedScatterMarkers(Canvas canvas) {
    for (final point in chartPointInfo) {
      final Object? seriesObject = point.series;
      if (seriesObject is! ScatterSeriesRenderer<dynamic, dynamic>) {
        continue;
      }

      final MarkerSettings markerSettings = seriesObject.markerSettings;
      final sf_core.ShapeMarkerType? shape =
          _shapeMarkerType(markerSettings.shape);
      final double? x = point.xPosition;
      final double? y = point.yPosition;
      final Color? color = point.color;
      if (shape == null ||
          x == null ||
          y == null ||
          color == null ||
          !x.isFinite ||
          !y.isFinite) {
        continue;
      }

      final Rect bounds = Rect.fromCenter(
        center: Offset(x, y),
        width: markerSettings.width,
        height: markerSettings.height,
      );
      final Paint fillPaint = Paint()
        ..isAntiAlias = true
        ..color = color
        ..style = PaintingStyle.fill;
      final Paint borderPaint = Paint()
        ..isAntiAlias = true
        ..color = seriesObject.borderColor
        ..strokeWidth = seriesObject.borderWidth
        ..style = PaintingStyle.stroke;

      sf_core.paint(
        canvas: canvas,
        rect: bounds,
        shapeType: shape,
        paint: fillPaint,
        borderPaint: borderPaint,
      );
    }
  }

  sf_core.ShapeMarkerType? _shapeMarkerType(sf_core.DataMarkerType type) {
    switch (type) {
      case sf_core.DataMarkerType.circle:
        return sf_core.ShapeMarkerType.circle;
      case sf_core.DataMarkerType.rectangle:
        return sf_core.ShapeMarkerType.rectangle;
      case sf_core.DataMarkerType.pentagon:
        return sf_core.ShapeMarkerType.pentagon;
      case sf_core.DataMarkerType.verticalLine:
        return sf_core.ShapeMarkerType.verticalLine;
      case sf_core.DataMarkerType.horizontalLine:
        return sf_core.ShapeMarkerType.horizontalLine;
      case sf_core.DataMarkerType.diamond:
        return sf_core.ShapeMarkerType.diamond;
      case sf_core.DataMarkerType.triangle:
        return sf_core.ShapeMarkerType.triangle;
      case sf_core.DataMarkerType.invertedTriangle:
        return sf_core.ShapeMarkerType.invertedTriangle;
      case sf_core.DataMarkerType.image:
      case sf_core.DataMarkerType.none:
        return null;
    }
  }

  // Every touch, drag and hover of the built-in trackball goes through show().
  @override
  void show(dynamic x, double y, [String coordinateUnit = 'point']) {
    super.show(x, y, coordinateUnit);
    final RenderBox? plotArea = parentBox;
    if (plotArea == null || chartPointInfo.isEmpty) {
      _clearSelectedSeries();
      onPointChanged(null, null);
      return;
    }

    final point = chartPointInfo.first;
    final Set<SelectableScatterSeriesRenderer<dynamic, dynamic>>
        selectedSeriesRenderers =
        <SelectableScatterSeriesRenderer<dynamic, dynamic>>{};
    for (final pointInfo in chartPointInfo) {
      final Object? series = pointInfo.series;
      if (series is SelectableScatterSeriesRenderer<dynamic, dynamic>) {
        series.updateSelection(point.dataPointIndex, 0.3);
        selectedSeriesRenderers.add(series);
      }
    }
    for (final SelectableScatterSeriesRenderer<dynamic, dynamic> series
        in _selectedSeriesRenderers) {
      if (!selectedSeriesRenderers.contains(series)) {
        series.updateSelection(null, 0.3);
      }
    }
    _selectedSeriesRenderers
      ..clear()
      ..addAll(selectedSeriesRenderers);
    onPointChanged(
      point.dataPointIndex,
      plotArea.localToGlobal(Offset(point.xPosition!, 0)),
    );
  }

  @override
  void hide() {
    super.hide();
    _clearSelectedSeries();
    onPointChanged(null, null);
  }

  void _clearSelectedSeries() {
    for (final SelectableScatterSeriesRenderer<dynamic, dynamic> series
        in _selectedSeriesRenderers) {
      series.updateSelection(null, 0.3);
    }
    _selectedSeriesRenderers.clear();
  }
}

class _TooltipBand extends StatelessWidget {
  const _TooltipBand({
    required this.anchorX,
    required this.boundaryY,
    required this.color,
    required this.child,
  });

  static const double _edgePadding = 16;
  static const double _radius = 14;
  static const Size _pointerSize = Size(28, 10);
  static const String _bodyId = 'body';
  static const String _pointerId = 'pointer';

  final double anchorX;
  final double boundaryY;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget body = Material(
      key: const ValueKey<String>('trackball-tooltip'),
      color: color,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      borderRadius: BorderRadius.circular(_radius),
      child: child,
    );

    return CustomMultiChildLayout(
      delegate: _TooltipLayoutDelegate(
        anchorX: anchorX,
        boundaryY: boundaryY,
        edgePadding: _edgePadding,
        radius: _radius,
        pointerSize: _pointerSize,
      ),
      children: <Widget>[
        LayoutId(
          id: _bodyId,
          child: body,
        ),
        LayoutId(
          id: _pointerId,
          child: CustomPaint(
            key: const ValueKey<String>('trackball-tooltip-pointer'),
            size: _pointerSize,
            painter: _PointerPainter(color),
          ),
        ),
      ],
    );
  }
}

class _TooltipLayoutDelegate extends MultiChildLayoutDelegate {
  _TooltipLayoutDelegate({
    required this.anchorX,
    required this.boundaryY,
    required this.edgePadding,
    required this.radius,
    required this.pointerSize,
  });

  final double anchorX;
  final double boundaryY;
  final double edgePadding;
  final double radius;
  final Size pointerSize;

  @override
  void performLayout(Size size) {
    final Size bodySize = layoutChild(
      _TooltipBand._bodyId,
      BoxConstraints(maxWidth: size.width - edgePadding * 2),
    );
    final double maxLeft = size.width - edgePadding - bodySize.width;
    final double bodyLeft = maxLeft <= edgePadding
        ? edgePadding
        : (anchorX - bodySize.width / 2).clamp(edgePadding, maxLeft);

    final double bodyTop = boundaryY - bodySize.height / 2;
    positionChild(_TooltipBand._bodyId, Offset(bodyLeft, bodyTop));

    final Size actualPointerSize = layoutChild(
      _TooltipBand._pointerId,
      BoxConstraints.tight(pointerSize),
    );
    final double inset = edgePadding + radius + actualPointerSize.width / 2;
    final double pointerX = size.width > inset * 2
        ? anchorX.clamp(inset, size.width - inset)
        : size.width / 2;
    positionChild(
      _TooltipBand._pointerId,
      Offset(
        pointerX - actualPointerSize.width / 2,
        bodyTop + bodySize.height - actualPointerSize.height / 2,
      ),
    );
  }

  @override
  bool shouldRelayout(_TooltipLayoutDelegate oldDelegate) =>
      oldDelegate.anchorX != anchorX ||
      oldDelegate.boundaryY != boundaryY ||
      oldDelegate.edgePadding != edgePadding ||
      oldDelegate.radius != radius ||
      oldDelegate.pointerSize != pointerSize;
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => oldDelegate.color != color;
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// A scatter series that fades every point except the selected one.
class SelectableScatterSeries<T, D> extends ScatterSeries<T, D> {
  const SelectableScatterSeries({
    super.key,
    required super.dataSource,
    required super.xValueMapper,
    required super.yValueMapper,
    required this.selectionListenable,
    this.unselectedOpacity = 0.3,
    super.pointColorMapper,
    super.name,
    super.color,
    super.borderColor,
    super.borderWidth,
    super.markerSettings,
  });

  final ValueListenable<int?> selectionListenable;

  final double unselectedOpacity;

  @override
  ScatterSeriesRenderer<T, D> createRenderer() =>
      SelectableScatterSeriesRenderer<T, D>();

  @override
  ScatterSeriesRenderer<T, D> createRenderObject(BuildContext context) {
    final ScatterSeriesRenderer<T, D> renderer =
        super.createRenderObject(context);
    _updateSelection(renderer);
    return renderer;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    ScatterSeriesRenderer<T, D> renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    _updateSelection(renderObject);
  }

  void _updateSelection(ScatterSeriesRenderer<T, D> renderer) {
    (renderer as SelectableScatterSeriesRenderer<T, D>)
        .updateSelection(selectionListenable, unselectedOpacity);
  }
}

class SelectableScatterSeriesRenderer<T, D>
    extends ScatterSeriesRenderer<T, D> {
  int? _selectedIndex;
  double _unselectedOpacity = 1;
  ValueListenable<int?>? _selectionListenable;

  void updateSelection(
    ValueListenable<int?> selectionListenable,
    double unselectedOpacity,
  ) {
    if (!identical(_selectionListenable, selectionListenable)) {
      _selectionListenable?.removeListener(_handleSelectionChanged);
      _selectionListenable = selectionListenable
        ..addListener(_handleSelectionChanged);
    }
    _unselectedOpacity = unselectedOpacity;
    _updateSelectedIndex(selectionListenable.value);
  }

  void _handleSelectionChanged() {
    _updateSelectedIndex(_selectionListenable!.value);
  }

  void _updateSelectedIndex(int? selectedIndex) {
    if (_selectedIndex == selectedIndex) {
      return;
    }
    _selectedIndex = selectedIndex;
    markNeedsSegmentsPaint();
  }

  @override
  void customizeSegment(ChartSegment segment) {
    super.customizeSegment(segment);
    if (_selectedIndex == null ||
        segment.currentSegmentIndex == _selectedIndex) {
      return;
    }
    _fade(segment.fillPaint);
    _fade(segment.strokePaint);
  }

  void _fade(Paint paint) {
    final Color color = paint.color;
    paint.color = color.withValues(alpha: color.a * _unselectedOpacity);
  }

  @override
  void dispose() {
    _selectionListenable?.removeListener(_handleSelectionChanged);
    super.dispose();
  }
}

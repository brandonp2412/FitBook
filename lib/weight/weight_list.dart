import 'package:fit_book/app_search.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/desktop_list_header.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:fit_book/weight/edit_weight_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Formatted, signed change versus the next-older entry, or null at the
/// oldest entry or when the change rounds to zero.
String? weightDeltaLabel(
  List<Weight> weights,
  int index, {
  BuildContext? context,
}) {
  if (index >= weights.length - 1) return null;
  final delta = weights[index].amount - weights[index + 1].amount;
  if (delta.abs() < 0.01) return null;
  final sign = delta > 0 ? '▲' : '▼';
  final value = context == null
      ? delta.abs().toStringAsFixed(1)
      : formatDisplayNumber(
          context,
          delta.abs(),
          minimumFractionDigits: 1,
          maximumFractionDigits: 1,
        );
  return '$sign$value';
}

bool weightDeltaIsUp(String delta) => delta.startsWith('▲');

Color weightDeltaColor(ColorScheme colorScheme, String delta) =>
    weightDeltaIsUp(delta) ? colorScheme.tertiary : colorScheme.secondary;

class _WeightDelta extends StatelessWidget {
  const _WeightDelta({required this.delta, this.style});
  final String delta;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
        label: delta,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              weightDeltaIsUp(delta)
                  ? Icons.arrow_drop_up
                  : Icons.arrow_drop_down,
              size: 16,
              color: style?.color,
            ),
            Text(delta.substring(1), style: style),
          ],
        ),
      );
}

class WeightList extends StatefulWidget {
  const WeightList({
    super.key,
    required this.weights,
    required this.selected,
    required this.onSelect,
    required this.onToggleAll,
    required this.onNext,
    required this.ctrl,
    this.extraTopPadding = 0,
  });

  final List<Weight> weights;
  final Set<int> selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleAll;
  final VoidCallback onNext;
  final ScrollController ctrl;
  final double extraTopPadding;

  @override
  State<WeightList> createState() => _WeightListState();
}

class _WeightListState extends State<WeightList> with WidgetsBindingObserver {
  var now = DateTime.now();

  @override
  void initState() {
    super.initState();
    widget.ctrl.addListener(_scrollListener);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    widget.ctrl.removeListener(_scrollListener);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      setState(() {
        now = DateTime.now();
      });
    }
  }

  void _scrollListener() {
    if (widget.ctrl.position.pixels <
        widget.ctrl.position.maxScrollExtent - 200) return;
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsState>().value;
    final desktop = usesDesktopInteractions(context);
    final selectionHeader = DesktopListHeader(
      totalCount: widget.weights.length,
      selectedCount: widget.weights
          .where((weight) => widget.selected.contains(weight.id))
          .length,
      onToggleAll: widget.onToggleAll,
    );

    if (settings.compactWeights) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;

      return Expanded(
        child: ListView.builder(
          padding: EdgeInsets.only(
            top: appSearchHeight + widget.extraTopPadding + 8,
            bottom: navigationBottomClearance(context),
          ),
          controller: widget.ctrl,
          itemCount: widget.weights.length + (desktop ? 1 : 0),
          itemBuilder: (context, position) {
            if (desktop && position == 0) return selectionHeader;
            final index = position - (desktop ? 1 : 0);
            final weight = widget.weights[index];
            final isToday = isSameDay(weight.created, now);
            final isSelected = widget.selected.contains(weight.id);
            final delta = weightDeltaLabel(
              widget.weights,
              index,
              context: context,
            );

            return InkWell(
              onTap: () {
                if (widget.selected.isEmpty) {
                  showEditWeight(context, weight.toCompanion(false));
                } else {
                  widget.onSelect(weight.id);
                }
              },
              onLongPress: desktop ? null : () => widget.onSelect(weight.id),
              child: Container(
                key: ValueKey('weight-select-${weight.id}'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary.withValues(alpha: 0.08)
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isToday
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${formatDisplayNumber(context, weight.amount, minimumFractionDigits: 1, maximumFractionDigits: 1)}${weight.unit}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isToday ? colorScheme.onPrimary : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isToday
                                ? context.l10n.today
                                : formatDisplayDate(
                                    context,
                                    weight.created,
                                    settings.shortDateFormat,
                                  ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: isToday ? FontWeight.w700 : null,
                              color: isToday ? colorScheme.primary : null,
                            ),
                          ),
                          Text(
                            formatDisplayTime(context, weight.created),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (delta != null)
                      _WeightDelta(
                        delta: delta,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: weightDeltaColor(colorScheme, delta),
                        ),
                      ),
                    if (desktop)
                      Checkbox(
                        key: ValueKey('weight-checkbox-${weight.id}'),
                        value: isSelected,
                        onChanged: (_) => widget.onSelect(weight.id),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } else {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;

      return Expanded(
        child: CustomScrollView(
          controller: widget.ctrl,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                top: appSearchHeight + widget.extraTopPadding,
              ),
              sliver: SliverToBoxAdapter(
                child: desktop ? selectionHeader : const SizedBox.shrink(),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                12,
                16,
                12,
                navigationBottomClearance(context),
              ),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisExtent: 128,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final weight = widget.weights[index];
                    final isToday = isSameDay(weight.created, now);
                    final isSelected = widget.selected.contains(weight.id);
                    final delta = weightDeltaLabel(
                      widget.weights,
                      index,
                      context: context,
                    );
                    final sparkColor = isToday
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.5);

                    final background = isToday
                        ? Color.alphaBlend(
                            colorScheme.primary.withValues(alpha: 0.1),
                            colorScheme.surfaceContainerHigh,
                          )
                        : colorScheme.surfaceContainerHigh;

                    return DecoratedBox(
                      key: ValueKey('weight-select-${weight.id}'),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color.alphaBlend(
                                colorScheme.primary.withValues(alpha: 0.08),
                                background,
                              )
                            : background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          if (widget.selected.isEmpty) {
                            showEditWeight(context, weight.toCompanion(false));
                          } else {
                            widget.onSelect(weight.id);
                          }
                        },
                        onLongPress:
                            desktop ? null : () => widget.onSelect(weight.id),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: desktop ? 6 : 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          formatDisplayNumber(
                                            context,
                                            weight.amount,
                                            minimumFractionDigits: 1,
                                            maximumFractionDigits: 1,
                                          ),
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            height: 1.0,
                                            color: isToday
                                                ? colorScheme.primary
                                                : null,
                                          ),
                                        ),
                                        Text(
                                          '${weight.unit.toUpperCase()}${isToday ? ' · ${context.l10n.today.toUpperCase()}' : ''}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (delta != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: weightDeltaColor(
                                          colorScheme,
                                          delta,
                                        ).withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: _WeightDelta(
                                        delta: delta,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: weightDeltaColor(
                                            colorScheme,
                                            delta,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (desktop)
                                    Checkbox(
                                      key: ValueKey(
                                        'weight-checkbox-${weight.id}',
                                      ),
                                      value: isSelected,
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (_) =>
                                          widget.onSelect(weight.id),
                                    ),
                                ],
                              ),
                              _Spark(
                                values: _sparkValues(widget.weights, index),
                                color: sparkColor,
                              ),
                              Text(
                                isToday
                                    ? context.l10n.today
                                    : formatDisplayDate(
                                        context,
                                        weight.created,
                                        settings.shortDateFormat,
                                      ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: widget.weights.length,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
}

List<double> _sparkValues(List<Weight> weights, int index) {
  final start = (index - 2).clamp(0, weights.length);
  final end = (index + 3).clamp(0, weights.length);
  final slice = weights.sublist(start, end).reversed.map((w) => w.amount);
  final values = slice.toList();
  return values.length >= 2
      ? values
      : [weights[index].amount, weights[index].amount];
}

class _Spark extends StatelessWidget {
  const _Spark({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(values, color)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range =
        (maxValue - minValue).abs() < 0.01 ? 1.0 : maxValue - minValue;

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - (values[i] - minValue) / range * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.3),
            color.withValues(alpha: 0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

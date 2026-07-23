import 'package:flutter/material.dart';

/// A labelled slider with a live value read-out.
///
/// Stateless on purpose: the current [value] is pushed in (typically from a
/// `BlocSelector` that watches just this one field) and changes go straight
/// back out through [onChanged], so moving one slider never rebuilds the rest
/// of the screen.
class FilterControlSlider extends StatelessWidget {
  const FilterControlSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.valueFormatter,
    this.enabled = true,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final int? divisions;
  final String Function(double value)? valueFormatter;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final String display =
        valueFormatter?.call(value) ?? value.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Text(
              display,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: display,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}

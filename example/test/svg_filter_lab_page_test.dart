import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svg_filter_lab_example/features/svg_filter_lab/presentation/pages/svg_filter_lab_page.dart';
import 'package:svg_filter_lab_example/features/svg_filter_lab/state/svg_filter_lab_cubit.dart';

Future<void> _pumpLab(WidgetTester tester) async {
  // A tall, wide surface so the lazy ListViews build their controls and all
  // eight scrollable tabs are on-screen.
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const MaterialApp(home: SvgFilterLabPage()));
  await tester.pump(); // first frame; avoid pumpAndSettle (repeating anims)
}

SvgFilterLabCubit _cubitFrom(WidgetTester tester, Finder anyChild) {
  return tester.element(anyChild).read<SvgFilterLabCubit>();
}

/// Switches tabs by tapping the [Tab] widget (not the bare label Text, whose
/// hit area does not reliably route to the tab's ink well).
Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(Tab, label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('renders the title and all eight tabs', (WidgetTester tester) async {
    await _pumpLab(tester);
    expect(find.text('SVG Filter Lab'), findsOneWidget);
    for (final String label in <String>[
      '기본 SVG',
      'Filter 태그',
      'Native Blur',
      'Gooey',
      'Color',
      'Glass',
      'Shader',
      '성능',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets('switching to the Color tab reveals its controls',
      (WidgetTester tester) async {
    await _pumpLab(tester);
    await _tapTab(tester, 'Color');
    expect(find.text('Brightness'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
  });

  testWidgets('dragging a blur slider updates the cubit',
      (WidgetTester tester) async {
    await _pumpLab(tester);
    await _tapTab(tester, 'Native Blur');

    final Finder slider = find.byType(Slider).first;
    final SvgFilterLabCubit cubit = _cubitFrom(tester, slider);
    expect(cubit.state.sigmaX, 0);

    await tester.drag(slider, const Offset(80, 0));
    await tester.pump();
    expect(cubit.state.sigmaX, greaterThan(0));
  });

  testWidgets('preset then Reset restores identity colour values',
      (WidgetTester tester) async {
    await _pumpLab(tester);
    await _tapTab(tester, 'Color');

    final SvgFilterLabCubit cubit =
        _cubitFrom(tester, find.text('Reset'));

    await tester.tap(find.text('High Contrast'));
    await tester.pump();
    expect(cubit.state.contrast, isNot(1));

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(cubit.state.contrast, 1);
    expect(cubit.state.presetIndex, 0);
  });

  testWidgets('Shader tab shows fallback-capable controls without crashing',
      (WidgetTester tester) async {
    await _pumpLab(tester);
    // Repeating animation controller -> _tapTab uses fixed pumps, never settles.
    await _tapTab(tester, 'Shader');
    expect(find.text('Shader 적용'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

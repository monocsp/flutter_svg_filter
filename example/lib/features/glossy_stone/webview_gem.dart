import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

import '../svg_filter_lab/lab_assets.dart';

/// Renders the stone through a **tiny transparent WebView** placed over just the
/// stone region, so the browser engine (WKWebView / Android WebView) executes
/// the FULL SVG `<filter>` stack — including `feSpecularLighting` gloss, which
/// no native Flutter SVG renderer here does. The WebView background is
/// transparent, so the surrounding Flutter artwork (the stamp) shows through and
/// it reads as one seamless screen.
///
/// It ignores pointer events, so taps fall through to whatever is behind/around
/// it (the stone itself isn't interactive; the polaroid is, and it's separate).
class WebViewGem extends StatefulWidget {
  const WebViewGem({super.key});

  @override
  State<WebViewGem> createState() => _WebViewGemState();
}

class _WebViewGemState extends State<WebViewGem> {
  WebViewController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final String html = await rootBundle.loadString(LabAssets.gemHtml);
      final WebViewController c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000)) // transparent
        ..loadHtmlString(html);
      if (mounted) setState(() => _controller = c);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final WebViewController? c = _controller;
    if (_failed || c == null) return const SizedBox.shrink();
    // Touches pass through — the stone isn't interactive.
    return IgnorePointer(child: WebViewWidget(controller: c));
  }
}

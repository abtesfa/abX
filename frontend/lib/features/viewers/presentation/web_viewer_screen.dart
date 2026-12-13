import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_all/webview_all.dart';

class WebViewerScreen extends StatefulWidget {
  const WebViewerScreen({super.key, required this.url, required this.title});

  final String url;
  final String title;

  @override
  State<WebViewerScreen> createState() => _WebViewerScreenState();
}

class _WebViewerScreenState extends State<WebViewerScreen> {
  late final WebViewController _controller;
  late final TextEditingController _addressController;
  int _progress = 0;
  String _pageTitle = '';
  String? _error;

  Uri? get _initialUri {
    final value = widget.url.trim();
    if (value.isEmpty) return null;
    final normalized = value.startsWith('http://') || value.startsWith('https://')
        ? value
        : 'https://$value';
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    return uri;
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _addressController = TextEditingController(
      text: _initialUri?.toString() ?? widget.url.trim(),
    );
    _initialize();
  }

  Future<void> _initialize() async {
    final initialUri = _initialUri;
    if (initialUri == null) {
      if (mounted) {
        setState(() => _error = 'This saved link is not a valid HTTP or HTTPS website address.');
      }
      return;
    }
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(NavigationDelegate(
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
        onPageStarted: (url) {
          if (!mounted) return;
          _addressController.text = url;
          setState(() { _progress = 0; _error = null; });
        },
        onPageFinished: (url) async {
          final title = await _controller.getTitle();
          if (mounted) setState(() { _progress = 100; _pageTitle = title ?? ''; });
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() => _error = error.description);
          }
        },
      ));
      await _controller.loadRequest(initialUri);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _navigateToAddress() async {
    var value = _addressController.text.trim();
    if (value.isEmpty) return;
    if (!value.startsWith('https://') && !value.startsWith('http://')) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      if (mounted) setState(() => _error = 'Enter a valid website address.');
      return;
    }
    _addressController.text = uri.toString();
    await _controller.loadRequest(uri);
  }

  Future<void> _back() async {
    if (await _controller.canGoBack()) await _controller.goBack();
  }

  Future<void> _forward() async {
    if (await _controller.canGoForward()) await _controller.goForward();
  }

  Future<void> _external() async {
    final current = Uri.tryParse(_addressController.text.trim());
    if (current == null ||
        !current.hasAuthority ||
        current.host.isEmpty ||
        (current.scheme != 'https' && current.scheme != 'http')) {
      return;
    }
    if (await canLaunchUrl(current)) {
      await launchUrl(current, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_pageTitle.isEmpty ? widget.title : _pageTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(Uri.tryParse(_addressController.text)?.host ?? _initialUri?.host ?? '',
              style: Theme.of(context).textTheme.labelSmall),
        ]),
        actions: [
          IconButton(tooltip: 'Back', onPressed: _back, icon: const Icon(Icons.arrow_back)),
          IconButton(tooltip: 'Forward', onPressed: _forward, icon: const Icon(Icons.arrow_forward)),
          IconButton(tooltip: 'Reload', onPressed: () => _controller.reload(), icon: const Icon(Icons.refresh)),
          IconButton(tooltip: 'Open in external browser', onPressed: _external, icon: const Icon(Icons.open_in_new)),
        ],
      ),
      body: Column(children: [
        if (_progress < 100) LinearProgressIndicator(value: _progress == 0 ? null : _progress / 100),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _addressController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _navigateToAddress(),
                decoration: const InputDecoration(
                  hintText: 'Enter website address',
                  prefixIcon: Icon(Icons.lock_outline),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _navigateToAddress, icon: const Icon(Icons.arrow_forward)),
          ]),
        ),
        Expanded(
          child: _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.language_outlined, size: 48),
                  const SizedBox(height: 12),
                  Text('Could not load this website.\n$_error', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: _external, icon: const Icon(Icons.open_in_new), label: const Text('Open in browser')),
                ])))
              : WebViewWidget(controller: _controller),
        ),
      ]),
    );
  }
}

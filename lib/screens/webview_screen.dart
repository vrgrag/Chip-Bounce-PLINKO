import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme/app_theme.dart';
import '../widgets/neon_widgets.dart';

/// Simple WebView container with offline-aware error handling.
class WebPageScreen extends StatefulWidget {
  final String title;
  final String url;
  const WebPageScreen({super.key, required this.title, required this.url});

  @override
  State<WebPageScreen> createState() => _WebPageScreenState();
}

class _WebPageScreenState extends State<WebPageScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (err) {
            if (!mounted) return;
            // Only surface main-frame errors so that ad/analytics failures
            // never take over the screen.
            if (err.isForMainFrame == false) return;
            setState(() {
              _loading = false;
              _error = 'Unable to load page. Please check your connection.';
            });
          },
          onNavigationRequest: (request) {
            // Keep users inside the WebView – prevents accidental external
            // navigation but keeps in-site links working.
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            return NavigationDecision.navigate;
          },
        ),
      );
    _load();
  }

  Future<void> _load() async {
    try {
      await _controller.loadRequest(Uri.parse(widget.url));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to open the page.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.bgDeep,
        title: Text(widget.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_error == null)
              WebViewWidget(controller: _controller)
            else
              _ErrorView(
                message: _error!,
                onRetry: () {
                  setState(() {
                    _error = null;
                    _loading = true;
                  });
                  _load();
                },
              ),
            if (_loading && _error == null)
              const _WebLoader(),
          ],
        ),
      ),
    );
  }
}

class _WebLoader extends StatelessWidget {
  const _WebLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.neonPurple),
            const SizedBox(height: 16),
            LoadingDotsText(
              style: TextStyle(
                color: AppColors.bgDeep,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: NeonPanel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded,
                  size: 48, color: AppColors.neonPink),
              const SizedBox(height: 14),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              NeonButton(
                label: 'Retry',
                icon: Icons.refresh_rounded,
                expanded: false,
                onTap: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

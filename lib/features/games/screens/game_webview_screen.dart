import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class GameWebViewScreen extends StatefulWidget {
  final String gameUrl;
  final String gameTitle;

  const GameWebViewScreen({
    Key? key,
    required this.gameUrl,
    required this.gameTitle,
  }) : super(key: key);

  @override
  State<GameWebViewScreen> createState() => _GameWebViewScreenState();
}

class _GameWebViewScreenState extends State<GameWebViewScreen> {
  final GlobalKey webViewKey = GlobalKey();
  InAppWebViewController? _webViewController;
  PullToRefreshController? _pullToRefreshController;
  bool _isLoading = true;
  double _progress = 0;
  bool _webGLSupported = true;

  @override
  void initState() {
    super.initState();
    _initPullToRefreshController();
  }

  Future<void> _initPullToRefreshController() async {
    _pullToRefreshController = PullToRefreshController(
      options: PullToRefreshOptions(color: Theme.of(context).primaryColor),
      onRefresh: () async {
        if (Platform.isAndroid) {
          _webViewController?.reload();
        } else if (Platform.isIOS) {
          _webViewController?.loadUrl(
            urlRequest: URLRequest(url: await _webViewController?.getUrl()),
          );
        }
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.gameTitle,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () {
              if (_webViewController != null) {
                setState(() {
                  _isLoading = true;
                });
                _webViewController!.reload();
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          InAppWebView(
            key: webViewKey,
            initialUrlRequest: URLRequest(url: WebUri(widget.gameUrl)),
            initialOptions: InAppWebViewGroupOptions(
              crossPlatform: InAppWebViewOptions(
                useShouldOverrideUrlLoading: true,
                mediaPlaybackRequiresUserGesture: false,
                useOnLoadResource: true,
                javaScriptEnabled: true,
                javaScriptCanOpenWindowsAutomatically: true,
                userAgent:
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
              ),
              android: AndroidInAppWebViewOptions(
                useHybridComposition: true,
                supportMultipleWindows: true,
                useWideViewPort: true,
                loadWithOverviewMode: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                allowContentAccess: true,
                allowFileAccess: true,
                builtInZoomControls: true,
                displayZoomControls: false,
              ),
              ios: IOSInAppWebViewOptions(
                allowsInlineMediaPlayback: true,
                allowsBackForwardNavigationGestures: true,
              ),
            ),
            pullToRefreshController: _pullToRefreshController,
            onWebViewCreated: (controller) {
              _webViewController = controller;

              // Check for WebGL support
              controller.addJavaScriptHandler(
                handlerName: 'WebGLCheck',
                callback: (args) {
                  if (args.isNotEmpty && args[0] != null) {
                    setState(() {
                      _webGLSupported = args[0] as bool;
                    });

                    if (!_webGLSupported && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'WebGL is not supported on this device. Some game features may not work properly.'),
                          duration: Duration(seconds: 5),
                        ),
                      );
                    }
                  }
                  return true;
                },
              );
            },
            onLoadStart: (controller, url) {
              setState(() {
                _isLoading = true;
              });
              if (kDebugMode) {
                print('Page started loading: $url');
              }
            },
            onLoadStop: (controller, url) async {
              _pullToRefreshController?.endRefreshing();
              setState(() {
                _isLoading = false;
              });
              if (kDebugMode) {
                print('Page finished loading: $url');
              }

              // Check WebGL support
              await controller.evaluateJavascript(source: '''
                try {
                  var canvas = document.createElement('canvas');
                  var gl = canvas.getContext('webgl2') || canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
                  window.flutter_inappwebview.callHandler('WebGLCheck', gl !== null);
                } catch (e) {
                  window.flutter_inappwebview.callHandler('WebGLCheck', false);
                }
              ''');
            },
            onProgressChanged: (controller, progress) {
              setState(() {
                _progress = progress / 100;
                if (progress == 100) {
                  _isLoading = false;
                }
              });
              if (kDebugMode) {
                print('WebView loading progress: $progress%');
              }
            },
            onReceivedError: (controller, request, error) {
              _pullToRefreshController?.endRefreshing();
              if (kDebugMode) {
                print(
                    'WebView error: ${error.type.toString()} - ${error.description}');
                print('Error URL: ${request.url}');
              }

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error loading game: ${error.description}'),
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            onConsoleMessage: (controller, consoleMessage) {
              if (kDebugMode) {
                print('Console message: ${consoleMessage.message}');
              }
            },
          ),

          // Show loading indicator while page is loading
          if (_isLoading)
            Container(
              color: Colors.white.withOpacity(0.7),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                        value: _progress > 0 ? _progress : null),
                    const SizedBox(height: 16),
                    Text(
                      'Loading game... ${(_progress * 100).toInt()}%',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // Show WebGL not supported message
          if (!_webGLSupported && !_isLoading)
            Container(
              color: Colors.black.withOpacity(0.7),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: Colors.orange, size: 48),
                      const SizedBox(height: 16),
                      const Text(
                        'WebGL Not Supported',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your device does not support WebGL which is required for this game. Some features may not work properly.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _webGLSupported = true; // Hide the warning
                          });
                        },
                        child: const Text('Continue Anyway'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:provider/provider.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/wallet/providers/wallet_provider.dart';

class PaymentWebViewScreen extends StatefulWidget {
  final String checkoutUrl;
  final String title;

  const PaymentWebViewScreen({
    Key? key,
    required this.checkoutUrl,
    this.title = 'Payment',
  }) : super(key: key);

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  InAppWebViewController? webViewController;
  bool isLoading = true;
  double progress = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.close,
            color: Colors.black87,
          ),
          onPressed: () {
            // Show confirmation dialog before closing
            showDialog(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  title: const Text('Cancel Payment?'),
                  content: const Text(
                      'Are you sure you want to cancel this payment?'),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // Close dialog
                      },
                      child: const Text('Continue Payment'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // Close dialog
                        Navigator.of(context)
                            .pop(false); // Close WebView with cancellation
                      },
                      child: const Text('Cancel Payment'),
                    ),
                  ],
                );
              },
            );
          },
        ),
        bottom: progress < 1.0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4.0),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF6B46C1),
                  ),
                ),
              )
            : null,
      ),
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(
              url: WebUri(widget.checkoutUrl),
            ),
            initialSettings: InAppWebViewSettings(
              useShouldOverrideUrlLoading: true,
              mediaPlaybackRequiresUserGesture: false,
              allowsInlineMediaPlayback: true,
              iframeAllow: "camera; microphone",
              iframeAllowFullscreen: true,
              useHybridComposition: true, // For Android
            ),
            onWebViewCreated: (controller) {
              webViewController = controller;
            },
            onLoadStart: (controller, url) {
              setState(() {
                isLoading = true;
              });
            },
            onLoadStop: (controller, url) async {
              setState(() {
                isLoading = false;
              });

              // Check if payment was successful or cancelled
              if (url != null) {
                final urlString = url.toString();

                // Check for Nomba success indicators in the URL
                if (urlString.contains('success') ||
                    urlString.contains('completed') ||
                    urlString.contains('payment-success') ||
                    urlString.contains('nomba.com/success') ||
                    urlString.contains('checkout.nomba.com/success')) {
                  _handlePaymentSuccess();
                } else if (urlString.contains('cancel') ||
                    urlString.contains('failed') ||
                    urlString.contains('error') ||
                    urlString.contains('nomba.com/cancel') ||
                    urlString.contains('checkout.nomba.com/cancel')) {
                  _handlePaymentCancellation();
                }
              }
            },
            onProgressChanged: (controller, progress) {
              setState(() {
                this.progress = progress / 100;
              });
            },
            shouldOverrideUrlLoading: (controller, navigationAction) async {
              final url = navigationAction.request.url;

              if (url != null) {
                final urlString = url.toString();

                // Handle specific URL patterns for Nomba payment completion
                if (urlString.contains('success') ||
                    urlString.contains('completed') ||
                    urlString.contains('payment-success') ||
                    urlString.contains('nomba.com/success') ||
                    urlString.contains('checkout.nomba.com/success')) {
                  _handlePaymentSuccess();
                  return NavigationActionPolicy.CANCEL;
                } else if (urlString.contains('cancel') ||
                    urlString.contains('failed') ||
                    urlString.contains('error') ||
                    urlString.contains('nomba.com/cancel') ||
                    urlString.contains('checkout.nomba.com/cancel')) {
                  _handlePaymentCancellation();
                  return NavigationActionPolicy.CANCEL;
                }
              }

              return NavigationActionPolicy.ALLOW;
            },
            onReceivedError: (controller, request, error) {
              setState(() {
                isLoading = false;
              });

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Error loading payment page: ${error.description}'),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
          if (isLoading)
            Container(
              color: Colors.white,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF6B46C1),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Loading payment page...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handlePaymentSuccess() {
    // Refresh wallet balance after successful payment
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    walletProvider.refreshBalance(authToken: authProvider.token);

    Navigator.of(context).pop(true); // Return true to indicate success

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment completed successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handlePaymentCancellation() {
    Navigator.of(context).pop(false); // Return false to indicate cancellation

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment was cancelled'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }
}

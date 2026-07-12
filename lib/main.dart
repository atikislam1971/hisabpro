import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_file_downloader/flutter_file_downloader.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
  GlobalKey<ScaffoldMessengerState>();

  InAppWebViewController? webViewController;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    requestPermissions();
  }

  Future<void> pickImage() async {

    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
    );

    if (image == null) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Selected: ${image.name}"),
      ),
    );

    debugPrint(image.path);

  }

  Future<void> requestPermissions() async {

    await Permission.camera.request();

  }

  Future<bool> _onWillPop() async {
    if (webViewController != null && await webViewController!.canGoBack()) {
      webViewController!.goBack();
      return false;
    }
    return true;
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> saveImage(String url) async {

    FileDownloader.downloadFile(
      url: url,
      onDownloadCompleted: (String path) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Image downloaded successfully"),
            duration: Duration(seconds: 2),
          ),
        );
        debugPrint("Saved to: $path");
      },
      onDownloadError: (String error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ Download failed: $error"),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      home: SafeArea(
        child: WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            body: InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri("https://hisabpro.com/"),
              ),
              initialSettings: InAppWebViewSettings(
                domStorageEnabled: true,
                databaseEnabled: true,
                javaScriptEnabled: true,
                allowFileAccess: true,
                allowContentAccess: true,
                mediaPlaybackRequiresUserGesture: false,
                useHybridComposition: true,
                supportZoom: false,
                builtInZoomControls: false,
                supportMultipleWindows: false,
                javaScriptCanOpenWindowsAutomatically: true,
                loadsImagesAutomatically: true,
                useShouldOverrideUrlLoading: true,
              ),
              onWebViewCreated: (controller) {
                webViewController = controller;
              },
              onConsoleMessage: (controller, consoleMessage) {
                debugPrint(consoleMessage.toString());
              },

              // 🔥 File Upload + Camera Permission (WebView-level, for
              // <input type="file"> / camera capture triggered by the page)
              androidOnPermissionRequest:
                  (controller, origin, resources) async {
                return PermissionRequestResponse(
                  resources: resources,
                  action: PermissionRequestResponseAction.GRANT,
                );
              },
              onDownloadStartRequest: (controller, request) async {
                final url = request.url.toString();
                final mime = request.mimeType ?? "";

                if (mime.startsWith("image/") ||
                    url.contains(".jpg") ||
                    url.contains(".jpeg") ||
                    url.contains(".png") ||
                    url.contains(".webp")) {
                  await saveImage(url);
                } else {
                  await FlutterDownloader.enqueue(
                    url: url,
                    savedDir: "/storage/emulated/0/Download",
                    showNotification: true,
                    openFileFromNotification: true,
                  );
                }
              },
              shouldOverrideUrlLoading:
                  (controller, navigationAction) async {
                final uri = navigationAction.request.url;

                if (uri == null) {
                  return NavigationActionPolicy.ALLOW;
                }

                final uriString = uri.toString();
                if (uriString.startsWith("tel:") ||
                    uriString.startsWith("mailto:") ||
                    uriString.startsWith("https://wa.me/") ||
                    uriString.startsWith("https://play.google.com/")) {
                  _launchUrl(uriString);
                  return NavigationActionPolicy.CANCEL;
                }

                return NavigationActionPolicy.ALLOW;
              },
            ),
          ),
        ),
      ),
    );
  }
}
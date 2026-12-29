import 'package:web/web.dart' as web;

/// Clicks a temporary link so the browser saves [url] as [filename].
void startBrowserDownload({required String url, required String filename}) {
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
}

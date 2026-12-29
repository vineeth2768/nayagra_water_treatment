/// Android, iOS and desktop builds have no browser to download through.
void startBrowserDownload({required String url, required String filename}) {
  throw UnsupportedError('Browser downloads are only available on the web.');
}

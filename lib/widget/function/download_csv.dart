import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

/// Saves [csv] as a file in the browser.
///
/// Uses a Blob instead of a `data:` link: a data link is cut at the first `#` in the content and
/// has a length limit. The UTF-8 BOM makes Excel read non-English text correctly.
void downloadCsv(String fileName, String csv) {
  downloadBytes(fileName, <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(csv)], 'text/csv;charset=utf-8');
}

/// Saves [bytes] as a file in the browser.
void downloadBytes(String fileName, List<int> bytes, String mimeType) {
  final blob = html.Blob([Uint8List.fromList(bytes)], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}

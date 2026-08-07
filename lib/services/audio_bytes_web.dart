import 'dart:typed_data';
import 'package:http/http.dart' as http;

/// On web, the `record` package returns a blob URL (not a real file path)
/// from `stop()`. The blob URL is only valid within the same browser tab,
/// and its contents can be fetched via a regular request (XHR under the hood).
Future<Uint8List> readRecordedBytes(String blobUrl) async {
  final response = await http.get(Uri.parse(blobUrl));
  return response.bodyBytes;
}

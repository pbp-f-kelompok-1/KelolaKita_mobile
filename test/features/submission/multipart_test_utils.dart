import 'dart:convert';

import 'package:http/http.dart' as http;

/// One part of a `multipart/form-data` body, as captured by `MockClient`.
class CapturedPart {
  const CapturedPart({required this.headers, required this.body});

  final String headers;
  final String body;

  String? get name => RegExp(r'name="([^"]*)"').firstMatch(headers)?.group(1);

  String? get filename =>
      RegExp(r'filename="([^"]*)"').firstMatch(headers)?.group(1);
}

/// Splits a captured multipart request into its parts.
List<CapturedPart> multipartParts(http.Request request) {
  final contentType = request.headers['content-type'] ?? '';
  final boundary = RegExp(r'boundary=("?)([^";]+)\1')
      .firstMatch(contentType)
      ?.group(2);
  if (!contentType.startsWith('multipart/form-data') || boundary == null) {
    throw StateError('Not a multipart request: $contentType');
  }
  final body = latin1.decode(request.bodyBytes);
  return body
      .split('--$boundary')
      .skip(1)
      .where((chunk) => !chunk.startsWith('--'))
      .map((chunk) {
        final split = chunk.indexOf('\r\n\r\n');
        return CapturedPart(
          headers: chunk.substring(0, split),
          body: chunk.substring(split + 4, chunk.length - 2),
        );
      })
      .toList();
}

/// The text fields of a captured multipart request (file parts excluded).
Map<String, String> multipartFields(http.Request request) => {
  for (final part in multipartParts(request))
    if (part.filename == null)
      part.name!: utf8.decode(latin1.encode(part.body)),
};

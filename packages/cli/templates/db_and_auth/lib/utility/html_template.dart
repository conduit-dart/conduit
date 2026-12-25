import 'dart:async';
import 'dart:convert';
import 'dart:io';

class HTMLRenderer {
  final Map<String, String> _cache = {};

  static const HtmlEscape _escape = HtmlEscape();

  /// Renders the template at [path], replacing `{{name}}` with the
  /// HTML-escaped value of `templateVariables[name]`.
  ///
  /// Values are escaped for both element text and quoted attribute values,
  /// so request data such as `state` or `client_id` cannot inject markup.
  /// A missing or null value renders as the empty string.
  Future<String?> renderHTML(
    String path,
    Map<String, String?> templateVariables,
  ) async {
    final template = await _loadHTMLTemplate(path);

    return template?.replaceAllMapped(RegExp("{{([a-zA-Z_]+)}}"), (match) {
      final key = match.group(1);
      return _escape.convert(templateVariables[key] ?? "");
    });
  }

  Future<String?> _loadHTMLTemplate(String path) async {
    var contents = _cache[path];
    if (contents == null) {
      try {
        final file = File(path);
        contents = file.readAsStringSync();
        _cache[path] = contents;
      } catch (_) {}
    }

    return contents;
  }
}

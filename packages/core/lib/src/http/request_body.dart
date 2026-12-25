import 'dart:async';
import 'dart:io';

import 'package:conduit_core/src/http/http.dart';

/// Objects that represent a request body, and can be decoded into Dart objects.
///
/// Every instance of [Request] has a [Request.body] property of this type. Use
/// [decode] to convert the contents of this object into a Dart type (e.g, [Map] or [List]).
///
/// See also [CodecRegistry] for how decoding occurs.
class RequestBody(HttpRequest super.request) extends BodyDecoder {
  /// Creates a new instance of this type.
  ///
  /// Instances of this type decode [request]'s body based on its content-type.
  ///
  /// See [CodecRegistry] for more information about how data is decoded.
  ///
  /// Decoded data is cached the after it is decoded.
  this;

  /// The maximum size of a request body.
  ///
  /// A request with a body larger than this size will be rejected. Value is in bytes. Defaults to 10MB (1024 * 1024 * 10).
  static int maxSize = 1024 * 1024 * 10;

  final HttpRequest _request = request;

  bool get _hasContent =>
      _hasContentLength || _request.headers.chunkedTransferEncoding;

  bool get _hasContentLength => (_request.headers.contentLength) > 0;

  @override
  Stream<List<int>> get bytes {
    // If content-length is specified, then we can check it for maxSize
    // and just return the original stream.
    if (_hasContentLength) {
      if (_request.headers.contentLength > maxSize) {
        throw Response(HttpStatus.requestEntityTooLarge, null, {
          "error": "entity length exceeds maximum",
        });
      }

      return _originalByteStream;
    }

    // If content-length is not specified (e.g., chunked),
    // then we need to check how many bytes we've read to ensure we haven't
    // crossed maxSize
    if (_bufferingController == null) {
      final controller = StreamController<List<int>>(sync: true);
      _bufferingController = controller;

      late final StreamSubscription<List<int>> upstream;
      upstream = _originalByteStream.listen(
        (chunk) {
          if (controller.isClosed) return;
          _bytesRead += chunk.length;
          if (_bytesRead > maxSize) {
            // Stop reading: cancel the socket subscription so the rest of
            // the body is neither buffered nor delivered to a closed
            // controller (which used to throw once per remaining chunk).
            controller.addError(
              Response(HttpStatus.requestEntityTooLarge, null, {
                "error": "entity length exceeds maximum",
              }),
            );
            controller.close();
            upstream.cancel();
            return;
          }

          controller.add(chunk);
        },
        onDone: () {
          if (!controller.isClosed) controller.close();
        },
        onError: (Object e, StackTrace st) {
          if (!controller.isClosed) {
            controller.addError(e, st);
            controller.close();
          }
        },
        cancelOnError: true,
      );
    }

    return _bufferingController!.stream;
  }

  @override
  ContentType? get contentType => _request.headers.contentType;

  @override
  bool get isEmpty => !_hasContent;

  bool get isFormData =>
      contentType != null &&
      contentType!.primaryType == "application" &&
      contentType!.subType == "x-www-form-urlencoded";

  final Stream<List<int>> _originalByteStream = request;
  StreamController<List<int>>? _bufferingController;
  int _bytesRead = 0;
}

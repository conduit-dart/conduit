import 'dart:async';
import 'dart:io';

import 'package:conduit_core/conduit_core.dart';
import 'package:test/test.dart';

/// Captures the [Request] the server sees so its debug string can be
/// inspected.
Future<Request> _capture(
  Future<void> Function(HttpClient client, int port) send,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final client = HttpClient();
  final completer = Completer<Request>();
  server.map(Request.new).listen((req) async {
    completer.complete(req);
    req.raw.response.statusCode = 200;
    await req.raw.response.close();
  });
  await send(client, server.port);
  final req = await completer.future;
  client.close(force: true);
  await server.close(force: true);
  return req;
}

void main() {
  test("Credential headers are redacted", () async {
    final req = await _capture((client, port) async {
      final r = await client.get("localhost", port, "/x");
      r.headers
        ..set("authorization", "Bearer SECRET-TOKEN")
        ..set("cookie", "session=SECRET-COOKIE")
        ..set("x-api-key", "SECRET-KEY")
        ..set("x-trace", "visible");
      await (await r.close()).drain();
    });

    final s = req.toDebugString(includeHeaders: true);
    expect(s, isNot(contains("SECRET")));
    expect(s, contains("authorization : <redacted>"));
    expect(s, contains("x-trace : visible"));
  });

  test("Credential query parameters are redacted", () async {
    final req = await _capture((client, port) async {
      final r = await client.get(
        "localhost",
        port,
        "/auth/token?grant_type=password&username=bob&password=SECRET-PW"
            "&refresh%5Ftoken=SECRET-RT&Code=SECRET-CODE",
      );
      await (await r.close()).drain();
    });

    final s = req.toDebugString();
    expect(s, isNot(contains("SECRET")));
    expect(s, contains("password=<redacted>"));
    expect(s, contains("username=bob"));
    expect(s, contains("/auth/token?"));
  });

  test("Basic credentials never print the password", () {
    final c = AuthBasicCredentials()
      ..username = "client"
      ..password = "SECRET";
    expect("$c", "client:<redacted>");
  });
}

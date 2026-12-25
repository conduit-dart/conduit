import 'dart:io';

import 'package:conduit_core/conduit_core.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

class _VaryController extends Controller {
  @override
  Response handle(Request request) =>
      Response.ok("x", headers: {"Vary": "Accept-Language"});
}

void main() {
  late HttpServer server;
  setUpAll(() async {
    final router = Router()..route("/r").link(_VaryController.new);
    router.didAddToChannel();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.map(Request.new).listen(router.receive);
  });
  tearDownAll(() => server.close(force: true));

  test("CORS adds Origin to an application's Vary header", () async {
    final resp = await http.get(
      Uri.parse("http://localhost:${server.port}/r"),
      headers: {"Origin": "http://a.example"},
    );
    expect(resp.headers["vary"], "Accept-Language, Origin");
    expect(resp.headers["access-control-allow-origin"], "http://a.example");
  });

  test("No Origin, no CORS Vary", () async {
    final resp = await http.get(Uri.parse("http://localhost:${server.port}/r"));
    expect(resp.headers["vary"], "Accept-Language");
  });
}

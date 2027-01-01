import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:conduit_core/conduit_core.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../_helpers/free_port.dart';
import '../not_tests/helpers.dart';

/// Port of the server under test; bound to an OS-assigned free port.
late int serverPort;

void main() {
  group("Linking", () {
    test("Prepare flows through controllers", () async {
      final completer = Completer();
      final root = PassthruController();
      root
          .linkFunction((req) async => req)!
          .link(Always200Controller.new)!
          .link(() => PrepareTailController(completer));
      root.didAddToChannel();
      expect(completer.future, completes);
    });
  });

  group("Response modifiers", () {
    late HttpServer server;
    late Controller root;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      root = PassthruController();
      server.map(Request.new).listen((req) {
        root.receive(req);
      });
    });

    tearDown(() async {
      await server.close();
    });

    test("Can add change status code", () async {
      root
          .linkFunction((r) async {
            return r..addResponseModifier((resp) => resp.statusCode = 201);
          })!
          .linkFunction((r) async {
            return Response.ok(null);
          });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
      expect(resp.statusCode, 201);
    });

    test("Can remove header", () async {
      root
          .linkFunction((r) async {
            return r
              ..addResponseModifier((resp) => resp.headers.remove("x-foo"));
          })!
          .linkFunction((r) async {
            return Response.ok(null, headers: {"x-foo": "foo"});
          });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
      expect(resp.headers.containsKey("x-foo"), false);
    });

    test("Can add header", () async {
      root
          .linkFunction((r) async {
            return r
              ..addResponseModifier((resp) => resp.headers["x-foo"] = "bar");
          })!
          .linkFunction((r) async {
            return Response.ok(null);
          });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
      expect(resp.headers["x-foo"], "bar");
    });

    test("Can change header value", () async {
      root
          .linkFunction((r) async {
            return r
              ..addResponseModifier((resp) => resp.headers["x-foo"] = "bar");
          })!
          .linkFunction((r) async {
            return Response.ok(null, headers: {"x-foo": "foo"});
          });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
      expect(resp.headers["x-foo"], "bar");
    });

    test(
      "Response header replaces the dart:io default of the same name",
      () async {
        root.linkFunction((r) async {
          return Response.ok(
            null,
            headers: {
              "x-frame-options": "DENY",
              "set-cookie": ["a=1", "b=2"],
            },
          );
        });

        final req = await HttpClient().getUrl(
          Uri.parse("http://localhost:$serverPort/"),
        );
        final resp = await req.close();
        await resp.drain();
        expect(resp.headers["x-frame-options"], ["DENY"]);
        expect(resp.headers["set-cookie"], ["a=1", "b=2"]);
      },
    );

    test("Can modify body prior to encoding", () async {
      root
          .linkFunction((r) async {
            return r..addResponseModifier((resp) => resp.body["foo"] = "y");
          })!
          .linkFunction((r) async {
            return Response.ok({"x": "a"});
          });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
      expect(json.decode(resp.body), {"foo": "y", "x": "a"});
    });

    test(
      "Response modifier that throws uncaught exception sends 500 server error",
      () async {
        root
            .linkFunction((r) async {
              return r
                ..addResponseModifier((resp) => throw Exception('expected'));
            })!
            .linkFunction((r) async {
              return Response.ok(null);
            });

        final resp = await http.get(Uri.parse("http://localhost:$serverPort/"));
        expect(resp.statusCode, 500);
      },
    );
  });

  group("Can return null from request controller is valid", () {
    late HttpServer server;
    late Controller root;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      root = PassthruController();

      server.map(Request.new).listen((req) {
        root.receive(req);
      });
    });

    tearDown(() async {
      await server.close();
    });

    test("Return null", () async {
      var set = false;
      root
          .linkFunction((req) {
            req.raw.response.statusCode = 200;
            req.raw.response.close();

            return null;
          })!
          .linkFunction((req) {
            set = true;
            return null;
          });

      final response = await http.get(
        Uri.parse("http://localhost:$serverPort"),
      );
      expect(response.statusCode, 200);
      expect(set, false);
    });
  });

  group("Outlier isolate behavior error cases", () {
    late Application app;
    late int port;

    setUp(() async {
      final started = await startWithFreePort(Application<OutlierChannel>.new);
      app = started.app;
      port = started.port;
    });

    tearDown(() async {
      app.logger.clearListeners();
      await app.stop();
    });

    test("Logging after socket is closed throws uncaught exception, still works correctly after", () async {
      final request = await HttpClient().get("localhost", port, "/detach");
      final response = await request.close();
      try {
        // Older Dart SDKs throw HttpException when the detached socket is
        // destroyed before body completion; newer SDKs may return an empty body.
        await response.toList();
        // ignore: empty_catches
      } on HttpException {}

      expect(
        (await http.get(Uri.parse("http://localhost:$port/detach"))).statusCode,
        200,
      );
    });

    test(
      "Request on bad state: header already sent is captured in Controller",
      () async {
        expect(
          (await http.get(Uri.parse("http://localhost:$port/closed")))
              .statusCode,
          200,
        );
        expect(
          (await http.get(Uri.parse("http://localhost:$port/closed")))
              .statusCode,
          200,
        );
      },
    );

    test("Request controller throwing HttpResponseException that dies on bad state: header already sent is captured in Controller", () async {
      expect(
        (await http.get(Uri.parse("http://localhost:$port/closed_exception")))
            .statusCode,
        200,
      );
      expect(
        (await http.get(Uri.parse("http://localhost:$port/closed_exception")))
            .statusCode,
        200,
      );
    });
  });

  group("Response error cases", () {
    late HttpServer server;
    tearDown(() async {
      await server.close();
    });

    test("Request controller's can serialize and encode Serializable objects as JSON by default", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.linkFunction((req) async {
          final obj = SomeObject()..name = "Bob";
          return Response.ok(obj);
        });
        await next.receive(req);
      });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort"));
      expect(resp.headers["content-type"], startsWith("application/json"));
      expect(json.decode(resp.body), {"name": "Bob"});
    });

    test("Responding to request with no content-type, but does have a body, defaults to application/json", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.linkFunction((req) async {
          return Response.ok({"a": "b"});
        });
        await next.receive(req);
      });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort"));
      expect(resp.headers["content-type"], startsWith("application/json"));
      expect(json.decode(resp.body), {"a": "b"});
    });

    test("Responding to a request with no explicit content-type and has a body that cannot be encoded to JSON will throw 500", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.linkFunction((req) async {
          return Response.ok(DateTime.now());
        });
        await next.receive(req);
      });

      final resp = await http.get(Uri.parse("http://localhost:$serverPort"));
      expect(resp.statusCode, 500);
      expect(resp.headers["content-type"], isNull);
      expect(resp.body.isEmpty, true);
    });

    test("Responding to request with no explicit content-type, does not have a body, has no content-type", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.linkFunction((req) async {
          return Response.ok(null);
        });
        await next.receive(req);
      });
      final resp = await http.get(Uri.parse("http://localhost:$serverPort"));
      expect(resp.statusCode, 200);
      expect(resp.headers["content-length"], "0");
      expect(resp.headers["content-type"], isNull);
      expect(resp.body.isEmpty, true);
    });

    test("willSendResponse is always called prior to Response being sent for preflight requests", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.link(Always200Controller.new);
        await next.receive(req);
      });

      // Invalid preflight
      var req = await HttpClient().open("OPTIONS", "localhost", serverPort, "");
      req.headers.set("Origin", "http://foobar.com");
      req.headers.set("Access-Control-Request-Method", "POST");
      req.headers.set(
        "Access-Control-Request-Headers",
        "accept, authorization",
      );
      var resp = await req.close();

      expect(resp.statusCode, 200);
      expect(json.decode(String.fromCharCodes(await resp.first)), {
        "statusCode": 403,
      });

      // valid preflight
      req = await HttpClient().open("OPTIONS", "localhost", serverPort, "");
      req.headers.set("Origin", "http://somewhere.com");
      req.headers.set("Access-Control-Request-Method", "POST");
      req.headers.set(
        "Access-Control-Request-Headers",
        "accept, authorization",
      );
      resp = await req.close();

      expect(resp.statusCode, 200);
      expect(
        resp.headers.value("access-control-allow-methods"),
        "POST, PUT, DELETE, GET",
      );
      expect(json.decode(String.fromCharCodes(await resp.first)), {
        "statusCode": 200,
      });
    });

    test("willSendResponse is always called prior to Response being sent for normal requests", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.link(Always200Controller.new);
        await next.receive(req);
      });

      // normal response
      var resp = await http.get(Uri.parse("http://localhost:$serverPort"));
      expect(resp.statusCode, 200);
      expect(json.decode(resp.body), {"statusCode": 100});

      // httpresponseexception
      resp = await http.get(
        Uri.parse("http://localhost:$serverPort?q=http_response_exception"),
      );
      expect(resp.statusCode, 200);
      expect(json.decode(resp.body), {"statusCode": 400});

      // query exception
      resp = await http.get(
        Uri.parse("http://localhost:$serverPort?q=query_exception"),
      );
      expect(resp.statusCode, 200);
      expect(json.decode(resp.body), {"statusCode": 503});

      // any other exception (500)
      resp = await http.get(
        Uri.parse("http://localhost:$serverPort?q=server_error"),
      );
      expect(resp.statusCode, 200);
      expect(json.decode(resp.body), {"statusCode": 500});
    });

    test("Failure to decode request body as appropriate type is 400", () async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;
      server.map(Request.new).listen((req) async {
        final next = PassthruController();
        next.linkFunction((r) async {
          await r.body.decode<Map<String, dynamic>>();
          return Response.ok(null);
        });
        await next.receive(req);
      });

      final resp = await http.post(
        Uri.parse("http://localhost:$serverPort"),
        headers: {"content-type": "application/json"},
        body: json.encode(["a"]),
      );

      expect(resp.statusCode, 400);
    });
  });
}

class SomeObject extends Serializable {
  String? name;

  @override
  void readFromMap(dynamic any) {}

  @override
  Map<String, dynamic> asMap() {
    return {"name": name};
  }
}

class Always200Controller extends Controller {
  new() {
    policy!.allowedOrigins = ["http://somewhere.com"];
  }

  @override
  Future<RequestOrResponse> handle(Request req) async {
    final q = req.raw.uri.queryParameters["q"];
    if (q == "http_response_exception") {
      throw Response.badRequest(body: {"error": "ok"});
    } else if (q == "query_exception") {
      throw QueryException(QueryExceptionEvent.transport);
    } else if (q == "server_error") {
      throw const FormatException("whocares");
    }
    return Response(100, null, null);
  }

  @override
  void willSendResponse(Response resp) {
    final originalMap = {"statusCode": resp.statusCode};
    resp.statusCode = 200;
    resp.body = originalMap;
    resp.contentType = ContentType.json;
  }
}

class OutlierChannel extends ApplicationChannel {
  int count = 0;

  @override
  Controller get entryPoint {
    final r = Router();
    r.route("/detach").linkFunction((Request req) async {
      if (count == 0) {
        final socket = await req.raw.response.detachSocket();
        socket.destroy();

        req.toDebugString(
          includeHeaders: true,
          includeContentSize: true,
          includeRequestIP: true,
        );
      }

      count++;

      return Response.ok(null);
    });

    r.route("/closed").linkFunction((Request req) async {
      if (count == 0) {
        req.raw.response.statusCode = 200;
        await req.response.close();
      }

      count++;

      return Response.ok(null);
    });

    r.route("/closed_exception").linkFunction((Request req) async {
      await req.response.close();

      // To stop the analyzer from complaining, since it see through the bullshit of 'if (true)' and the return type would be dead code.
      if ([1].any((i) => true)) {
        throw Response.badRequest(body: {"error": "whocares"});
      }
      return Response.ok(null);
    });
    return r;
  }
}

class PrepareTailController(final Completer completer) extends Controller {
  @override
  void didAddToChannel() {
    completer.complete();
  }

  @override
  FutureOr<RequestOrResponse> handle(Request request) {
    return request;
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:conduit_core/conduit_core.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

/// Port of the server under test; bound to an OS-assigned free port.
late int serverPort;

void main() {
  final client = HttpClient();
  final fileDirectory = Directory("temp_files");
  final jsonContents = {"key": "value"};
  const cssContents = "a { color: red; }";
  const jsContents = "f() {}";
  const htmlContents = "<html><h3>Conduit</h3></html>";
  final jsonFile = File.fromUri(fileDirectory.uri.resolve("file.json"));
  final cssFile = File.fromUri(fileDirectory.uri.resolve("file.css"));
  final jsFile = File.fromUri(fileDirectory.uri.resolve("file.js"));
  final htmlFile = File.fromUri(fileDirectory.uri.resolve("file.html"));
  final indexFile = File.fromUri(fileDirectory.uri.resolve("index.html"));
  final unknownFileExtension = File.fromUri(
    fileDirectory.uri.resolve("file.unk"),
  );
  final noFileExtension = File.fromUri(fileDirectory.uri.resolve("file"));
  final sillyFileExtension = File.fromUri(
    fileDirectory.uri.resolve("file.silly"),
  );
  final subdir = Directory.fromUri(fileDirectory.uri.resolve("subdir/"));
  final subdirFile = File.fromUri(subdir.uri.resolve("index.html"));

  late HttpServer server;

  setUpAll(() async {
    fileDirectory.createSync();
    subdir.createSync();

    jsonFile.writeAsBytesSync(utf8.encode(json.encode(jsonContents)));
    htmlFile.writeAsBytesSync(utf8.encode(htmlContents));
    unknownFileExtension.writeAsBytesSync(utf8.encode(htmlContents));
    noFileExtension.writeAsBytesSync(utf8.encode(htmlContents));
    indexFile.writeAsBytesSync(utf8.encode(htmlContents));
    subdirFile.writeAsBytesSync(utf8.encode(htmlContents));
    sillyFileExtension.writeAsBytesSync(utf8.encode(htmlContents));
    cssFile.writeAsBytesSync(utf8.encode(cssContents));
    jsFile.writeAsBytesSync(utf8.encode(jsContents));

    final cachingController = FileController("temp_files")
      ..addCachePolicy(
        const CachePolicy(requireConditionalRequest: true),
        (path) => path.endsWith(".html"),
      )
      ..addCachePolicy(
        const CachePolicy(expirationFromNow: Duration(seconds: 31536000)),
        (path) => [
          ".jpg",
          ".js",
          ".png",
          ".css",
          ".jpeg",
          ".ttf",
          ".eot",
          ".woff",
          ".otf",
        ].any((suffix) => path.endsWith(suffix)),
      );

    final router = Router()
      ..route("/files/*").link(() => FileController("temp_files"))
      ..route("/redirect/*").link(
        () => FileController(
          "temp_files",
          onFileNotFound: (c, r) async {
            return Response.ok({"k": "v"});
          },
        ),
      )
      ..route("/cache/*").link(() => cachingController)
      ..route("/silly/*").link(
        () => FileController("temp_files")
          ..setContentTypeForExtension(
            "silly",
            ContentType("text", "html", charset: "utf-8"),
          ),
      );
    router.didAddToChannel();

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

    serverPort = server.port;
    server.map(Request.new).listen(router.receive);
  });

  tearDownAll(() {
    fileDirectory.deleteSync(recursive: true);
    client.close(force: true);
    server.close(force: true);
  });

  test("Can serve json file", () async {
    final response = await getFile("/file.json");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "application/json; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(json.decode(response.body), jsonContents);
  });

  test("Can serve html file", () async {
    final response = await getFile("/file.html");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("Missing files returns 404", () async {
    final response = await getFile("/file.foobar");
    expect(response.headers["last-modified"], isNull);
    expect(response.headers["cache-control"], isNull);
    expect(response.headers["content-type"], "text/html; charset=utf-8");

    expect(response.statusCode, 404);
    expect(response.body, contains("<html>"));
  });

  test("If 404 response to request without Accept: text/html, do not include HTML body", () async {
    final response = await getFile(
      "/file.foobar",
      headers: {HttpHeaders.acceptHeader: "text/plain"},
    );
    expect(response.headers["last-modified"], isNull);
    expect(response.headers["cache-control"], isNull);
    expect(response.headers["content-type"], isNull);

    expect(response.statusCode, 404);
    expect(response.body, isEmpty);
  });

  test("Unknown extension-content type is application/octet-stream", () async {
    final response = await getFile("/file.unk");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "application/octet-stream");
    expect(response.headers["content-encoding"], isNull);
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("No file extension is application/octet-stream", () async {
    final response = await getFile("/file");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "application/octet-stream");
    expect(response.headers["content-encoding"], isNull);
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);

    expect(response.body, htmlContents);
  });

  test("If no file specified, serve index.html", () async {
    final response = await getFile("/");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);

    expect(response.body, htmlContents);
  });

  test("Serve out of subdir", () async {
    final response = await getFile("/subdir/index.html");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("Subdir with trailing/ serves index.html", () async {
    final response = await getFile("/subdir/");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("Attempt to reference file as directory yields 404", () async {
    final response = await getFile("/index.html/");
    expect(response.statusCode, 404);
  });

  test("Subdir without trailing/ serves index.html", () async {
    final response = await getFile("/subdir");
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("Can add extension", () async {
    final response = await http.get(
      Uri.parse("http://localhost:$serverPort/silly/file.silly"),
    );
    expect(response.statusCode, 200);
    expect(response.headers["content-type"], "text/html; charset=utf-8");
    expect(response.headers["content-encoding"], "gzip");
    expect(response.headers["transfer-encoding"], "chunked");
    expect(response.headers["cache-control"], isNull);
    expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
    expect(response.body, htmlContents);
  });

  test("Client connection closed before data is sent still shuts down stream", () async {
    final socket = await Socket.connect("localhost", serverPort);
    const request =
        "GET /files/file.html HTTP/1.1\r\nConnection: keep-alive\r\nHost: localhost\r\n\r\n";
    socket.add(request.codeUnits);
    await socket.flush();
    socket.destroy();

    final response = await getFile("/file.html");
    expect(response.statusCode, 200);
    expect(response.body, htmlContents);

    expect(serverHasNoMoreConnections(server), completes);
  });

  test("Provide onFileNotFound provides another response", () async {
    final response = await http.get(
      Uri.parse("http://localhost:$serverPort/redirect/jkasdjlkasjdksadj"),
    );
    expect(response.statusCode, 200);
    expect(json.decode(response.body), {"k": "v"});
  });

  group("Path traversal", () {
    final secret = File.fromUri(
      Directory.current.uri.resolve("file_controller_secret.txt"),
    );
    setUpAll(() => secret.writeAsStringSync("SECRET"));
    tearDownAll(() {
      if (secret.existsSync()) secret.deleteSync();
    });

    // Raw request targets: package:http would normalize some of these.
    Future<(int, String)> rawGet(String target) async {
      final req = await client.openUrl(
        "GET",
        Uri.parse("http://localhost:$serverPort$target"),
      );
      final res = await req.close();
      return (res.statusCode, await res.transform(utf8.decoder).join());
    }

    for (final target in [
      "/files/..%2ffile_controller_secret.txt",
      "/files/%2e%2e%2ffile_controller_secret.txt",
      "/files/%2e%2e/file_controller_secret.txt",
      "/files/subdir/..%2f..%2ffile_controller_secret.txt",
      "/files/..%5cfile_controller_secret.txt",
      "/files/%2fetc%2fhostname",
      "/files/%2f%2fetc%2fhostname",
      "/files/..%2f..%2f..%2f..%2f..%2f..%2fetc%2fhostname",
      "/files/.%2f..%2ffile_controller_secret.txt",
      "/files/file.json%00.html",
      "/redirect/..%2ffile_controller_secret.txt",
    ]) {
      test("$target does not escape the served directory", () async {
        final (status, body) = await rawGet(target);
        expect(body, isNot(contains("SECRET")));
        if (target.startsWith("/files/")) {
          expect(status, 404);
        }
      });
    }

    test(
      "Encoded separators inside the served directory still resolve",
      () async {
        final (status, body) = await rawGet("/files/subdir%2findex.html");
        expect(status, 200);
        expect(body, htmlContents);
      },
    );

    test("resolveRequestPath rejects escapes and keeps paths in the root", () {
      final c = FileController("temp_files");
      expect(c.resolveRequestPath("../x"), isNull);
      expect(c.resolveRequestPath("a/../../x"), isNull);
      expect(c.resolveRequestPath("a/./b"), isNull);
      expect(c.resolveRequestPath("a\\..\\x"), isNull);
      expect(c.resolveRequestPath("a\u0000b"), isNull);
      expect(
        c.resolveRequestPath("/etc/passwd"),
        endsWith("etc${Platform.pathSeparator}passwd"),
      );
      expect(
        c.resolveRequestPath("/etc/passwd"),
        startsWith(Directory("temp_files").absolute.path),
      );
      expect(c.resolveRequestPath(null), Directory("temp_files").absolute.path);
    });
  });

  test('Only serves links whose targets remain inside the root', () async {
    final outside = Directory.systemTemp.createTempSync('conduit-static-');
    addTearDown(() => outside.deleteSync(recursive: true));
    final other = File.fromUri(outside.uri.resolve('index.html'))
      ..writeAsStringSync('private');
    Link.fromUri(fileDirectory.uri.resolve('outside')).createSync(other.path);
    Link.fromUri(fileDirectory.uri.resolve('folder')).createSync(outside.path);
    Link.fromUri(fileDirectory.uri.resolve('inside'))
        .createSync(htmlFile.absolute.path);
    expect((await getFile('/outside')).statusCode, 404);
    expect((await getFile('/folder/')).statusCode, 404);
    expect((await getFile('/inside')).body, htmlContents);
  }, skip: Platform.isWindows ? 'Symlink creation requires privileges' : false);

  group("Default caching", () {
    test("Uncached file has no cache-control", () async {
      final response = await getCacheableFile("/file.json");
      expect(response.statusCode, 200);
      expect(
        response.headers["content-type"],
        "application/json; charset=utf-8",
      );
      expect(response.headers["content-encoding"], "gzip");
      expect(response.headers["transfer-encoding"], "chunked");
      expect(response.headers["cache-control"], isNull);
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(json.decode(response.body), jsonContents);
    });

    test("HTML file has no-cache", () async {
      final response = await getCacheableFile("/file.html");
      expect(response.statusCode, 200);
      expect(response.headers["content-type"], "text/html; charset=utf-8");
      expect(response.headers["content-encoding"], "gzip");
      expect(response.headers["transfer-encoding"], "chunked");
      expect(response.headers["cache-control"], "public, no-cache");
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(response.body, htmlContents);
    });

    test("Fetch file with If-Modified-Since before last modified date, returns file", () async {
      final response = await getCacheableFile(
        "/file.html",
        ifModifiedSince: DateTime(2000),
      );
      expect(response.statusCode, 200);
      expect(response.headers["content-type"], "text/html; charset=utf-8");
      expect(response.headers["content-encoding"], "gzip");
      expect(response.headers["transfer-encoding"], "chunked");
      expect(response.headers["cache-control"], "public, no-cache");
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(response.body, htmlContents);
    });

    test("Fetch file with If-Modified-Since after last modified date, returns 304 with no body", () async {
      final response = await getCacheableFile(
        "/file.html",
        ifModifiedSince: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(response.statusCode, 304);
      expect(response.headers["content-type"], isNull);
      expect(response.headers["content-encoding"], isNull);
      expect(response.headers["transfer-encoding"], isNull);
      expect(response.headers["cache-control"], "public, no-cache");
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(response.body.isEmpty, true);
    });

    test("JS file has large max-age", () async {
      final response = await getCacheableFile("/file.js");
      expect(response.statusCode, 200);
      expect(
        response.headers["content-type"],
        "application/javascript; charset=utf-8",
      );
      expect(response.headers["content-encoding"], "gzip");
      expect(response.headers["transfer-encoding"], "chunked");
      expect(response.headers["cache-control"], "public, max-age=31536000");
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(response.body, jsContents);
    });

    test("CSS file has large max-age", () async {
      final response = await getCacheableFile("/file.css");
      expect(response.statusCode, 200);
      expect(response.headers["content-type"], "text/css; charset=utf-8");
      expect(response.headers["content-encoding"], "gzip");
      expect(response.headers["transfer-encoding"], "chunked");
      expect(response.headers["cache-control"], "public, max-age=31536000");
      expect(HttpDate.parse(response.headers["last-modified"]!), isNotNull);
      expect(response.body, cssContents);
    });
  });
}

Future<http.Response> getFile(
  String path, {
  Map<String, String>? headers,
}) async {
  return http.get(
    Uri.parse("http://localhost:$serverPort/files$path"),
    headers: headers,
  );
}

Future<http.Response> getCacheableFile(
  String path, {
  DateTime? ifModifiedSince,
}) async {
  if (ifModifiedSince == null) {
    return http.get(Uri.parse("http://localhost:$serverPort/cache$path"));
  }

  return http.get(
    Uri.parse("http://localhost:$serverPort/cache$path"),
    headers: {
      HttpHeaders.ifModifiedSinceHeader: HttpDate.format(ifModifiedSince),
    },
  );
}

Future serverHasNoMoreConnections(HttpServer server) async {
  if (server.connectionsInfo().total == 0) {
    return null;
  }

  await Future.delayed(const Duration(milliseconds: 100));

  return serverHasNoMoreConnections(server);
}

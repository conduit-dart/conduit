import 'harness/app.dart';

void main() {
  final harness = Harness()..install();

  setUp(() async {
    await harness.addClient(
      "com.wildfire.web",
      secret: "s3cret",
      redirectUri: "https://wildfire.example/callback",
    );
  });

  tearDown(() async {
    await harness.resetData();
  });

  test("Login page escapes request parameters", () async {
    final response = await harness.agent!.get(
      "/auth/form",
      query: {
        "client_id": "com.wildfire.web",
        "response_type": "code",
        "state": "\"><script>alert(1)</script>",
      },
    );

    expect(response, hasStatus(200));
    expect(response!.body.as<String>(), isNot(contains("<script>")));
    expect(response.headers.value("x-frame-options"), "DENY");
  });

  test("Unknown client gets no login page", () async {
    final response = await harness.agent!.get(
      "/auth/form",
      query: {"client_id": "nope", "response_type": "code"},
    );

    expect(response, hasStatus(400));
  });
}

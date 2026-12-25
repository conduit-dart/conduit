import 'dart:io';

import 'package:test/test.dart';

// The db_and_auth template ships this renderer into generated apps; test it
// in place so a regression is caught before `conduit create` copies it.
// ignore: avoid_relative_lib_imports
import '../templates/db_and_auth/lib/utility/html_template.dart';

void main() {
  final loginPage = File("templates/db_and_auth/web/login.html").absolute.path;

  test("Template variables are HTML-escaped", () async {
    final html = await HTMLRenderer().renderHTML(loginPage, {
      "path": "/auth/form",
      "response_type": "code",
      "client_id": "app\"><img src=x onerror=alert(1)>",
      "state": "\"><script>alert(document.forms[0].password.value)</script>",
    });

    expect(html, isNot(contains("<script>")));
    expect(html, isNot(contains("<img")));
    expect(
      html,
      contains(
        'value="&quot;&gt;&lt;script&gt;alert(document.forms[0].password.value)&lt;&#47;script&gt;"',
      ),
    );
  });

  test("Missing values render empty, not 'null'", () async {
    final html = await HTMLRenderer().renderHTML(loginPage, {
      "path": "/auth/form",
      "response_type": "code",
      "client_id": "app",
    });
    expect(html, contains('name="state" value=""'));
  });
}

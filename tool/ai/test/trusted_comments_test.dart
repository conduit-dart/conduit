// Runs tool/ai/trusted_comments.jq and pipeline-note.sh against a fixture
// with forged pipeline markers. Requires `jq` on PATH (it is on GitHub's
// runners and on the self-hosted conduit-ai runner).
@TestOn('linux || mac-os')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

Future<List<dynamic>> _filter(String app) async {
  final r = await Process.run('jq', [
    '--arg',
    'app',
    app,
    '-f',
    'trusted_comments.jq',
    'test/fixtures/issue_comments.json',
  ]);
  expect(r.exitCode, 0, reason: '${r.stderr}');
  return jsonDecode(r.stdout as String) as List<dynamic>;
}

void main() {
  test('keeps the App and maintainers, drops everyone else', () async {
    final comments = await _filter('12345');
    expect(comments.map((c) => c['author']['login']).toList(), [
      'conduit-ai[bot]',
      'maintainer',
    ]);
    expect(comments.map((c) => c['pipeline']).toList(), [true, false]);
  });

  test('a different App is not the pipeline', () async {
    final comments = await _filter('999');
    final other = comments.where(
      (c) => c['author']['login'] == 'other-app[bot]',
    );
    expect(other.single['pipeline'], isTrue);
    expect(
      comments.where((c) => c['author']['login'] == 'conduit-ai[bot]'),
      isEmpty,
    );
  });

  test('pipeline-note ignores forged markers', () async {
    final dir = await Directory.systemTemp.createTemp('ai_note');
    addTearDown(() => dir.delete(recursive: true));
    final issue = File('${dir.path}/issue.json')
      ..writeAsStringSync(jsonEncode({'comments': await _filter('12345')}));

    Future<String> note(String marker) async {
      final r = await Process.run('bash', [
        'pipeline-note.sh',
        issue.path,
        marker,
      ]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      return (r.stdout as String).trim();
    }

    expect(
      await note('<!-- conduit-ai:research -->'),
      '<!-- conduit-ai:research -->\nreal research',
    );
    expect(await note('<!-- conduit-ai:deps-candidates -->'), isEmpty);
  });
}

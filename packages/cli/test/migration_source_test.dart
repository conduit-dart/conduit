// Unit tests for `MigrationSource.fromFile`. The factory parses a
// migration file, locates the single `extends Migration` class, and
// produces a `MigrationSource` with a hashed-name copy of its source.
//
// Regression: github.com/conduit-dart/conduit/issues/213 — adding a
// docstring to the migration class made the offset arithmetic
// over-run `klass.toSource()` and threw RangeError.
import 'dart:io';

import 'package:conduit/src/migration_source.dart';
import 'package:test/test.dart';

late Directory tmp;

Uri _writeMigration(String content, {String? name}) {
  final file = File.fromUri(
    tmp.uri.resolve(name ?? '${DateTime.now().microsecondsSinceEpoch}.dart'),
  );
  file.writeAsStringSync(content);
  return file.uri;
}

void main() {
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('conduit_migration_source_');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  group('migration version', () {
    MigrationSource fromPath(String path) => MigrationSource.fromMap({
      'originalName': 'Migration10',
      'name': 'M10',
      'source': null,
      'uri': path,
    });

    test('parses a stored path with a literal hash in the directory', () {
      final path = [
        tmp.path,
        'project #1',
        '00000010_example.migration.dart',
      ].join(Platform.pathSeparator);

      expect(fromPath(path).versionNumber, 10);
    });

    test('rejects a literal percent escape in the version prefix', () {
      final path = [
        tmp.path,
        '%30.migration.dart',
      ].join(Platform.pathSeparator);

      expect(() => fromPath(path).versionNumber, throwsFormatException);
    });

    test('reads an explicitly stored file URI with an escaped version', () {
      const fileUri =
          'file:///C:/project%20%231/migrations/%31%30.migration.dart';

      expect(fromPath(fileUri).versionNumber, 10);
    });

    const windowsPaths = [
      r'C:\Users\rankd\project #1\migrations\00000010_example.migration.dart',
      r'\\server\share\project #1\migrations\00000010.migration.dart',
    ];

    test('reads the numeric prefix from Windows drive and UNC file URIs', () {
      for (final path in windowsPaths) {
        final uri = Uri.file(path, windows: true);
        expect(MigrationSource.versionNumberFromUri(uri), 10);
      }
    });

    test('parses stored Windows drive and UNC paths', () {
      for (final path in windowsPaths) {
        expect(fromPath(path).versionNumber, 10);
      }
    }, skip: Platform.isWindows ? null : 'Requires the Dart VM on Windows');
  });

  test('parses a plain migration class', () {
    final uri = _writeMigration('''
import 'dart:async';
import 'package:conduit_core/conduit_core.dart';

class Migration1 extends Migration {
  @override
  Future upgrade() async {}
  @override
  Future downgrade() async {}
  @override
  Future seed() async {}
}
''', name: '00000010_example.migration.dart');

    final src = MigrationSource.fromFile(uri);
    expect(src.asMap()['uri'], uri.toFilePath());
    expect(MigrationSource.fromMap(src.asMap()).versionNumber, 10);
    expect(src.originalName, equals('Migration1'));
    expect(src.source, isNot(contains('Migration1 extends')));
    expect(src.source, contains('${src.name} extends'));
  });

  test('parses a migration class with a doc-comment (regression #213)', () {
    final uri = _writeMigration('''
import 'dart:async';
import 'package:conduit_core/conduit_core.dart';

/// A nicely documented migration that adds users.
///
/// Multi-line doc comments used to throw RangeError because the
/// offset math in `MigrationSource.fromFile` confused file offsets
/// with `klass.toSource()` offsets.
class Migration1 extends Migration {
  @override
  Future upgrade() async {}
  @override
  Future downgrade() async {}
  @override
  Future seed() async {}
}
''');

    // The bug manifested as RangeError thrown from `String.substring`.
    final src = MigrationSource.fromFile(uri);
    expect(src.originalName, equals('Migration1'));
    expect(src.source, isNot(contains('class Migration1 ')));
    expect(src.source, contains('class ${src.name} '));
  });

  test('parses a migration class with regular line comments above', () {
    final uri = _writeMigration('''
import 'dart:async';
import 'package:conduit_core/conduit_core.dart';

// One-line non-doc comment.
// Another one.
class Migration1 extends Migration {
  @override
  Future upgrade() async {}
  @override
  Future downgrade() async {}
  @override
  Future seed() async {}
}
''');

    final src = MigrationSource.fromFile(uri);
    expect(src.originalName, equals('Migration1'));
  });

  test('throws when the file has no Migration subclass', () {
    final uri = _writeMigration('''
class NotAMigration {}
''');
    expect(() => MigrationSource.fromFile(uri), throwsStateError);
  });
}

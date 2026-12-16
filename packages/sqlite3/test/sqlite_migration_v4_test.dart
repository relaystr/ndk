import 'dart:io';

import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_sqlite3/ndk_sqlite3.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('v3 -> v4 rebuilds the folded tag index byte for byte', () async {
    final dir = Directory.systemTemp.createTempSync('ndk_sqlite3_v4');
    final path = '${dir.path}/cache.sqlite';
    final event = Nip01Event(
      pubKey: 'a' * 64,
      kind: 30023,
      tags: [
        ['d', 'Article-A'],
      ],
      content: '',
      createdAt: 1,
    );

    final first = SqliteCacheManager.open(path);
    await first.saveEvent(event);
    await first.close();

    final raw = sqlite3.open(path);
    // Simulate the folded index and schema version the previous build wrote.
    raw.execute('UPDATE event_tags SET value = lower(trim(value))');
    raw.execute('PRAGMA user_version = 3');
    raw.close();

    final second = SqliteCacheManager.open(path);
    expect(
      (await second.loadEvents(
        tags: {
          'd': ['Article-A'],
        },
      )).map((e) => e.id),
      [event.id],
    );
    expect(
      await second.loadEvents(
        tags: {
          'd': ['article-a'],
        },
      ),
      isEmpty,
    );
    await second.close();
    dir.deleteSync(recursive: true);
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:{{APP_PACKAGE}}/core/storage/local_store.dart';

import '../test_helpers.dart';

/// Pattern for unit tests: build a container on fresh storage, act, then
/// check both the result and what was saved.
void main() {
  test('JSON values round-trip', () async {
    final container = await makeContainer();
    final store = container.read(localStoreProvider);

    await store.writeJson('example.v1', [
      {'id': '1', 'title': 'First'},
    ]);

    expect(store.readJson('example.v1'), [
      {'id': '1', 'title': 'First'},
    ]);
  });

  test('missing or unreadable JSON reads as null', () async {
    final container = await makeContainer(stored: {'broken.v1': '{not json'});
    final store = container.read(localStoreProvider);

    expect(store.readJson('missing.v1'), isNull);
    expect(store.readJson('broken.v1'), isNull);
  });

  test('clearAll removes every value', () async {
    final container = await makeContainer(stored: {'a': 'x', 'b': 'y'});
    final store = container.read(localStoreProvider);

    await store.clearAll();

    expect(store.readString('a'), isNull);
    expect(store.readString('b'), isNull);
  });
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk_demo/network/network_page.dart';
import 'package:ndk_demo/network/network_settings.dart';

const _key = 'ndk_demo_network_settings';
const _store = NetworkSettingsStore(FlutterSecureStorage());

class _BrokenStorage extends FlutterSecureStorage {
  const _BrokenStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw StateError('locked');

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw StateError('locked');
}

void main() {
  test('uses the engine unless something else was saved', () async {
    for (final saved in [null, 'not json', '[]', '{"usePipelines":"yes"}']) {
      FlutterSecureStorage.setMockInitialValues({_key: ?saved});
      expect(await _store.load(), const NetworkSettings());
    }
    expect(
      await const NetworkSettingsStore(_BrokenStorage()).load(),
      const NetworkSettings(),
    );
    expect(const NetworkSettings().createGossip(), isNull);
  });

  test('restores what was saved', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const settings = NetworkSettings(
      usePipelines: true,
      keepRelays: true,
      useSuggestedRelays: true,
    );

    await _store.save(settings);

    expect(await _store.load(), settings);
    expect(settings.createGossip(), isNotNull);
  });

  testWidgets('saves the choice and asks for a restart', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkPage(active: NetworkSettings(), store: _store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('The app now runs on the engine.'), findsOneWidget);
    expect(find.textContaining('Restart'), findsNothing);

    await tester.tap(find.text('Try relays that tags suggest'));
    await tester.pumpAndSettle();
    expect(await _store.load(), const NetworkSettings());

    await tester.tap(find.text('Pipelines with gossip'));
    await tester.pumpAndSettle();
    expect(find.text('Restart to apply your changes'), findsOneWidget);
    expect(find.text('The app now runs on the engine.'), findsOneWidget);
    await tester.tap(find.text('Try relays that tags suggest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chosen for each request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kept between requests').last);
    await tester.pumpAndSettle();
    expect(
      await _store.load(),
      const NetworkSettings(
        usePipelines: true,
        keepRelays: true,
        useSuggestedRelays: true,
      ),
    );
  });

  testWidgets('keeps the old choice when it cannot be saved', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkPage(
          active: NetworkSettings(),
          store: NetworkSettingsStore(_BrokenStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pipelines with gossip'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not save this'), findsOneWidget);
    expect(find.textContaining('Restart'), findsNothing);
  });
}

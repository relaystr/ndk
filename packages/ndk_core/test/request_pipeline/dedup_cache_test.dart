import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/dedup_cache.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:test/test.dart';

void main() {
  Nip01Event ev(String content) =>
      Nip01Event(pubKey: 'a' * 64, kind: 1, tags: const [], content: content);

  test('suppresses duplicate event id from different sources by default', () {
    final dedup = RequestDedupCache();
    final e = ev('x');
    final out1 = dedup.accept(e, const EventProvenance(source: 'cache'));
    final out2 = dedup.accept(e, const EventProvenance(source: 'wss://r1'));
    expect(out1, hasLength(1));
    expect(out2, isEmpty);
  });

  test('re-emits on additional source when enabled', () {
    final dedup = RequestDedupCache(reEmitOnAdditionalSource: true);
    final e = ev('x');
    final out1 = dedup.accept(e, const EventProvenance(source: 'cache'));
    final out2 = dedup.accept(e, const EventProvenance(source: 'wss://r1'));
    final out3 = dedup.accept(
      e,
      const EventProvenance(source: 'wss://r1'),
    ); // same source again
    expect(out1, hasLength(1));
    expect(out2, hasLength(1));
    expect(out3, isEmpty);
  });

  test('a forged copy with the same id but a different signature is not '
      'suppressed', () {
    final dedup = RequestDedupCache();
    final genuine = ev('x');
    final forged = genuine.copyWith(sig: 'f' * 128);
    final out1 = dedup.accept(
      forged,
      const EventProvenance(source: 'wss://forged'),
    );
    final out2 = dedup.accept(
      genuine,
      const EventProvenance(source: 'wss://genuine'),
    );
    expect(out1, hasLength(1));
    expect(out2, hasLength(1));
  });
}

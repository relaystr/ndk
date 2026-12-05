import '../../entities/filter.dart';
import '../../entities/nip_01_event.dart';

/// Abstraction over local cache lookup to keep pipeline testable.
abstract class RequestCacheReader {
  Future<List<Nip01Event>> findMatching(Filter filter);
}

import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:test/test.dart';

const _selfPackage = 'package:ndk_core/';

const _ioLibraries = [
  'dart:io',
  'package:http/',
  'package:web/',
  'package:web_socket_channel/',
];

const _knownUpwardImports = {
  'domain_layer/entities/account.dart -> domain_layer/repositories/event_signer.dart',
  'domain_layer/entities/nip_01_utils.dart -> data_layer/models/nip_01_event_model.dart',
  'domain_layer/entities/relay_connectivity.dart -> domain_layer/repositories/nostr_transport.dart',
  'domain_layer/entities/relay_info.dart -> data_layer/data_sources/http_request.dart',
  'domain_layer/entities/relay_info.dart -> data_layer/repositories/relay_info_http_impl.dart',
  'domain_layer/entities/wallet/wallet_provider.dart -> domain_layer/usecases/nwc/responses/pay_invoice_response.dart',
  'domain_layer/entities/wallet/wallet_provider.dart -> domain_layer/usecases/nwc/responses/pay_response.dart',
  'domain_layer/entities/wallet/wallet_provider.dart -> domain_layer/usecases/nwc/responses/receive_response.dart',
  'domain_layer/usecases/request_pipeline/pipeline_connection_pool.dart -> data_layer/models/request_pipeline/request_pipeline_models.dart',
  'domain_layer/usecases/request_pipeline/pipeline_coordinator.dart -> data_layer/models/request_pipeline/request_pipeline_models.dart',
  'shared/decode_nostr_msg/decode_nostr_msg.dart -> domain_layer/entities/nip_01_event.dart',
  'shared/decode_nostr_msg/decode_nostr_msg.dart -> domain_layer/entities/nostr_message_raw.dart',
  'shared/nips/nip01/client_msg.dart -> data_layer/models/nip_01_event_model.dart',
  'shared/nips/nip01/client_msg.dart -> domain_layer/entities/filter.dart',
  'shared/nips/nip01/client_msg.dart -> domain_layer/entities/nip_01_event.dart',
  'shared/nips/nip13/nip13.dart -> domain_layer/entities/nip_01_event.dart',
  'shared/nips/nip19/nip19.dart -> domain_layer/entities/naddr.dart',
  'shared/nips/nip19/nip19.dart -> domain_layer/entities/nevent.dart',
  'shared/nips/nip19/nip19.dart -> domain_layer/entities/nprofile.dart',
  'shared/nips/nip19/nip19_decoder.dart -> domain_layer/entities/naddr.dart',
  'shared/nips/nip19/nip19_decoder.dart -> domain_layer/entities/nevent.dart',
  'shared/nips/nip19/nip19_decoder.dart -> domain_layer/entities/nprofile.dart',
};

const _knownDomainIoImports = {
  'domain_layer/entities/relay_info.dart -> package:http/http.dart',
};

const _knownCyclicImports = {
  'data_layer/models/nip_01_event_model.dart -> domain_layer/entities/nip_01_event.dart',
  'data_layer/repositories/relay_info_http_impl.dart -> domain_layer/entities/relay_info.dart',
  'data_layer/repositories/relay_info_http_impl.dart -> domain_layer/repositories/relay_info_repo.dart',
  'domain_layer/entities/ndk_request.dart -> domain_layer/entities/relay_set.dart',
  'domain_layer/entities/nip_01_event.dart -> domain_layer/entities/nip_01_utils.dart',
  'domain_layer/entities/nip_01_utils.dart -> data_layer/models/nip_01_event_model.dart',
  'domain_layer/entities/nip_01_utils.dart -> domain_layer/entities/nip_01_event.dart',
  'domain_layer/entities/nip_01_utils.dart -> shared/nips/nip13/nip13.dart',
  'domain_layer/entities/relay_info.dart -> data_layer/repositories/relay_info_http_impl.dart',
  'domain_layer/entities/relay_set.dart -> domain_layer/entities/request_state.dart',
  'domain_layer/entities/request_state.dart -> domain_layer/entities/ndk_request.dart',
  'domain_layer/repositories/relay_info_repo.dart -> domain_layer/entities/relay_info.dart',
  'shared/nips/nip13/nip13.dart -> domain_layer/entities/nip_01_event.dart',
  'src/web_socket_client/src/backoff/binary_exponential_backoff.dart -> src/web_socket_client/web_socket_client.dart',
  'src/web_socket_client/src/backoff/constant_backoff.dart -> src/web_socket_client/web_socket_client.dart',
  'src/web_socket_client/src/backoff/linear_backoff.dart -> src/web_socket_client/web_socket_client.dart',
  'src/web_socket_client/src/connection.dart -> src/web_socket_client/web_socket_client.dart',
  'src/web_socket_client/src/web_socket.dart -> src/web_socket_client/src/connection.dart',
  'src/web_socket_client/src/web_socket.dart -> src/web_socket_client/web_socket_client.dart',
  'src/web_socket_client/web_socket_client.dart -> src/web_socket_client/src/backoff/binary_exponential_backoff.dart',
  'src/web_socket_client/web_socket_client.dart -> src/web_socket_client/src/backoff/constant_backoff.dart',
  'src/web_socket_client/web_socket_client.dart -> src/web_socket_client/src/backoff/linear_backoff.dart',
  'src/web_socket_client/web_socket_client.dart -> src/web_socket_client/src/connection.dart',
  'src/web_socket_client/web_socket_client.dart -> src/web_socket_client/src/web_socket.dart',
};

void main() {
  group('ndk_core dependency rule', () {
    final directives = _readDirectives(_libDirectory());
    final graph = {
      for (final MapEntry(key: from, value: uris) in directives.entries)
        from: {for (final uri in uris) ?_resolve(from, uri)},
    };

    test('every library sits in a layer', () {
      expect(
        directives.keys.where((path) => _layerRank(path) == null),
        isEmpty,
      );
    });

    test('imports only point down the layers', () {
      final upward = {
        for (final MapEntry(key: from, value: targets) in graph.entries)
          for (final target in targets)
            if ((_layerRank(target) ?? 0) > (_layerRank(from) ?? 0))
              '$from -> $target',
      };
      _expectAllowlisted(upward, _knownUpwardImports);
    });

    test('the domain imports no I/O library', () {
      final io = {
        for (final MapEntry(key: from, value: uris) in directives.entries)
          if (from.startsWith('domain_layer/'))
            for (final uri in uris)
              if (_ioLibraries.any(uri.startsWith)) '$from -> $uri',
      };
      _expectAllowlisted(io, _knownDomainIoImports);
    });

    test('imports form no cycle', () {
      _expectAllowlisted(_cyclicImports(graph), _knownCyclicImports);
    });
  });

  group('dependency rule checker', () {
    test('only directive URIs are read', () {
      const source = """
import 'a.dart' if (dart.library.io) 'b.dart';
export 'c.dart' show C;

const text = '''
import 'string.dart';
''';
/*
import 'comment.dart';
*/
""";
      expect(_directiveUris(source), ['a.dart', 'b.dart', 'c.dart']);
    });

    test('every import inside a cycle counts', () {
      expect(
        _cyclicImports({
          'a': {'b'},
          'b': {'a', 'c'},
          'c': {'a', 'd'},
        }),
        {'a -> b', 'b -> a', 'b -> c', 'c -> a'},
      );
    });
  });
}

Directory _libDirectory() {
  final barrel = Isolate.resolvePackageUriSync(
    Uri.parse('${_selfPackage}ndk_core.dart'),
  );
  if (barrel == null) {
    throw StateError('$_selfPackage cannot be resolved');
  }
  return File.fromUri(barrel).parent;
}

Map<String, List<String>> _readDirectives(Directory lib) => {
  for (final file in lib.listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart'))
      file.uri.path.substring(lib.uri.path.length): _directiveUris(
        file.readAsStringSync(),
      ),
};

List<String> _directiveUris(String source) => [
  for (final directive in parseString(
    content: source,
  ).unit.directives.whereType<NamespaceDirective>()) ...[
    ?directive.uri.stringValue,
    for (final configuration in directive.configurations)
      ?configuration.uri.stringValue,
  ],
];

String? _resolve(String from, String uri) {
  if (uri.startsWith(_selfPackage)) return uri.substring(_selfPackage.length);
  if (Uri.parse(uri).hasScheme) return null;
  return Uri.parse(from).resolve(uri).path;
}

int? _layerRank(String path) => switch (path.split('/')) {
  ['shared' || 'config' || 'src', ...] => 0,
  ['domain_layer', 'entities', ...] => 1,
  ['domain_layer', 'repositories', ...] => 2,
  ['domain_layer', 'usecases', ...] => 3,
  ['data_layer', ...] => 4,
  ['ndk_core.dart'] => 5,
  _ => null,
};

List<Set<String>> _cycles(Map<String, Set<String>> graph) {
  final index = <String, int>{};
  final stack = <String>[];
  final onStack = <String>{};
  final cycles = <Set<String>>[];

  int visit(String node) {
    final order = index.length;
    index[node] = order;
    var low = order;
    stack.add(node);
    onStack.add(node);
    for (final next in graph[node] ?? const <String>{}) {
      final nextOrder = index[next];
      if (nextOrder == null) {
        low = min(low, visit(next));
      } else if (onStack.contains(next)) {
        low = min(low, nextOrder);
      }
    }
    if (low == order) {
      final component = <String>{};
      String member;
      do {
        member = stack.removeLast();
        onStack.remove(member);
        component.add(member);
      } while (member != node);
      if (component.length > 1 || (graph[node]?.contains(node) ?? false)) {
        cycles.add(component);
      }
    }
    return low;
  }

  for (final node in graph.keys) {
    if (!index.containsKey(node)) visit(node);
  }
  return cycles;
}

Set<String> _cyclicImports(Map<String, Set<String>> graph) => {
  for (final cycle in _cycles(graph))
    for (final from in cycle)
      for (final to in graph[from] ?? const <String>{})
        if (cycle.contains(to)) '$from -> $to',
};

void _expectAllowlisted(Set<String> found, Set<String> allowlist) {
  expect(found.difference(allowlist), isEmpty, reason: 'new violations');
  expect(
    allowlist.difference(found),
    isEmpty,
    reason: 'fixed, remove them from the allowlist in this test',
  );
}

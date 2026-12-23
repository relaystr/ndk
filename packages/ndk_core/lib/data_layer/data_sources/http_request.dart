import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:rxdart/rxdart.dart';

bool _isSuccessStatus(int statusCode) => statusCode >= 200 && statusCode < 300;

/// Exception thrown when an HTTP request completes with a non-2xx status code.
class HttpRequestException implements Exception {
  final int statusCode;
  final String body;
  final String url;

  /// response headers, names in lowercase
  final Map<String, String> headers;

  const HttpRequestException({
    required this.statusCode,
    required this.body,
    required this.url,
    this.headers = const {},
  });

  @override
  String toString() => "error fetching STATUS: $statusCode, $body, Link: $url";
}

/// Exception thrown when a response body is larger than the caller allowed.
class HttpResponseTooLargeException implements Exception {
  /// largest body the caller allowed, in bytes
  final int maxBytes;

  /// size the server announced, null when it announced none. It can be wrong
  final int? contentLength;
  final String url;

  const HttpResponseTooLargeException({
    required this.maxBytes,
    required this.url,
    this.contentLength,
  });

  @override
  String toString() =>
      "response larger than $maxBytes bytes, "
      "announced: ${contentLength ?? 'unknown'}, Link: $url";
}

/// Upload progress information
class UploadProgress {
  final int sentBytes;
  final int totalBytes;
  final bool isComplete;
  final http.Response? response;
  final Object? error;

  UploadProgress({
    required this.sentBytes,
    required this.totalBytes,
    this.isComplete = false,
    this.response,
    this.error,
  });

  double get progress => totalBytes > 0 ? sentBytes / totalBytes : 0;
  double get percentage => progress * 100;
}

/// Data source for making http requests
class HttpRequestDS {
  final http.Client _client;
  final Set<void Function()> _pendingAborts = {};

  /// create new instance of HttpRequestDS
  HttpRequestDS(this._client);

  /// aborts the [jsonRequest] calls still in flight that set a timeout or
  /// disable redirects. The client stays open: the app may share it through
  /// `http.runWithClient`
  void abortPending() {
    for (final abort in _pendingAborts) {
      abort();
    }
  }

  /// make a get request to the given url
  Future<Map<String, dynamic>> jsonRequest(
    String url, {
    bool followRedirects = true,
    Duration? timeout,
    Map<String, String> headers = const {"Accept": "application/json"},
  }) async {
    final uri = Uri.parse(url).replace(scheme: 'https');

    final http.Response response;
    if (followRedirects && timeout == null) {
      response = await _client.get(uri, headers: headers);
    } else {
      final trigger = Completer<void>();
      void abort() {
        if (!trigger.isCompleted) trigger.complete();
      }

      final timer = timeout == null ? null : Timer(timeout, abort);
      _pendingAborts.add(abort);
      final request =
          http.AbortableRequest('GET', uri, abortTrigger: trigger.future)
            ..headers.addAll(headers)
            ..followRedirects = followRedirects;
      try {
        response = await http.Response.fromStream(await _client.send(request));
      } finally {
        timer?.cancel();
        _pendingAborts.remove(abort);
      }
    }

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url,
        headers: response.headers,
      );
    }
    // JSON is UTF-8 (RFC 8259); `body` would fall back to latin1 for media
    // types such as application/nostr+json that carry no charset.
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<http.Response> put({
    required Uri url,
    required Object body,
    required headers,
  }) async {
    http.Response response = await _client.put(
      url,
      body: body,
      headers: headers,
    );

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url.toString(),
        headers: response.headers,
      );
    }

    return response;
  }

  ///
  /// Upload data using streaming to avoid loading entire file into memory
  /// Returns a stream of [UploadProgress] that emits progress updates and completes when upload is done
  /// Uses BehaviorSubject so new listeners get the latest progress immediately
  Stream<UploadProgress> putStream({
    required Uri url,
    required Stream<List<int>> body,
    required Map<String, String> headers,
    int? contentLength,
  }) {
    final progressSubject = BehaviorSubject<UploadProgress>.seeded(
      UploadProgress(sentBytes: 0, totalBytes: contentLength ?? 0),
    );

    () async {
      try {
        final request = http.StreamedRequest('PUT', url);

        // Add headers
        request.headers.addAll(headers);

        // Set content length if provided (required by some servers)
        if (contentLength != null) {
          request.contentLength = contentLength;
        }

        // Track progress
        int bytesSent = 0;
        final totalBytes = contentLength ?? 0;

        final progressStream = body.map((chunk) {
          bytesSent += chunk.length;
          progressSubject.add(
            UploadProgress(sentBytes: bytesSent, totalBytes: totalBytes),
          );
          return chunk;
        });

        // Pipe the stream to the request
        progressStream.listen(
          request.sink.add,
          onError: (error) {
            request.sink.addError(error);
            progressSubject.addError(error);
          },
          onDone: request.sink.close,
          cancelOnError: true,
        );

        // Send the request and get response
        final streamedResponse = await _client.send(request);
        final response = await http.Response.fromStream(streamedResponse);

        if (!_isSuccessStatus(response.statusCode)) {
          final error = HttpRequestException(
            statusCode: response.statusCode,
            body: response.body,
            url: url.toString(),
            headers: response.headers,
          );
          progressSubject.addError(error);
          await progressSubject.close();
          return;
        }

        // Upload complete
        progressSubject.add(
          UploadProgress(
            sentBytes: totalBytes,
            totalBytes: totalBytes,
            isComplete: true,
            response: response,
          ),
        );
        await progressSubject.close();
      } catch (error) {
        progressSubject.addError(error);
        await progressSubject.close();
      }
    }();

    return progressSubject.stream;
  }

  Future<http.Response> post({
    required Uri url,

    /// String, Uint8List
    required Object body,
    required headers,
  }) async {
    http.Response response = await _client.post(
      url,
      body: body,
      headers: headers,
    );

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url.toString(),
        headers: response.headers,
      );
    }

    return response;
  }

  Future<http.Response> head({required Uri url, headers}) async {
    http.Response response = await _client.head(url, headers: headers);

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url.toString(),
        headers: response.headers,
      );
    }

    return response;
  }

  /// With [maxBytes] the request is cancelled and
  /// [HttpResponseTooLargeException] thrown as soon as the body is known to be
  /// larger, and the body of an error response is not read.
  Future<http.Response> get({required Uri url, headers, int? maxBytes}) async {
    if (maxBytes != null) {
      final streamed = await _openGet(
        url: url,
        headers: headers,
        maxBytes: maxBytes,
      );
      final body = _limitBody(streamed, url: url, maxBytes: maxBytes);
      return http.Response.bytes(
        await http.ByteStream(body).toBytes(),
        streamed.statusCode,
        request: streamed.request,
        headers: streamed.headers,
        isRedirect: streamed.isRedirect,
        persistentConnection: streamed.persistentConnection,
        reasonPhrase: streamed.reasonPhrase,
      );
    }

    http.Response response = await _client.get(url, headers: headers);

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url.toString(),
        headers: response.headers,
      );
    }

    return response;
  }

  /// Get data as a stream to avoid loading entire file into memory
  /// Returns a stream of bytes that can be written directly to a file
  ///
  /// With [maxBytes] the request is cancelled and the stream fails with
  /// [HttpResponseTooLargeException] as soon as the body is known to be larger.
  /// It never emits more than [maxBytes].
  Stream<List<int>> getStream({
    required Uri url,
    Map<String, String>? headers,
    int? maxBytes,
  }) async* {
    final response = await _openGet(
      url: url,
      headers: headers,
      maxBytes: maxBytes,
    );
    yield* _limitBody(response, url: url, maxBytes: maxBytes);
  }

  Future<http.StreamedResponse> _openGet({
    required Uri url,
    required Map<String, String>? headers,
    required int? maxBytes,
  }) async {
    final request = http.Request('GET', url);
    if (headers != null) {
      request.headers.addAll(headers);
    }

    final response = await _client.send(request);

    if (!_isSuccessStatus(response.statusCode)) {
      await _discardBody(response);
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: '',
        url: url.toString(),
        headers: response.headers,
      );
    }

    final contentLength = response.contentLength;
    if (maxBytes != null && contentLength != null && contentLength > maxBytes) {
      await _discardBody(response);
      throw HttpResponseTooLargeException(
        maxBytes: maxBytes,
        contentLength: contentLength,
        url: url.toString(),
      );
    }

    return response;
  }

  Future<void> _discardBody(http.StreamedResponse response) =>
      response.stream.listen(null).cancel();

  Stream<List<int>> _limitBody(
    http.StreamedResponse response, {
    required Uri url,
    required int? maxBytes,
  }) async* {
    if (maxBytes == null) {
      yield* response.stream;
      return;
    }

    var received = 0;
    await for (final chunk in response.stream) {
      received += chunk.length;
      if (received > maxBytes) {
        throw HttpResponseTooLargeException(
          maxBytes: maxBytes,
          contentLength: response.contentLength,
          url: url.toString(),
        );
      }
      yield chunk;
    }
  }

  Future<http.Response> delete({required Uri url, required headers}) async {
    http.Response response = await _client.delete(url, headers: headers);

    if (!_isSuccessStatus(response.statusCode)) {
      throw HttpRequestException(
        statusCode: response.statusCode,
        body: response.body,
        url: url.toString(),
        headers: response.headers,
      );
    }

    return response;
  }
}

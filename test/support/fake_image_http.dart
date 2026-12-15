import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A valid 1x1 PNG, served for every photo that is not listed as failing.
final List<int> onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

/// Answers every photo request with [onePixelPng] and records the URLs, so a
/// test can count what a screen asks for. URLs in [failing] get a 404.
///
/// Flutter keeps one photo HttpClient for the whole test run, so the request
/// list and the failing set are shared by every instance. Create a new
/// instance in each test to reset them.
class FakeImageHttp extends HttpOverrides {
  FakeImageHttp({Set<String> failing = const {}}) {
    _failing = failing;
    requested.clear();
  }

  static Set<String> _failing = const {};
  static final List<String> requested = [];
  Set<String> get failing => _failing;

  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(this);
}

class _Client implements HttpClient {
  _Client(this.owner);
  final FakeImageHttp owner;

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    FakeImageHttp.requested.add(url.toString());
    return _Request(url, owner.failing.contains(url.toString()));
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Request implements HttpClientRequest {
  _Request(this.url, this.fails);
  final Uri url;
  final bool fails;

  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _Response(fails);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.fails);
  final bool fails;

  @override
  int get statusCode => fails ? 404 : 200;

  @override
  int get contentLength => fails ? 0 : onePixelPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.fromIterable(fails ? const [] : [onePixelPng]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

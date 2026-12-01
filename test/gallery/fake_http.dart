// A fake dart:io HttpClient for the screen gallery: Dio (and Image.network)
// get canned JSON / image bytes by request path instead of the network.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A canned answer: [status] with a JSON [body] (or raw [bytes]).
class Reply {
  final int status;
  final Object? body;
  final List<int>? bytes;
  final String contentType;
  const Reply(this.status, this.body)
      : bytes = null,
        contentType = 'application/json';
  const Reply.bytes(this.bytes, {this.contentType = 'image/png'})
      : status = 200,
        body = null;
}

/// Answers a request: return a [Reply], a JSON-able object (200), or null
/// for "unknown" (404, printed once).
typedef FakeRoute = Object? Function(String method, Uri uri);

/// The router every fake client asks (a global: singletons like
/// AstraService keep their HttpClient across tests).
FakeRoute galleryRouter = (_, __) => null;

/// Return this from a router to fail the request like a phone offline.
const offline = Reply(-1, null);

final Set<String> unknownPaths = {};
final List<String> requestLog = [];

class GalleryHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client();
}

class _Client implements HttpClient {
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 3);
  @override
  bool autoUncompress = true;
  @override
  String? userAgent;
  @override
  int? maxConnectionsPerHost;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final where = '$method ${url.host}${url.path}';
    requestLog.add(where);
    Object? out;
    try {
      out = galleryRouter(method, url);
    } catch (e) {
      out = Reply(500, {'message': 'fixture error: $e'});
    }
    if (identical(out, offline)) {
      throw const SocketException('Failed host lookup: offline (gallery)');
    }
    return _Request(out, where, method, url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Headers implements HttpHeaders {
  final Map<String, List<String>> map = {};
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) =>
      map[name.toLowerCase()] = ['$value'];
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) =>
      (map[name.toLowerCase()] ??= []).add('$value');
  @override
  String? value(String name) => map[name.toLowerCase()]?.first;
  @override
  List<String>? operator [](String name) => map[name.toLowerCase()];
  @override
  void forEach(void Function(String name, List<String> values) action) =>
      map.forEach(action);
  @override
  ContentType? contentType;
  @override
  int contentLength = -1;
  @override
  bool chunkedTransferEncoding = false;
  @override
  bool persistentConnection = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Request implements HttpClientRequest {
  final Object? out;
  final String where;
  @override
  final String method;
  @override
  final Uri uri;
  _Request(this.out, this.where, this.method, this.uri);

  @override
  final HttpHeaders headers = _Headers();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;
  @override
  bool bufferOutput = true;
  @override
  Encoding encoding = utf8;

  @override
  Future addStream(Stream<List<int>> stream) => stream.drain();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? object) {}
  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}
  @override
  Future<HttpClientResponse> close() async {
    final out = this.out;
    Reply reply;
    if (out == null) {
      if (unknownPaths.add(where)) {
        // ignore: avoid_print
        print('GALLERY unknown request: $where');
      }
      reply = const Reply(404, {'success': false, 'message': 'Not found'});
    } else if (out is Reply) {
      reply = out;
    } else {
      reply = Reply(200, out);
    }
    final bytes = reply.bytes ?? utf8.encode(jsonEncode(reply.body));
    return _Response(
        reply.status, Uint8List.fromList(bytes), reply.contentType);
  }

  @override
  Future<HttpClientResponse> get done => close();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  @override
  final int statusCode;
  final Uint8List body;
  final _Headers _h = _Headers();
  _Response(this.statusCode, this.body, String contentType) {
    _h.set('content-type', contentType);
    _h.set('content-length', body.length);
  }

  @override
  HttpHeaders get headers => _h;
  @override
  int get contentLength => body.length;
  @override
  String get reasonPhrase => statusCode == 200 ? 'OK' : 'Error';
  @override
  bool get isRedirect => false;
  @override
  List<RedirectInfo> get redirects => const [];
  @override
  bool get persistentConnection => false;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  X509Certificate? get certificate => null;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.fromIterable([body]).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

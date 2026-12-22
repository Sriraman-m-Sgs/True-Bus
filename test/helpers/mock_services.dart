import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_maps_places_autocomplete_widgets/address_autocomplete_widgets.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'test_fixtures.dart';

class FakePlaceApiProvider extends PlaceApiProvider {
  bool shouldThrow = false;
  List<AutoCompleteType> requestedTypes = const [];
  List<Suggestion> nextSuggestions = [
    Suggestion(
      'place_coimbatore',
      'Coimbatore, Tamil Nadu, India',
      mainText: 'Coimbatore',
    ),
  ];
  final Map<String, Place> nextPlaces = {
    'place_coimbatore': Place(
      name: 'Coimbatore',
      city: 'Coimbatore',
      formattedAddress: 'Coimbatore, Tamil Nadu, India',
    ),
  };

  @override
  Future<List<Suggestion>> fetchSuggestions(
    String input, {
    bool includeFullSuggestionDetails = false,
    required List<AutoCompleteType> types,
  }) async {
    requestedTypes = types;
    if (shouldThrow) {
      throw Exception('Quota exceeded');
    }
    return nextSuggestions;
  }

  @override
  Future<Place> getPlaceDetailFromId(String placeId) async {
    if (shouldThrow) {
      throw Exception('Network unavailable');
    }
    return nextPlaces[placeId] ?? Place();
  }
}

class FakeDocumentPickerService implements DocumentPickerService {
  PickedDocumentData? nextCameraResult;
  PickedDocumentData? nextGalleryResult;
  PickedDocumentData? nextFileResult;

  @override
  Future<PickedDocumentData?> pickFromCamera() async => nextCameraResult;

  @override
  Future<PickedDocumentData?> pickFromGallery() async => nextGalleryResult;

  @override
  Future<PickedDocumentData?> pickDocumentFile() async => nextFileResult;
}

class ThrowingSecureStorage extends FlutterSecureStorage {
  const ThrowingSecureStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(
      code: 'STORAGE_CORRUPTED',
      message: 'Key unreadable',
    );
  }
}

/// Offline mock [HttpClient] serving [kValidPngBytes] or an error status code
/// so network image gallery widget tests run reliably without internet access.
class MockPngHttpClient implements HttpClient {
  int statusCode;
  final int Function(Uri uri)? statusResolver;
  final List<Uri> requestedUris = <Uri>[];

  MockPngHttpClient({
    this.statusCode = HttpStatus.ok,
    this.statusResolver,
  });

  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requestedUris.add(url);
    final resolvedStatus = statusResolver != null ? statusResolver!(url) : statusCode;
    return _MockHttpClientRequest(url, statusCode: resolvedStatus);
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => getUrl(url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final Uri uri;
  final int statusCode;

  _MockHttpClientRequest(this.uri, {required this.statusCode});

  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async =>
      _MockHttpClientResponse(statusCode: statusCode);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  final int statusCode;

  _MockHttpClientResponse({required this.statusCode});

  @override
  int get contentLength =>
      statusCode == HttpStatus.ok ? kValidPngBytes.length : 0;

  @override
  String get reasonPhrase => statusCode == HttpStatus.ok ? 'OK' : 'Not Found';

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  HttpHeaders get headers => _MockHttpHeaders();

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final List<int> payload =
        statusCode == HttpStatus.ok ? kValidPngBytes : const <int>[];
    return Stream<List<int>>.fromIterable(<List<int>>[payload]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}


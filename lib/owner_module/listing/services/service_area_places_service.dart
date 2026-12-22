import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_maps_places_autocomplete_widgets/address_autocomplete_widgets.dart';
import 'package:google_maps_places_autocomplete_widgets/api/new_place_api_provider.dart';
import 'package:http/http.dart' as http;

/// Isolates Places API (New) city autocomplete calls and safely degrades to
/// manual Service Area entry when the Demo Key is missing, restricted, quota-
/// exhausted, or network access fails.
class ServiceAreaPlacesApiProvider extends PlaceApiProvider {
  ServiceAreaPlacesApiProvider({
    required String sessionToken,
    required String mapsApiKey,
    this.componentCountry = 'in',
    this.language = 'en',
    this.androidPackageName,
    this.androidCertSha1Fingerprint,
    this.onUnavailable,
    PlaceApiProvider? delegate,
    http.Client? httpClient,
  }) : _delegate = delegate ??
            NewPlaceApiProvider(
              sessionToken,
              mapsApiKey,
              componentCountry,
              language,
              androidPackageName: androidPackageName,
              androidCertSha1Fingerprint: androidCertSha1Fingerprint,
              client: httpClient ?? _SafeDiagnosticHttpClient(),
            );

  final String componentCountry;
  final String language;
  final String? androidPackageName;
  final String? androidCertSha1Fingerprint;
  final void Function(String fallbackMessage)? onUnavailable;
  final PlaceApiProvider _delegate;

  static const String defaultUnavailableMessage =
      'City autocomplete is unavailable right now. Enter a city manually below.';

  @override
  Future<List<Suggestion>> fetchSuggestions(
    String input, {
    bool includeFullSuggestionDetails = false,
    required List<AutoCompleteType> types,
  }) async {
    try {
      final results = await _delegate.fetchSuggestions(
        input,
        includeFullSuggestionDetails: includeFullSuggestionDetails,
        types: types,
      );
      if (kDebugMode) {
        debugPrint(
          '[PLACES AUTOCOMPLETE] Suggestions count=${results.length} for queryLen=${input.length}',
        );
      }
      return results;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PLACES AUTOCOMPLETE] fetchSuggestions error: $e');
      }
      onUnavailable?.call(defaultUnavailableMessage);
      return const <Suggestion>[];
    }
  }

  @override
  Future<Place> getPlaceDetailFromId(String placeId) async {
    try {
      return await _delegate.getPlaceDetailFromId(placeId);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[PLACES AUTOCOMPLETE] getPlaceDetail error: $e');
      }
      onUnavailable?.call(defaultUnavailableMessage);
      return Place();
    }
  }

  /// Extracts a clean city name from a Google [Place] or [Suggestion] fallback.
  static String extractCityName(Place place, {Suggestion? fallbackSuggestion}) {
    final candidates = <String?>[
      place.city,
      place.name,
      fallbackSuggestion?.mainText,
      _firstSegment(place.formattedAddress),
      _firstSegment(fallbackSuggestion?.description),
    ];
    for (final raw in candidates) {
      final trimmed = (raw ?? '').trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return '';
  }

  static String? _firstSegment(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(',');
    final first = parts.first.trim();
    return first.isEmpty ? null : first;
  }
}

class _SafeDiagnosticHttpClient extends http.BaseClient {
  _SafeDiagnosticHttpClient() : _inner = http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.StreamedResponse streamed = await _inner.send(request);
    if (!kDebugMode) {
      return streamed;
    }
    final List<int> bodyBytes = await streamed.stream.toBytes();
    final String bodyText = utf8.decode(bodyBytes, allowMalformed: true);
    debugPrint(
      '[PLACES HTTP] ${request.method} ${request.url.host}${request.url.path} -> HTTP ${streamed.statusCode}',
    );
    if (streamed.statusCode != 200) {
      try {
        final dynamic decoded = json.decode(bodyText);
        final dynamic err = decoded is Map ? decoded['error'] : null;
        final String status =
            (err is Map ? err['status']?.toString() : null) ?? 'UNKNOWN';
        final String msg =
            (err is Map ? err['message']?.toString() : null) ?? 'No message';
        debugPrint('[PLACES HTTP ERROR] status=$status, message=$msg');
      } catch (_) {
        debugPrint(
          '[PLACES HTTP ERROR] non-JSON status=${streamed.statusCode}',
        );
      }
    }
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable(<List<int>>[bodyBytes]),
      streamed.statusCode,
      contentLength: bodyBytes.length,
      request: streamed.request,
      headers: streamed.headers,
      isRedirect: streamed.isRedirect,
      persistentConnection: streamed.persistentConnection,
      reasonPhrase: streamed.reasonPhrase,
    );
  }
}


import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/models/bus_dropdown_list_response_model.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/models/bus_mutation_response_model.dart';
import 'package:true_travels/owner_module/listing/models/bus_status_toggle_response_model.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';

class BusApiException implements Exception {
  final String message;

  const BusApiException(this.message);

  @override
  String toString() => message;
}

/// Service integrating Owner Vehicle Listing backend APIs (`type: 2508`,
/// `type: 2512`, `type: 2513`) using the shared `ApiWrapper` and session
/// infrastructure.
class BusApiService {
  BusApiService._();

  static const String dropdownMasterListType = '2508';
  static const String dropdownActionAll = 'all';
  static const String busInsertType = '2512';
  static const String busUpdateType = '2513';
  static const String busDetailViewType = '2514';
  static const String publicBusListType = '2515';
  static const String ownerMyBusesType = '2516';
  static const String busStatusToggleType = '2517';
  static const String busDeleteType = '2518';

  /// Approved static coordinate fallback matching `AuthApiService.defaultLt` /
  /// `defaultLn` until live GPS location retrieval is explicitly configured.
  static const String defaultLt = AuthApiService.defaultLt;
  static const String defaultLn = AuthApiService.defaultLn;

  /// Extended upload timeout for multi-image and document multipart submissions.
  static const Duration mutationUploadTimeout = Duration(seconds: 120);

  /// Fetches dynamic dropdown options (`type: 2508`, `action: all`) for lists
  /// `899`–`904`. Uses verified session `cid` when available, falling back to
  /// public `ApiConfig.cid`.
  static Future<BusDropdownListResponseModel> fetchDropdownMasterList({
    String? cid,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    String? storedCid;
    try {
      storedCid = await AuthStorageService.getCid();
    } catch (_) {}
    final resolvedCid = (cid != null && cid.trim().isNotEmpty)
        ? cid.trim()
        : ((storedCid != null && storedCid.trim().isNotEmpty)
            ? storedCid.trim()
            : ApiConfig.cid);
    if (resolvedCid.isEmpty) {
      throw const BusApiException(
        'Application identifier is missing. Please try again.',
      );
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();
    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': dropdownMasterListType,
      'action': dropdownActionAll,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Dropdown Master List API (type: $dropdownMasterListType)',
      httpErrorMessagePrefix: 'Unable to load vehicle dropdown options',
      fallbackErrorMessage:
          'Unable to load dropdown options right now. Please try again.',
    );

    return BusDropdownListResponseModel.fromJson(decoded);
  }

  /// Creates a new Owner bus listing (`type: 2512`) via `multipart/form-data`.
  /// All dropdown parameters and comma-separated amenities must be numeric IDs
  /// resolved from API `2508`. `Listing Status` is omitted per API `2512`.
  static Future<BusMutationResponseModel> insertBus({
    String? cid,
    String? token,
    required String busName,
    required String busNumber,
    required String categoryId,
    required int seats,
    required String acTypeId,
    String? seatingLayoutId,
    String? fuelTypeId,
    required String pricePerKm,
    required String city,
    String? state,
    int? year,
    String? amenitiesCsvIds,
    String? description,
    String? coverPhotoPath,
    List<String> galleryPhotoPaths = const <String>[],
    VehicleDocumentFile? rcDoc,
    VehicleDocumentFile? permitDoc,
    VehicleDocumentFile? fcDoc,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final files = await _buildValidatedMultipartFiles(
      coverPhotoPath: coverPhotoPath,
      galleryPhotoPaths: galleryPhotoPaths,
      rcDoc: rcDoc,
      permitDoc: permitDoc,
      fcDoc: fcDoc,
    );

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': busInsertType,
      'token': credentials.token,
      'bus_name': busName.trim(),
      'bus_number': busNumber.trim(),
      'category': categoryId.trim(),
      'seats': seats.toString(),
      'ac_type': acTypeId.trim(),
      'price_per_km': pricePerKm.trim(),
      'city': city.trim(),
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    _putIfNonEmpty(body, 'seating_layout', seatingLayoutId);
    _putIfNonEmpty(body, 'fuel_type', fuelTypeId);
    _putIfNonEmpty(body, 'state', state);
    if (year != null) {
      body['year'] = year.toString();
    }
    _putIfNonEmpty(body, 'amenities', amenitiesCsvIds);
    _putIfNonEmpty(body, 'description', description);

    final decoded = await _postFormData(
      body,
      files: files,
      timeout: mutationUploadTimeout,
      isProtected: true,
      apiName: 'Bus Insert API (type: $busInsertType)',
      httpErrorMessagePrefix: 'Unable to publish bus listing',
      fallbackErrorMessage:
          'Unable to publish bus listing right now. Please try again.',
    );

    return BusMutationResponseModel.fromJson(decoded);
  }

  /// Updates an existing Owner bus listing (`type: 2513`) using the verified
  /// backend [busId]. Only sends supplied update fields and newly selected
  /// local files (never re-uploading existing remote URLs).
  static Future<BusMutationResponseModel> updateBus({
    String? cid,
    String? token,
    required String busId,
    String? busName,
    String? busNumber,
    String? categoryId,
    int? seats,
    String? acTypeId,
    String? seatingLayoutId,
    String? fuelTypeId,
    String? pricePerKm,
    String? city,
    String? state,
    int? year,
    String? amenitiesCsvIds,
    String? description,
    String? statusCode,
    String? coverPhotoPath,
    List<String> newGalleryPhotoPaths = const <String>[],
    VehicleDocumentFile? rcDoc,
    VehicleDocumentFile? permitDoc,
    VehicleDocumentFile? fcDoc,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    if (resolvedBusId.isEmpty ||
        resolvedBusId == '0' ||
        resolvedBusId.startsWith('veh_owner_')) {
      throw const BusApiException(
        'A valid backend bus ID is required before updating this listing.',
      );
    }

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final files = await _buildValidatedMultipartFiles(
      coverPhotoPath: coverPhotoPath,
      galleryPhotoPaths: newGalleryPhotoPaths,
      rcDoc: rcDoc,
      permitDoc: permitDoc,
      fcDoc: fcDoc,
    );

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': busUpdateType,
      'token': credentials.token,
      'id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    _putIfNonEmpty(body, 'bus_name', busName);
    _putIfNonEmpty(body, 'bus_number', busNumber);
    _putIfNonEmpty(body, 'category', categoryId);
    if (seats != null && seats > 0) {
      body['seats'] = seats.toString();
    }
    _putIfNonEmpty(body, 'ac_type', acTypeId);
    if (seatingLayoutId != null) {
      body['seating_layout'] = seatingLayoutId.trim();
    }
    if (fuelTypeId != null) {
      body['fuel_type'] = fuelTypeId.trim();
    }
    _putIfNonEmpty(body, 'price_per_km', pricePerKm);
    _putIfNonEmpty(body, 'city', city);
    if (state != null) {
      body['state'] = state.trim();
    }
    if (year != null) {
      body['year'] = year.toString();
    }
    if (amenitiesCsvIds != null) {
      body['amenities'] = amenitiesCsvIds.trim();
    }
    if (description != null) {
      body['description'] = description.trim();
    }
    _putIfNonEmpty(body, 'status', statusCode);

    final decoded = await _postFormData(
      body,
      files: files,
      timeout: mutationUploadTimeout,
      isProtected: true,
      apiName: 'Bus Update API (type: $busUpdateType)',
      httpErrorMessagePrefix: 'Unable to update bus listing',
      fallbackErrorMessage:
          'Unable to update bus listing right now. Please try again.',
    );

    return BusMutationResponseModel.fromJson(decoded);
  }

  /// Retrieves all buses belonging to the authenticated Owner (`type: 2516`).
  /// Requires a valid `f_token` from [AuthStorageService].
  static Future<BusListResponseModel> fetchMyBuses({
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': ownerMyBusesType,
      'token': credentials.token,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      isProtected: true,
      apiName: 'Owner My Buses API (type: $ownerMyBusesType)',
      httpErrorMessagePrefix: 'Unable to load your buses',
      fallbackErrorMessage:
          'Unable to load your buses right now. Please try again.',
    );

    return BusListResponseModel.fromJson(decoded);
  }

  /// Toggles an Owner bus status between Active (`1`) and Paused (`2`)
  /// using API `type: 2517`. Requires active `f_token`, `cid`, valid bus `id`,
  /// `device_id`, `lt`, and `ln`.
  static Future<BusStatusToggleResponseModel> toggleBusStatus({
    String? cid,
    String? token,
    required String busId,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    final numericId = int.tryParse(resolvedBusId);
    if (resolvedBusId.isEmpty ||
        resolvedBusId == '0' ||
        resolvedBusId.toLowerCase() == 'null' ||
        resolvedBusId.startsWith('veh_owner_') ||
        (numericId != null && numericId <= 0)) {
      throw const BusApiException(
        'A valid backend bus ID is required before toggling status.',
      );
    }

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': busStatusToggleType,
      'token': credentials.token,
      'id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      isProtected: true,
      apiName: 'Bus Status Toggle API (type: $busStatusToggleType)',
      httpErrorMessagePrefix: 'Unable to update bus status',
      fallbackErrorMessage:
          'Unable to update bus status right now. Please try again.',
    );

    return BusStatusToggleResponseModel.fromJson(decoded);
  }

  /// Soft-deletes an Owner bus listing (`del = 1` on backend) using API `type: 2518`.
  /// Requires active `f_token`, `cid`, valid bus `id`, `device_id`, `lt`, and `ln`.
  static Future<BusMutationResponseModel> deleteBus({
    String? cid,
    String? token,
    required String busId,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    final numericId = int.tryParse(resolvedBusId);
    if (resolvedBusId.isEmpty ||
        resolvedBusId == '0' ||
        resolvedBusId.toLowerCase() == 'null' ||
        resolvedBusId.startsWith('veh_owner_') ||
        (numericId != null && numericId <= 0)) {
      throw const BusApiException(
        'A valid backend bus ID is required before deleting this listing.',
      );
    }

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': busDeleteType,
      'token': credentials.token,
      'id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      isProtected: true,
      apiName: 'Bus Delete API (type: $busDeleteType)',
      httpErrorMessagePrefix: 'Unable to delete bus listing',
      fallbackErrorMessage:
          'Unable to delete bus listing right now. Please try again.',
    );

    return BusMutationResponseModel.fromJson(decoded);
  }

  /// Retrieves full details and `booked_dates` for a specific bus (`type: 2514`).
  /// Rejects empty, `'0'`, or mock `'veh_owner_*'` IDs before sending any request.
  static Future<BusDetailResponseModel> fetchBusDetails(
    String busId, {
    String? cid,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    final numericId = int.tryParse(resolvedBusId);
    if (resolvedBusId.isEmpty ||
        resolvedBusId == '0' ||
        resolvedBusId.toLowerCase() == 'null' ||
        resolvedBusId.startsWith('veh_owner_') ||
        (numericId != null && numericId <= 0)) {
      throw const BusApiException('Invalid bus ID.');
    }

    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? ApiConfig.cid);
    if (resolvedCid.isEmpty) {
      throw const BusApiException(
        'Application identifier is missing. Please try again.',
      );
    }
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': busDetailViewType,
      'id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Bus Detail View API (type: $busDetailViewType)',
      httpErrorMessagePrefix: 'Unable to load bus details',
      fallbackErrorMessage:
          'Unable to load bus details right now. Please try again.',
    );

    return BusDetailResponseModel.fromJson(decoded);
  }

  /// Retrieves public bus listings for Customers (`type: 2515`) without
  /// sending an Owner `token`, omitting empty optional search/filter fields.
  static Future<BusListResponseModel> fetchPublicBusList({
    String? query,
    String? category,
    String? acType,
    String? city,
    String? minSeats,
    String? maxPrice,
    String? sort,
    String? cid,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedCid = (cid != null && cid.trim().isNotEmpty)
        ? cid.trim()
        : ApiConfig.cid;
    if (resolvedCid.isEmpty) {
      throw const BusApiException(
        'Application identifier is missing. Please try again.',
      );
    }
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': publicBusListType,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    _putIfNonEmpty(body, 'q', query);
    _putIfNonEmpty(body, 'category', category);
    _putIfNonEmpty(body, 'ac_type', acType);
    _putIfNonEmpty(body, 'city', city);
    _putIfNonEmpty(body, 'min_seats', minSeats);
    _putIfNonEmpty(body, 'max_price', maxPrice);
    _putIfNonEmpty(body, 'sort', sort);

    final decoded = await _postFormData(
      body,
      apiName: 'Public Bus List API (type: $publicBusListType)',
      httpErrorMessagePrefix: 'Unable to load public buses',
      fallbackErrorMessage:
          'Unable to load available buses right now. Please try again.',
    );

    return BusListResponseModel.fromJson(decoded);
  }

  static void _putIfNonEmpty(
    Map<String, String> body,
    String key,
    String? value,
  ) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      body[key] = trimmed;
    }
  }

  static Future<({String cid, String token})> _requireAuthenticatedCredentials({
    String? cid,
    String? token,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? ApiConfig.cid);
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Owner authentication session is missing or expired. Please log in again.',
      );
    }
    return (cid: resolvedCid, token: resolvedToken);
  }

  static bool _isRemoteUrl(String pathOrUrl) {
    final lower = pathOrUrl.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  static Future<List<http.MultipartFile>> _buildValidatedMultipartFiles({
    String? coverPhotoPath,
    required List<String> galleryPhotoPaths,
    VehicleDocumentFile? rcDoc,
    VehicleDocumentFile? permitDoc,
    VehicleDocumentFile? fcDoc,
  }) async {
    final List<http.MultipartFile> files = <http.MultipartFile>[];

    final trimmedCover = coverPhotoPath?.trim() ?? '';
    if (trimmedCover.isNotEmpty && !_isRemoteUrl(trimmedCover)) {
      files.add(
        await _buildPhotoMultipartFile(
          fieldName: 'cover_photo',
          filePath: trimmedCover,
          label: 'Main Cover Photo',
        ),
      );
    }

    int newGalleryCount = 0;
    for (final rawPath in galleryPhotoPaths) {
      final trimmedPath = rawPath.trim();
      if (trimmedPath.isEmpty || _isRemoteUrl(trimmedPath)) continue;
      newGalleryCount++;
      if (newGalleryCount > OwnerVehicleListingProvider.maxGalleryPhotos) {
        throw const BusApiException(
          'Maximum ${OwnerVehicleListingProvider.maxGalleryPhotos} gallery photos can be uploaded.',
        );
      }
      files.add(
        await _buildPhotoMultipartFile(
          fieldName: 'gallery[]',
          filePath: trimmedPath,
          label: 'Gallery photo $newGalleryCount',
        ),
      );
    }

    final docEntries = <({String field, String label, VehicleDocumentFile? doc})>[
      (field: 'rc_doc', label: 'Vehicle RC', doc: rcDoc),
      (field: 'permit_doc', label: 'Tourist Permit', doc: permitDoc),
      (field: 'fc_doc', label: 'Fitness Certificate (FC)', doc: fcDoc),
    ];

    for (final entry in docEntries) {
      final doc = entry.doc;
      if (doc == null) continue;
      // Remote document URLs do not need re-uploading on update unless replaced locally.
      final pathTrimmed = doc.filePath?.trim() ?? '';
      if (_isRemoteUrl(pathTrimmed) &&
          (doc.bytes == null || doc.bytes!.isEmpty)) {
        continue;
      }
      files.add(
        await _buildDocumentMultipartFile(
          fieldName: entry.field,
          label: entry.label,
          document: doc,
        ),
      );
    }

    return files;
  }

  static Future<http.MultipartFile> _buildPhotoMultipartFile({
    required String fieldName,
    required String filePath,
    required String label,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw BusApiException(
        '$label file could not be found on this device. Please select it again.',
      );
    }
    final int length = await file.length();
    final validationError = FormValidationHelper.validateVehiclePhotoFile(
      fileNameOrPath: filePath,
      fileSizeBytes: length,
    );
    if (validationError != null) {
      throw BusApiException('$label: $validationError');
    }
    return http.MultipartFile.fromPath(fieldName, filePath);
  }

  static Future<http.MultipartFile> _buildDocumentMultipartFile({
    required String fieldName,
    required String label,
    required VehicleDocumentFile document,
  }) async {
    final pathTrimmed = document.filePath?.trim() ?? '';
    if (pathTrimmed.isNotEmpty) {
      final file = File(pathTrimmed);
      if (!await file.exists()) {
        throw BusApiException(
          '$label file could not be found on this device. Please upload it again.',
        );
      }
      final int actualLength = await file.length();
      final validationError = FormValidationHelper.validateDocumentFile(
        fileNameOrPath: document.fileName.trim().isNotEmpty
            ? document.fileName
            : pathTrimmed,
        fileSizeBytes: actualLength,
      );
      if (validationError != null) {
        throw BusApiException('$label: $validationError');
      }
      return http.MultipartFile.fromPath(
        fieldName,
        pathTrimmed,
        filename: document.fileName.trim().isNotEmpty
            ? document.fileName.trim()
            : null,
      );
    }

    final bytes = document.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw BusApiException(
        '$label file is missing or unreadable. Please select it again.',
      );
    }
    final validationError = FormValidationHelper.validateDocumentFile(
      fileNameOrPath: document.fileName,
      fileSizeBytes: bytes.length,
    );
    if (validationError != null) {
      throw BusApiException('$label: $validationError');
    }
    return http.MultipartFile.fromBytes(
      fieldName,
      bytes,
      filename: document.fileName.trim().isNotEmpty
          ? document.fileName.trim()
          : '$fieldName.${document.extension}',
    );
  }

  static Future<Map<String, dynamic>> _postFormData(
    Map<String, String> body, {
    List<http.MultipartFile> files = const <http.MultipartFile>[],
    Duration timeout = const Duration(seconds: 30),
    bool isProtected = false,
    required String apiName,
    required String httpErrorMessagePrefix,
    required String fallbackErrorMessage,
  }) async {
    try {
      final response = await ApiWrapper.postFormData(
        ApiConfig.baseUri,
        apiName: apiName,
        body: body,
        files: files,
        timeout: timeout,
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        final msg =
            'Session expired or unauthorized (HTTP ${response.statusCode}).';
        if (isProtected) {
          await AuthSessionCoordinator.notifySessionExpired(msg);
        }
        throw UnauthorizedApiException(msg);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BusApiException(
          '$httpErrorMessagePrefix (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        const error = BusApiException(
          'Unexpected response format from server. Please try again.',
        );
        ApiLogger.logError(
          apiName: apiName,
          method: 'POST',
          url: ApiConfig.baseUri,
          error: error,
        );
        throw error;
      }

      final bool hasBodyToken = (body['token'] ?? '').trim().isNotEmpty;
      if ((isProtected || hasBodyToken) &&
          (decoded['error'] == true || decoded['error'] == 'true')) {
        final rawErrorMsg = decoded['error_msg']?.toString().trim() ?? '';
        if (AuthSessionCoordinator.isUnauthorizedErrorMessage(rawErrorMsg)) {
          final msg = rawErrorMsg.isNotEmpty
              ? rawErrorMsg
              : 'Session logged out. Please login again.';
          await AuthSessionCoordinator.notifySessionExpired(msg);
          throw UnauthorizedApiException(msg);
        }
      }

      return decoded;
    } on UnauthorizedApiException {
      rethrow;
    } on BusApiException {
      rethrow;
    } on TimeoutException {
      throw const BusApiException(
        'Request timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw const BusApiException(
        'No internet connection. Please check your network and try again.',
      );
    } on http.ClientException {
      throw const BusApiException(
        'Network error while connecting to server. Please try again.',
      );
    } on FormatException catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw const BusApiException(
        'Invalid response received from server. Please try again.',
      );
    } catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw BusApiException(fallbackErrorMessage);
    }
  }
}

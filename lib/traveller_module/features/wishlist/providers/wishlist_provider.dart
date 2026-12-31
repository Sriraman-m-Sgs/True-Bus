import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/models/wishlist_models.dart';
import 'package:true_travels/traveller_module/features/wishlist/services/wishlist_api_service.dart';

/// Outcome returned by [WishlistProvider.toggleWishlistItem] (`2526`) and
/// [WishlistProvider.removeFromWishlist] (`2527`).
class WishlistActionOutcome {
  final bool success;
  final bool unauthorized;
  final bool isDuplicate;
  final bool? liked;
  final String? busId;
  final int? count;
  final String message;

  const WishlistActionOutcome({
    required this.success,
    this.unauthorized = false,
    this.isDuplicate = false,
    this.liked,
    this.busId,
    this.count,
    required this.message,
  });
}

/// Shared Customer wishlist state across Home, Vehicle Catalog, Vehicle Details,
/// and WishlistScreen, synchronized with backend APIs `2526`, `2527`, `2528`, `2529`.
class WishlistProvider extends ChangeNotifier {
  WishlistProvider() {
    WishlistService.items.addListener(_onExternalWishlistChanged);
  }

  final Set<String> _likedBusIds = <String>{};
  List<WishlistBusItem> _remoteItems = const <WishlistBusItem>[];
  int? _backendCount;

  bool _isLoadingIds = false;
  bool _hasLoadedIds = false;
  String? _idsError;
  Future<bool>? _idsInFlight;

  bool _isLoadingView = false;
  bool _hasLoadedView = false;
  String? _viewError;
  Future<bool>? _viewInFlight;

  final Set<String> _togglingBusIds = <String>{};
  final Set<String> _removingBusIds = <String>{};

  String? _activeSessionToken;
  int _sessionEpoch = 0;
  int? _resolvedUnauthenticatedVersion;

  bool get isBackendWishlistMode =>
      _activeSessionToken != null || _hasLoadedIds || _hasLoadedView;

  Set<String> get likedBusIds => Set<String>.unmodifiable(_likedBusIds);
  List<WishlistBusItem> get remoteItems =>
      List<WishlistBusItem>.unmodifiable(_remoteItems);

  bool get isLoadingIds => _isLoadingIds;
  bool get hasLoadedIds => _hasLoadedIds;
  String? get idsError => _idsError;

  bool get isLoadingView => _isLoadingView;
  bool get hasLoadedView => _hasLoadedView;
  String? get viewError => _viewError;

  /// Legacy local items getter retained for unauthenticated preview/test compatibility.
  Map<String, WishlistItem> get items => WishlistService.items.value;
  List<WishlistItem> get itemList => items.values.toList();

  int get count => isBackendWishlistMode
      ? (_backendCount ??
          (_hasLoadedView ? _remoteItems.length : _likedBusIds.length))
      : items.length;

  bool get isEmpty => isBackendWishlistMode
      ? (_hasLoadedView ? _remoteItems.isEmpty : _likedBusIds.isEmpty)
      : items.isEmpty;

  bool isBusOperationInProgress(String? busId) {
    final id = (busId ?? '').trim();
    if (id.isEmpty) return false;
    return _togglingBusIds.contains(id) || _removingBusIds.contains(id);
  }

  bool isWishlisted(String titleOrAsset) {
    final trimmed = titleOrAsset.trim();
    if (trimmed.isNotEmpty && _likedBusIds.contains(trimmed)) {
      return true;
    }
    if (isBackendWishlistMode) {
      return false;
    }
    return WishlistService.isWishlisted(titleOrAsset);
  }

  bool isVehicleWishlisted({
    String? vehicleId,
    String? title,
    String? imageAsset,
  }) {
    final id = vehicleId?.trim() ?? '';
    if (isBackendWishlistMode) {
      if (id.isNotEmpty && WishlistApiService.isValidBackendBusId(id)) {
        return _likedBusIds.contains(id);
      }
      return false;
    }
    if (id.isNotEmpty && _likedBusIds.contains(id)) {
      return true;
    }
    return WishlistService.isVehicleWishlisted(
      vehicleId: vehicleId,
      title: title,
      imageAsset: imageAsset,
    );
  }

  static bool _isOwnerRole(Map<String, String?> session) {
    final cusType = (session['cus_type'] ?? '').trim();
    final cusTypeName = (session['cus_type_name'] ?? '').trim().toLowerCase();
    return cusType == '1' || cusTypeName == 'owner';
  }

  void _resetForAccountChange(String? nextToken) {
    _sessionEpoch++;
    _activeSessionToken = nextToken;
    _resolvedUnauthenticatedVersion = null;
    _likedBusIds.clear();
    _remoteItems = const <WishlistBusItem>[];
    _backendCount = null;
    _isLoadingIds = false;
    _hasLoadedIds = false;
    _idsError = null;
    _idsInFlight = null;
    _isLoadingView = false;
    _hasLoadedView = false;
    _viewError = null;
    _viewInFlight = null;
    _togglingBusIds.clear();
    _removingBusIds.clear();
  }

  Future<({bool isCustomerSession, bool isOwnerSession, String? token})>
      _resolveSessionContext({String? tokenOverride}) async {
    final int versionBeforeRead = AuthStorageService.sessionVersion;
    final session = await AuthStorageService.readVerifiedSession();
    final storedToken = (session['f_token'] ?? '').trim();
    final effectiveToken =
        tokenOverride != null ? tokenOverride.trim() : storedToken;
    final bool isOwner = tokenOverride == null && _isOwnerRole(session);
    if (effectiveToken.isEmpty || isOwner) {
      if (!isOwner &&
          tokenOverride == null &&
          versionBeforeRead == AuthStorageService.sessionVersion) {
        _resolvedUnauthenticatedVersion = versionBeforeRead;
      } else {
        _resolvedUnauthenticatedVersion = null;
      }
      return (
        isCustomerSession: false,
        isOwnerSession: isOwner,
        token: null,
      );
    }
    _resolvedUnauthenticatedVersion = null;
    return (
      isCustomerSession: true,
      isOwnerSession: false,
      token: effectiveToken,
    );
  }

  WishlistActionOutcome _toggleLocalWishlistFallback(WishlistItem item) {
    WishlistService.toggle(item);
    final nowLiked = WishlistService.isVehicleWishlisted(
      vehicleId: item.resolvedVehicleId,
      title: item.title,
      imageAsset: item.imageAsset,
    );
    return WishlistActionOutcome(
      success: true,
      liked: nowLiked,
      busId: item.resolvedVehicleId,
      message: nowLiked
          ? '${item.title} saved to Wishlist'
          : '${item.title} removed from Wishlist',
    );
  }

  /// Ensures liked vehicle IDs (`API 2529`) are loaded once for an active
  /// Customer session without firing redundant calls on widget rebuilds.
  Future<bool> ensureWishlistIdsLoaded({
    String? cid,
    String? token,
  }) {
    return fetchWishlistIds(
      forceRefresh: false,
      cid: cid,
      token: token,
    );
  }

  /// Fetches liked vehicle IDs (`API 2529`) for the active Customer session.
  /// Clears stale state on account switch and skips Owner / logged-out sessions.
  Future<bool> fetchWishlistIds({
    bool forceRefresh = false,
    String? cid,
    String? token,
  }) async {
    final ctx = await _resolveSessionContext(tokenOverride: token);
    if (!ctx.isCustomerSession || ctx.token == null) {
      if (isBackendWishlistMode || ctx.isOwnerSession) {
        clearSessionState();
      }
      return false;
    }

    if (_activeSessionToken != ctx.token) {
      _resetForAccountChange(ctx.token);
      notifyListeners();
    }

    if (!forceRefresh && _hasLoadedIds && _idsError == null) {
      return true;
    }
    if (!forceRefresh && _idsInFlight != null) {
      return _idsInFlight!;
    }

    final int epoch = _sessionEpoch;
    final future = _performFetchWishlistIds(
      epoch: epoch,
      cid: cid,
      token: ctx.token!,
    );
    _idsInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_idsInFlight, future)) {
        _idsInFlight = null;
      }
    }
  }

  Future<bool> _performFetchWishlistIds({
    required int epoch,
    String? cid,
    required String token,
  }) async {
    _isLoadingIds = true;
    _idsError = null;
    notifyListeners();

    try {
      final response = await WishlistApiService.fetchWishlistIds(
        cid: cid,
        token: token,
      );
      if (_sessionEpoch != epoch) return false;

      if (response.error) {
        _idsError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load wishlist IDs.';
        return false;
      }

      _likedBusIds
        ..clear()
        ..addAll(response.data);
      _backendCount = response.count;
      _hasLoadedIds = true;
      _idsError = null;
      return true;
    } on UnauthorizedApiException catch (e) {
      if (_sessionEpoch != epoch) return false;
      _idsError = e.message;
      return false;
    } on WishlistApiException catch (e) {
      if (_sessionEpoch != epoch) return false;
      _idsError = e.message;
      return false;
    } catch (_) {
      if (_sessionEpoch != epoch) return false;
      _idsError = 'Unable to synchronize wishlist right now.';
      return false;
    } finally {
      if (_sessionEpoch == epoch) {
        _isLoadingIds = false;
        notifyListeners();
      }
    }
  }

  /// Fetches the full Customer wishlist list (`API 2528`) and synchronizes
  /// [_likedBusIds] and [_backendCount] from backend data.
  Future<bool> fetchWishlistView({
    bool forceRefresh = false,
    String? cid,
    String? token,
  }) async {
    final ctx = await _resolveSessionContext(tokenOverride: token);
    if (!ctx.isCustomerSession || ctx.token == null) {
      if (isBackendWishlistMode || ctx.isOwnerSession) {
        clearSessionState();
      }
      return false;
    }

    if (_activeSessionToken != ctx.token) {
      _resetForAccountChange(ctx.token);
      notifyListeners();
    }

    if (!forceRefresh && _hasLoadedView && _viewError == null) {
      return true;
    }
    if (!forceRefresh && _viewInFlight != null) {
      return _viewInFlight!;
    }

    final int epoch = _sessionEpoch;
    final future = _performFetchWishlistView(
      epoch: epoch,
      cid: cid,
      token: ctx.token!,
    );
    _viewInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_viewInFlight, future)) {
        _viewInFlight = null;
      }
    }
  }

  Future<bool> _performFetchWishlistView({
    required int epoch,
    String? cid,
    required String token,
  }) async {
    _isLoadingView = true;
    _viewError = null;
    notifyListeners();

    try {
      final response = await WishlistApiService.fetchWishlistView(
        cid: cid,
        token: token,
      );
      if (_sessionEpoch != epoch) return false;

      if (response.error) {
        _viewError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load wishlist.';
        return false;
      }

      _remoteItems = response.data;
      _likedBusIds
        ..clear()
        ..addAll(
          response.data
              .where((item) => item.liked && item.busId.isNotEmpty)
              .map((item) => item.busId),
        );
      _backendCount = response.count;
      _hasLoadedView = true;
      _hasLoadedIds = true;
      _viewError = null;
      return true;
    } on UnauthorizedApiException catch (e) {
      if (_sessionEpoch != epoch) return false;
      _viewError = e.message;
      return false;
    } on WishlistApiException catch (e) {
      if (_sessionEpoch != epoch) return false;
      _viewError = e.message;
      return false;
    } catch (_) {
      if (_sessionEpoch != epoch) return false;
      _viewError = 'Unable to load your wishlist right now. Please try again.';
      return false;
    } finally {
      if (_sessionEpoch == epoch) {
        _isLoadingView = false;
        notifyListeners();
      }
    }
  }

  /// Toggles wishlist state using `API 2526` for authenticated Customers
  /// without optimistic updates before backend confirmation.
  ///
  /// Falls back to local [WishlistService] only when no authenticated session
  /// exists (preserving guest/unauthenticated preview behaviour).
  Future<WishlistActionOutcome> toggleWishlistItem(
    WishlistItem item, {
    String? cid,
    String? token,
  }) async {
    if (token == null && !isBackendWishlistMode) {
      final cached = AuthStorageService.cachedVerifiedSession;
      if (cached != null) {
        final cachedToken = (cached['f_token'] ?? '').trim();
        if (_isOwnerRole(cached)) {
          return const WishlistActionOutcome(
            success: false,
            message: 'Wishlist is available for Customer accounts only.',
          );
        }
        if (cachedToken.isEmpty) {
          return _toggleLocalWishlistFallback(item);
        }
      } else if (_resolvedUnauthenticatedVersion ==
              AuthStorageService.sessionVersion ||
          (!AuthStorageService.hasCustomStorage &&
              !AuthStorageService.hasSavedSessionHint)) {
        return _toggleLocalWishlistFallback(item);
      }
    }

    final ctx = await _resolveSessionContext(tokenOverride: token);
    if (ctx.isOwnerSession) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Wishlist is available for Customer accounts only.',
      );
    }

    if (!ctx.isCustomerSession || ctx.token == null) {
      return _toggleLocalWishlistFallback(item);
    }

    if (_activeSessionToken != ctx.token) {
      _resetForAccountChange(ctx.token);
      notifyListeners();
    }

    final busId = (item.resolvedVehicleId ?? '').trim();
    if (!WishlistApiService.isValidBackendBusId(busId)) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Wishlist is unavailable for this preview vehicle.',
      );
    }

    if (_togglingBusIds.contains(busId) || _removingBusIds.contains(busId)) {
      return const WishlistActionOutcome(
        success: false,
        isDuplicate: true,
        busId: null,
        message: 'Wishlist update already in progress.',
      );
    }

    final int epoch = _sessionEpoch;
    _togglingBusIds.add(busId);
    notifyListeners();

    try {
      final response = await WishlistApiService.toggleWishlist(
        busId: busId,
        cid: cid,
        token: ctx.token,
      );
      if (_sessionEpoch != epoch) {
        return const WishlistActionOutcome(
          success: false,
          message: 'Session changed. Please try again.',
        );
      }

      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to update wishlist.';
        return WishlistActionOutcome(
          success: false,
          message: msg,
        );
      }

      final resolvedBusId = response.busId.isNotEmpty ? response.busId : busId;
      final bool nowLiked =
          response.liked ?? !_likedBusIds.contains(resolvedBusId);
      if (nowLiked) {
        _likedBusIds.add(resolvedBusId);
        // Mark cached view stale so WishlistScreen fetches full vehicle card via 2528.
        _hasLoadedView = false;
      } else {
        _likedBusIds.remove(resolvedBusId);
        if (_remoteItems.isNotEmpty) {
          _remoteItems = _remoteItems
              .where((e) => e.busId != resolvedBusId)
              .toList(growable: false);
        }
      }
      _hasLoadedIds = true;
      _backendCount = response.count ?? _likedBusIds.length;

      final successMsg = response.errorMsg.isNotEmpty
          ? response.errorMsg
          : (nowLiked
              ? '${item.title} saved to Wishlist'
              : '${item.title} removed from Wishlist');
      return WishlistActionOutcome(
        success: true,
        liked: nowLiked,
        busId: resolvedBusId,
        count: _backendCount,
        message: successMsg,
      );
    } on UnauthorizedApiException catch (e) {
      return WishlistActionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on WishlistApiException catch (e) {
      return WishlistActionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Unable to update your wishlist right now. Please try again.',
      );
    } finally {
      _togglingBusIds.remove(busId);
      notifyListeners();
    }
  }

  /// Explicitly removes a vehicle from the Wishlist screen using `API 2527`,
  /// then refreshes both `API 2529` (IDs) and `API 2528` (details).
  Future<WishlistActionOutcome> removeFromWishlist({
    required String busId,
    String? cid,
    String? token,
  }) async {
    final resolvedBusId = busId.trim();
    if (!WishlistApiService.isValidBackendBusId(resolvedBusId)) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Invalid vehicle ID.',
      );
    }

    final ctx = await _resolveSessionContext(tokenOverride: token);
    if (ctx.isOwnerSession) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Wishlist is available for Customer accounts only.',
      );
    }
    if (!ctx.isCustomerSession || ctx.token == null) {
      return const WishlistActionOutcome(
        success: false,
        unauthorized: true,
        message: 'Please login to manage your wishlist.',
      );
    }

    if (_activeSessionToken != ctx.token) {
      _resetForAccountChange(ctx.token);
      notifyListeners();
    }

    if (_removingBusIds.contains(resolvedBusId) ||
        _togglingBusIds.contains(resolvedBusId)) {
      return const WishlistActionOutcome(
        success: false,
        isDuplicate: true,
        message: 'Wishlist removal already in progress.',
      );
    }

    final int epoch = _sessionEpoch;
    _removingBusIds.add(resolvedBusId);
    notifyListeners();

    try {
      final response = await WishlistApiService.removeWishlistItem(
        busId: resolvedBusId,
        cid: cid,
        token: ctx.token,
      );
      if (_sessionEpoch != epoch) {
        return const WishlistActionOutcome(
          success: false,
          message: 'Session changed. Please try again.',
        );
      }

      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to remove vehicle from wishlist.';
        return WishlistActionOutcome(
          success: false,
          message: msg,
        );
      }

      final confirmedBusId =
          response.busId.isNotEmpty ? response.busId : resolvedBusId;
      _likedBusIds.remove(confirmedBusId);
      _remoteItems = _remoteItems
          .where((e) => e.busId != confirmedBusId)
          .toList(growable: false);
      _backendCount = response.count ?? _remoteItems.length;
      notifyListeners();

      // Synchronize authoritative IDs (2529) and view list (2528).
      await Future.wait([
        fetchWishlistIds(forceRefresh: true, cid: cid, token: ctx.token),
        fetchWishlistView(forceRefresh: true, cid: cid, token: ctx.token),
      ]);

      return WishlistActionOutcome(
        success: true,
        liked: false,
        busId: confirmedBusId,
        count: _backendCount,
        message: response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Removed from wishlist',
      );
    } on UnauthorizedApiException catch (e) {
      return WishlistActionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on WishlistApiException catch (e) {
      return WishlistActionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      return const WishlistActionOutcome(
        success: false,
        message: 'Unable to remove this vehicle from your wishlist right now.',
      );
    } finally {
      _removingBusIds.remove(resolvedBusId);
      notifyListeners();
    }
  }

  /// Clears all Customer wishlist IDs, cached details, and local items on
  /// logout, session expiry, or Owner login so accounts never share state.
  void clearSessionState() {
    _resetForAccountChange(null);
    if (WishlistService.items.value.isNotEmpty) {
      WishlistService.items.value = {};
    }
    notifyListeners();
  }

  /// Synchronous legacy helper preserved for existing local-only tests.
  void toggle(WishlistItem item) {
    WishlistService.toggle(item);
  }

  /// Synchronous legacy helper preserved for existing local-only tests.
  void removeItem(WishlistItem item) {
    WishlistService.removeItem(item);
  }

  /// Synchronous legacy helper preserved for existing local-only tests.
  void remove(String titleOrAsset) {
    WishlistService.remove(titleOrAsset);
  }

  void _onExternalWishlistChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    WishlistService.items.removeListener(_onExternalWishlistChanged);
    super.dispose();
  }
}

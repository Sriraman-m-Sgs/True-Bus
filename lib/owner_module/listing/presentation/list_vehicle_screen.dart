import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_places_autocomplete_widgets/address_autocomplete_widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/config/maps_places_config.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/document_preview_dialog.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/services/service_area_places_service.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

class ListVehicleScreen extends StatefulWidget {
  final DocumentPickerService? documentPickerService;
  final Future<PickedDocumentData?> Function(ImageSource source)?
      vehiclePhotoPicker;
  final Future<String?> Function()? placesApiKeyLoader;
  final PlaceApiProvider? serviceAreaPlaceApiProvider;

  const ListVehicleScreen({
    super.key,
    this.documentPickerService,
    this.vehiclePhotoPicker,
    this.placesApiKeyLoader,
    this.serviceAreaPlaceApiProvider,
  });

  @override
  State<ListVehicleScreen> createState() => _ListVehicleScreenState();
}

class _ListVehicleScreenState extends State<ListVehicleScreen>
    with SingleTickerProviderStateMixin {
  // Theme colors matching Figma design
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color limeBrand = Color(0xFF84CC16);
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE2E8F0);

  late final AnimationController _stepAnimController;
  late final Animation<double> _stepAnimation;

  // Step 1 Local Controllers & UI dropdown state
  bool _isVehicleTypeDropdownOpen = false;
  final TextEditingController _vehicleTypeController = TextEditingController();
  final TextEditingController _vehicleNameController = TextEditingController();
  final TextEditingController _regNumberController = TextEditingController();
  final TextEditingController _seatingCapacityController =
      TextEditingController();
  final TextEditingController _mfgYearController = TextEditingController();
  final TextEditingController _luggageSpaceController = TextEditingController();
  final TextEditingController _customFuelTypeController =
      TextEditingController();
  final TextEditingController _customSeatingConfigController =
      TextEditingController();
  final TextEditingController _customAcFacilityController =
      TextEditingController();
  final TextEditingController _vehicleDescriptionController =
      TextEditingController();

  final GlobalKey _seatingCapacityFieldKey = GlobalKey();
  final GlobalKey _mfgYearFieldKey = GlobalKey();
  final GlobalKey _luggageSpaceFieldKey = GlobalKey();
  final GlobalKey _fuelTypeFieldKey = GlobalKey();
  final GlobalKey _seatingConfigFieldKey = GlobalKey();
  final GlobalKey _seatingLayoutFieldKey = GlobalKey();
  final GlobalKey _acFacilityFieldKey = GlobalKey();

  // Step 2 Local Input UI toggle & Places autocomplete state
  final TextEditingController _cityInputController = TextEditingController();
  final FocusNode _serviceAreaFocusNode = FocusNode();
  bool _showServiceAreaInput = false;
  bool _isPlacesKeyLoaded = false;
  bool _isPlacesAutocompleteUnavailable = false;
  String? _placesFallbackMessage;
  Suggestion? _lastSelectedPlaceSuggestion;
  PlaceApiProvider? _serviceAreaPlacesProvider;

  late final DocumentPickerService _documentPickerService;

  Future<void> _pickAndValidateDocument({
    required String docKey,
    required String docName,
    required Future<PickedDocumentData?> Function() pickerAction,
  }) async {
    final PickedDocumentData? picked = await pickerAction();
    if (!mounted || picked == null) return;

    final String? error = context
        .read<OwnerVehicleListingProvider>()
        .applyPickedDocument(docKey, picked);
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    if (error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(error),
          duration: const Duration(seconds: 3),
          backgroundColor: FormValidationHelper.errorBorderColor,
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text('$docName uploaded (${picked.fileName})'),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF0F766E),
      ),
    );
  }

  void _handleDocumentUpload(String docKey, String docName) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Container(
            key: const ValueKey('document_upload_options_sheet'),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: (16).r,
                  offset: Offset(0, (-4).h),
                ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (18).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: (40).w,
                  height: (4).h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular((2).r),
                  ),
                ),
                SizedBox(height: (16).h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upload $docName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (15).sp,
                              fontWeight: FontWeight.w700,
                              color: darkText,
                            ),
                          ),
                          SizedBox(height: (2).h),
                          Text(
                            'PDF, JPG, JPEG, or PNG (strictly below 5 MB)',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              color: subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: (8).w),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        width: (28).w,
                        height: (28).w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.close_rounded,
                            size: (16).sp,
                            color: subText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (18).h),
                _buildUploadOptionTile(
                  optionKey: const ValueKey('upload_option_camera'),
                  icon: Icons.camera_alt_rounded,
                  title: 'Take Photo',
                  subtitle: 'Capture document using device camera',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndValidateDocument(
                      docKey: docKey,
                      docName: docName,
                      pickerAction: _documentPickerService.pickFromCamera,
                    );
                  },
                ),
                SizedBox(height: (10).h),
                _buildUploadOptionTile(
                  optionKey: const ValueKey('upload_option_gallery'),
                  icon: Icons.photo_library_rounded,
                  title: 'Choose from Gallery',
                  subtitle: 'Select JPG, JPEG, or PNG image from gallery',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndValidateDocument(
                      docKey: docKey,
                      docName: docName,
                      pickerAction: _documentPickerService.pickFromGallery,
                    );
                  },
                ),
                SizedBox(height: (10).h),
                _buildUploadOptionTile(
                  optionKey: const ValueKey('upload_option_files'),
                  icon: Icons.folder_open_rounded,
                  title: 'Browse Files',
                  subtitle: 'Select PDF, JPG, JPEG, or PNG document',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndValidateDocument(
                      docKey: docKey,
                      docName: docName,
                      pickerAction: _documentPickerService.pickDocumentFile,
                    );
                  },
                ),
                SizedBox(height: (14).h),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUploadOptionTile({
    required Key optionKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: optionKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all((13).w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: (6).r,
              offset: Offset(0, (2).h),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: (42).w,
              height: (42).w,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F7FA),
                borderRadius: BorderRadius.circular((12).r),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: cyanBrand,
                  size: (21).sp,
                ),
              ),
            ),
            SizedBox(width: (14).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: subText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: subText,
              size: (22).sp,
            ),
          ],
        ),
      ),
    );
  }

  void _handleDocumentView(String docKey, String docName) {
    final doc = context
        .read<OwnerVehicleListingProvider>()
        .getSelectedDocument(docKey);
    if (doc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please upload $docName first.'),
          duration: const Duration(seconds: 2),
          backgroundColor: FormValidationHelper.errorBorderColor,
        ),
      );
      return;
    }

    showInAppDocumentPreviewDialog(
      context,
      docTitle: docName,
      document: doc,
    );
  }

  void _handleDocumentDelete(String docKey, String docName) {
    final provider = context.read<OwnerVehicleListingProvider>();
    if (!provider.uploadedDocuments.contains(docKey) &&
        provider.getSelectedDocument(docKey) == null) {
      return;
    }
    provider.removeUploadedDocument(docKey);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$docName removed.'),
        duration: const Duration(seconds: 2),
        backgroundColor: darkText,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _documentPickerService =
        widget.documentPickerService ?? DefaultDocumentPickerService();
    final listing = context.read<OwnerVehicleListingProvider>();
    _vehicleTypeController.text =
        listing.vehicleType == 'Select Vehicle' ? '' : listing.vehicleType;
    _seatingCapacityController.text = listing.seatingCapacity;
    _mfgYearController.text = listing.mfgYear;
    _luggageSpaceController.text = listing.luggageSpace;
    _customFuelTypeController.text = listing.customFuelType;
    _customSeatingConfigController.text = listing.customSeatingConfiguration;
    _customAcFacilityController.text = listing.customAcFacilityType;
    _vehicleDescriptionController.text = listing.vehicleDescription;

    _stepAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _stepAnimation = CurvedAnimation(
      parent: _stepAnimController,
      curve: Curves.easeOutCubic,
    );
    _stepAnimController.forward();
    _serviceAreaFocusNode.addListener(_onServiceAreaFocusChanged);
    _initPlacesConfig();
  }

  void _onServiceAreaFocusChanged() {
    if (!_serviceAreaFocusNode.hasFocus || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final focusCtx = _serviceAreaFocusNode.context;
      if (focusCtx != null && focusCtx.mounted) {
        Scrollable.ensureVisible(
          focusCtx,
          alignment: 0.25,
          duration: const Duration(milliseconds: 180),
        );
      }
    });
  }

  Future<void> _initPlacesConfig() async {
    final String? loadedKey = widget.placesApiKeyLoader != null
        ? await widget.placesApiKeyLoader!()
        : await MapsPlacesConfig.getAndroidPlacesApiKey();
    if (!mounted) return;
    final String trimmedKey = (loadedKey ?? '').trim();
    final bool hasCustomDelegate = widget.serviceAreaPlaceApiProvider != null;
    if (trimmedKey.isEmpty &&
        (!hasCustomDelegate || widget.placesApiKeyLoader != null)) {
      debugPrint(
        '[PLACES CONFIG] initPlacesConfig: keyFound=false, autocompleteInitialized=false (falling back before first request)',
      );
      setState(() {
        _isPlacesKeyLoaded = true;
        _isPlacesAutocompleteUnavailable = true;
        _placesFallbackMessage =
            ServiceAreaPlacesApiProvider.defaultUnavailableMessage;
        _serviceAreaPlacesProvider = null;
      });
      return;
    }

    debugPrint(
      '[PLACES CONFIG] initPlacesConfig: keyFound=${trimmedKey.isNotEmpty}, autocompleteInitialized=true',
    );
    setState(() {
      _isPlacesKeyLoaded = true;
      _isPlacesAutocompleteUnavailable = false;
      _placesFallbackMessage = null;
      _serviceAreaPlacesProvider = ServiceAreaPlacesApiProvider(
        sessionToken: DateTime.now().microsecondsSinceEpoch.toString(),
        mapsApiKey: trimmedKey,
        delegate: widget.serviceAreaPlaceApiProvider,
        onUnavailable: _handlePlacesUnavailable,
      );
    });
  }

  void _handlePlacesUnavailable(String message) {
    if (!mounted) return;
    debugPrint('[PLACES CONFIG] _handlePlacesUnavailable triggered');
    _serviceAreaFocusNode.unfocus();
    setState(() {
      _isPlacesAutocompleteUnavailable = true;
      _placesFallbackMessage = message;
    });
  }

  void _submitManualServiceArea(String rawCity) {
    final trimmed = rawCity.trim();
    if (trimmed.isEmpty) return;
    final added = context
        .read<OwnerVehicleListingProvider>()
        .addServiceDistrict(trimmed);
    _cityInputController.clear();
    if (!added && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$trimmed is already added.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _stepAnimController.dispose();
    _vehicleTypeController.dispose();
    _vehicleNameController.dispose();
    _regNumberController.dispose();
    _seatingCapacityController.dispose();
    _mfgYearController.dispose();
    _luggageSpaceController.dispose();
    _customFuelTypeController.dispose();
    _customSeatingConfigController.dispose();
    _customAcFacilityController.dispose();
    _vehicleDescriptionController.dispose();
    _cityInputController.dispose();
    _serviceAreaFocusNode.removeListener(_onServiceAreaFocusChanged);
    _serviceAreaFocusNode.dispose();
    super.dispose();
  }

  String _resolveNextPhotoSlot(OwnerVehicleListingProvider listingProvider) {
    if (!listingProvider.hasExteriorPhoto) {
      return OwnerVehicleListingProvider.exteriorPhotoSlot;
    }
    if (!listingProvider.hasInteriorPhoto) {
      return OwnerVehicleListingProvider.interiorPhotoSlot;
    }
    return OwnerVehicleListingProvider.additionalPhotoSlot;
  }

  void _showPhotoFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: (12).sp),
        ),
        backgroundColor:
            isError ? FormValidationHelper.errorBorderColor : const Color(0xFF0F766E),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _isReplacingExistingPhotoSlot(
    OwnerVehicleListingProvider listingProvider, {
    required String targetSlot,
    int? additionalIndex,
  }) {
    if (targetSlot == OwnerVehicleListingProvider.exteriorPhotoSlot &&
        listingProvider.hasExteriorPhoto) {
      return true;
    }
    if (targetSlot == OwnerVehicleListingProvider.interiorPhotoSlot &&
        listingProvider.hasInteriorPhoto) {
      return true;
    }
    if (targetSlot == OwnerVehicleListingProvider.additionalPhotoSlot &&
        additionalIndex != null &&
        additionalIndex >= 0 &&
        additionalIndex < listingProvider.additionalPhotos.length) {
      return true;
    }
    return false;
  }

  Future<void> _pickImageForSlot(
    ImageSource source, {
    required String targetSlot,
    int? additionalIndex,
  }) async {
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final isReplacing = _isReplacingExistingPhotoSlot(
      listingProvider,
      targetSlot: targetSlot,
      additionalIndex: additionalIndex,
    );
    if (!isReplacing &&
        listingProvider.photos.length >=
            OwnerVehicleListingProvider.maxVehiclePhotos) {
      _showPhotoFeedback(
        'Maximum ${OwnerVehicleListingProvider.maxVehiclePhotos} photos allowed',
      );
      return;
    }

    try {
      String? fileNameOrPath;
      int? fileSizeBytes;

      if (widget.vehiclePhotoPicker != null) {
        final PickedDocumentData? picked =
            await widget.vehiclePhotoPicker!(source);
        if (picked == null || !mounted) return;
        if (picked.readError != null && picked.readError!.trim().isNotEmpty) {
          _showPhotoFeedback(picked.readError!, isError: true);
          return;
        }
        final trimmedPath = picked.filePath?.trim() ?? '';
        fileNameOrPath =
            trimmedPath.isNotEmpty ? trimmedPath : picked.fileName.trim();
        fileSizeBytes = picked.fileSizeBytes ?? picked.bytes?.length;
        if (fileSizeBytes == null && trimmedPath.isNotEmpty) {
          final file = File(trimmedPath);
          if (await file.exists()) {
            fileSizeBytes = await file.length();
          }
        }
      } else {
        final ImagePicker picker = ImagePicker();
        final XFile? image = await picker.pickImage(
          source: source,
        );
        if (image == null || !mounted) return;
        fileNameOrPath = image.path.trim().isNotEmpty ? image.path : image.name;
        try {
          fileSizeBytes = await image.length();
        } catch (_) {
          if (image.path.isNotEmpty && File(image.path).existsSync()) {
            fileSizeBytes = await File(image.path).length();
          }
        }
      }

      if (!mounted) return;
      final error = listingProvider.validateAndSetVehiclePhoto(
        slot: targetSlot,
        fileNameOrPath: fileNameOrPath,
        fileSizeBytes: fileSizeBytes,
        additionalIndex: additionalIndex,
      );
      if (error != null) {
        _showPhotoFeedback(error, isError: true);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _showAddPhotoPickerOptions({
    String? targetSlot,
    int? additionalIndex,
  }) {
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final resolvedSlot = targetSlot ?? _resolveNextPhotoSlot(listingProvider);
    final isReplacing = _isReplacingExistingPhotoSlot(
      listingProvider,
      targetSlot: resolvedSlot,
      additionalIndex: additionalIndex,
    );
    if (!isReplacing &&
        listingProvider.photos.length >=
            OwnerVehicleListingProvider.maxVehiclePhotos) {
      _showPhotoFeedback(
        'Maximum ${OwnerVehicleListingProvider.maxVehiclePhotos} photos allowed',
      );
      return;
    }

    final slotTitle =
        resolvedSlot == OwnerVehicleListingProvider.exteriorPhotoSlot
            ? 'Exterior Photo'
            : resolvedSlot == OwnerVehicleListingProvider.interiorPhotoSlot
                ? 'Interior Photo'
                : 'Add Vehicle Photo';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: (16).r,
                offset: Offset(0, (-4).h),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (18).h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: (40).w,
                height: (4).h,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular((2).r),
                ),
              ),
              SizedBox(height: (16).h),

              // Title Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slotTitle,
                          style: GoogleFonts.poppins(
                            fontSize: (16).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        SizedBox(height: (2).h),
                        Text(
                          'Upload photos from gallery or capture with camera',
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            color: subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: (12).w),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Container(
                      width: (28).w,
                      height: (28).w,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.close_rounded,
                          size: (16).sp,
                          color: subText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: (20).h),

              // Option 1: Gallery
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImageForSlot(
                    ImageSource.gallery,
                    targetSlot: resolvedSlot,
                    additionalIndex: additionalIndex,
                  );
                },
                child: Container(
                  padding: EdgeInsets.all((14).w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular((14).r),
                    border: Border.all(color: borderColor, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: (6).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: (44).w,
                        height: (44).w,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F7FA),
                          borderRadius: BorderRadius.circular((12).r),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.photo_library_rounded,
                            color: cyanBrand,
                            size: (22).sp,
                          ),
                        ),
                      ),
                      SizedBox(width: (14).w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gallery',
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: darkText,
                              ),
                            ),
                            SizedBox(height: (2).h),
                            Text(
                              'Select an image from device gallery',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                color: subText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: subText,
                        size: (22).sp,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: (12).h),

              // Option 2: Camera
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImageForSlot(
                    ImageSource.camera,
                    targetSlot: resolvedSlot,
                    additionalIndex: additionalIndex,
                  );
                },
                child: Container(
                  padding: EdgeInsets.all((14).w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular((14).r),
                    border: Border.all(color: borderColor, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: (6).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: (44).w,
                        height: (44).w,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F7FA),
                          borderRadius: BorderRadius.circular((12).r),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.camera_alt_rounded,
                            color: cyanBrand,
                            size: (22).sp,
                          ),
                        ),
                      ),
                      SizedBox(width: (14).w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Camera',
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: darkText,
                              ),
                            ),
                            SizedBox(height: (2).h),
                            Text(
                              'Take a photo using camera',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                color: subText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: subText,
                        size: (22).sp,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: (20).h),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAmenitiesBottomSheet() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final Set<String> tempSelected = Set<String>.from(
      listingProvider.selectedAmenities.where(
        OwnerVehicleListingProvider.amenityOptions.contains,
      ),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((20).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.78,
              ),
              child: StatefulBuilder(
                builder: (sheetCtx, setSheetState) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB((18).w, (16).h, (18).w, (16).h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Select Amenities',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: (15.5).sp,
                                        fontWeight: FontWeight.w700,
                                        color: darkText,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: (8).w),
                                  Container(
                                    key: const ValueKey(
                                      'amenities_sheet_selected_count',
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: (9).w,
                                      vertical: (3).h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F7FA),
                                      borderRadius: BorderRadius.circular(
                                        (12).r,
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFB2EBF2),
                                      ),
                                    ),
                                    child: Text(
                                      '${tempSelected.length} selected',
                                      style: GoogleFonts.poppins(
                                        fontSize: (10.5).sp,
                                        fontWeight: FontWeight.w600,
                                        color: cyanBrand,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const ValueKey(
                                'amenities_sheet_close_button',
                              ),
                              icon: Icon(
                                Icons.close_rounded,
                                size: (20).sp,
                                color: subText,
                              ),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),
                        SizedBox(height: (6).h),
                        const Divider(
                          height: 1,
                          color: Color(0xFFF1F5F9),
                        ),
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: OwnerVehicleListingProvider
                                .amenityOptions
                                .length,
                            itemBuilder: (context, index) {
                              final amenity = OwnerVehicleListingProvider
                                  .amenityOptions[index];
                              final bool isChecked = tempSelected.contains(
                                amenity,
                              );
                              return CheckboxListTile(
                                key: ValueKey('amenity_option_$amenity'),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: (2).w,
                                ),
                                dense: true,
                                controlAffinity:
                                    ListTileControlAffinity.trailing,
                                activeColor: cyanBrand,
                                secondary: _buildAmenityOptionIcon(
                                  amenity,
                                  isSelected: isChecked,
                                ),
                                title: Text(
                                  amenity,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: (12.5).sp,
                                    fontWeight: isChecked
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: darkText,
                                  ),
                                ),
                                value: isChecked,
                                onChanged: (_) {
                                  setSheetState(() {
                                    if (isChecked) {
                                      tempSelected.remove(amenity);
                                    } else {
                                      tempSelected.add(amenity);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        SizedBox(height: (12).h),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: (44).h,
                                child: OutlinedButton(
                                  key: const ValueKey(
                                    'amenities_sheet_clear_button',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: borderColor,
                                      width: 1.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        (12).r,
                                      ),
                                    ),
                                  ),
                                  onPressed: () {
                                    setSheetState(() {
                                      tempSelected.clear();
                                    });
                                  },
                                  child: Text(
                                    'Clear',
                                    style: GoogleFonts.poppins(
                                      fontSize: (13).sp,
                                      fontWeight: FontWeight.w600,
                                      color: darkText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: (10).w),
                            Expanded(
                              child: SizedBox(
                                height: (44).h,
                                child: ElevatedButton(
                                  key: const ValueKey(
                                    'amenities_sheet_done_button',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: cyanBrand,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        (12).r,
                                      ),
                                    ),
                                  ),
                                  onPressed: () {
                                    listingProvider.setSelectedAmenities(
                                      tempSelected,
                                    );
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(
                                    'Done',
                                    style: GoogleFonts.poppins(
                                      fontSize: (13).sp,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAmenityOptionIcon(
    String amenity, {
    required bool isSelected,
  }) {
    final Color iconColor = isSelected ? cyanBrand : subText;
    String? assetPath;
    IconData fallbackIcon;
    switch (amenity) {
      case 'AC':
        assetPath = 'Assets/traveller_module/home_assets/ac_icone_1.png';
        fallbackIcon = Icons.ac_unit_rounded;
      case 'Reclining':
        assetPath =
            'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png';
        fallbackIcon = Icons.event_seat_rounded;
      case 'Music':
        assetPath = 'Assets/traveller_module/home_assets/music_icon_1.png';
        fallbackIcon = Icons.music_note_rounded;
      case 'TV':
        assetPath = 'Assets/owner_module/owner_homescreen_assets/tv_icon_3.png';
        fallbackIcon = Icons.tv_rounded;
      case 'Wi-Fi':
        fallbackIcon = Icons.wifi_rounded;
      case 'Charging':
        assetPath =
            'Assets/owner_module/owner_homescreen_assets/charge_icon_2.png';
        fallbackIcon = Icons.bolt_rounded;
      case 'GPS Tracker':
        fallbackIcon = Icons.gps_fixed_rounded;
      case 'First Aid Box':
        fallbackIcon = Icons.medical_services_outlined;
      case 'Water Bottle Holder':
        fallbackIcon = Icons.local_drink_outlined;
      case 'Reading Light':
        fallbackIcon = Icons.lightbulb_outline_rounded;
      case 'Fire Extinguisher':
        fallbackIcon = Icons.local_fire_department_outlined;
      default:
        fallbackIcon = Icons.check_circle_outline_rounded;
    }

    if (assetPath != null) {
      return Image.asset(
        assetPath,
        width: (18).w,
        height: (18).w,
        fit: BoxFit.contain,
        color: iconColor,
        errorBuilder: (context, error, stackTrace) => Icon(
          fallbackIcon,
          size: (18).sp,
          color: iconColor,
        ),
      );
    }
    return Icon(
      fallbackIcon,
      size: (18).sp,
      color: iconColor,
    );
  }

  void _goToStep(int step) {
    if (step != 2) {
      _serviceAreaFocusNode.unfocus();
      _cityInputController.clear();
      _lastSelectedPlaceSuggestion = null;
      _showServiceAreaInput = false;
    }
    context.read<OwnerVehicleListingProvider>().setCurrentStep(step);
    _stepAnimController.forward(from: 0.0);
  }

  /// Steps backward within multi-step listing when past Step 1; returns true if handled.
  bool _stepBackIfPossible() {
    final provider = context.read<OwnerVehicleListingProvider>();
    if (provider.currentStep > 1) {
      _goToStep(provider.currentStep - 1);
      return true;
    }
    return false;
  }

  void _openPreviewListing() {
    final provider = context.read<OwnerVehicleListingProvider>();
    final previewData = OwnerListingPreviewData.fromListingState(
      provider,
      vehicleName: _vehicleNameController.text,
      regNumber: _regNumberController.text,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OwnerListingPreviewScreen(data: previewData),
      ),
    );
  }

  Future<void> _showSuccessDialog() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (16).h),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360.0,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: (24).w,
              vertical: (28).h,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular((24).r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: (24).r,
                  offset: Offset(0, (8).h),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'Assets/owner_module/owner_homescreen_assets/confirm_tick.gif',
                width: (170).w,
                height: (170).w,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: (100).w,
                  height: (100).w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: const Color(0xFF16A34A),
                    size: (64).sp,
                  ),
                ),
              ),
              SizedBox(height: (14).h),
              Text(
                'Saved Locally – Review Pending',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (18).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              SizedBox(height: (6).h),
              Text(
                'Your vehicle details and documents passed local validation. Live submission and admin verification are pending backend integration.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w400,
                  color: subText,
                ),
              ),
            ],
          ),
        ),
        ),
        ),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 2000));
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const OwnerHomeScreen(),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final int currentStep =
        context.watch<OwnerVehicleListingProvider>().currentStep;

    return PopScope(
      canPop: currentStep <= 1,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        _stepBackIfPossible();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
          leading: IconButton(
            key: const ValueKey('listing_appbar_back_button'),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: Theme.of(context).colorScheme.onSurface,
              size: (22).sp,
            ),
            onPressed: () {
              if (!_stepBackIfPossible()) {
                Navigator.of(context).maybePop();
              }
            },
          ),
        title: Text(
          'List Vehicles',
          style: GoogleFonts.poppins(
            fontSize: (16).sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            // Stepper indicator at top
            _buildStepperHeader(),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: (16).w,
                        vertical: (12).h,
                      ),
                      child: Builder(
                        builder: (context) {
                          final currentStep = context
                              .watch<OwnerVehicleListingProvider>()
                              .currentStep;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (currentStep == 1) _buildStep1VehicleDetails(),
                              if (currentStep == 2)
                                _buildStep2ServicesAndPhotos(),
                              if (currentStep == 3) _buildStep3ReviewAndSubmit(),
                              SizedBox(height: (16).h),
                              _buildBottomActions(),
                            ],
                          );
                        },
                      ),
                    ),
                    _buildBottomDecorativeFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  /// 3-Step Progress Stepper with animated filling progress line & black active label text
  Widget _buildStepperHeader() {
    final currentStep = context.watch<OwnerVehicleListingProvider>().currentStep;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (8).h),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStepCircle(
                stepNum: 1,
                isActive: currentStep == 1,
                isCompleted: currentStep > 1,
                onTap: currentStep > 1 ? () => _goToStep(1) : null,
              ),
              _buildConnectingLine(stepIndex: 1),
              _buildStepCircle(
                stepNum: 2,
                isActive: currentStep == 2,
                isCompleted: currentStep > 2,
                onTap: currentStep > 2 ? () => _goToStep(2) : null,
              ),
              _buildConnectingLine(stepIndex: 2),
              _buildStepCircle(
                stepNum: 3,
                isActive: currentStep == 3,
                isCompleted: false,
                onTap: null,
              ),
            ],
          ),
          SizedBox(height: (6).h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStepLabel(
                stepNum: 1,
                label: 'Vehicle Details',
                width: (80).w,
                currentStep: currentStep,
              ),
              _buildStepLabel(
                stepNum: 2,
                label: 'Services & Photos',
                width: (96).w,
                currentStep: currentStep,
              ),
              _buildStepLabel(
                stepNum: 3,
                label: 'Review & Submit',
                width: (84).w,
                currentStep: currentStep,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Animated connecting line that fills one by one when loading/progressing steps
  Widget _buildConnectingLine({required int stepIndex}) {
    final currentStep = context.watch<OwnerVehicleListingProvider>().currentStep;
    final bool isCompleted = currentStep > stepIndex;
    final bool isFilling = currentStep == stepIndex;

    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (10).w),
        child: AnimatedBuilder(
          animation: _stepAnimation,
          builder: (context, child) {
            final double progress = isCompleted
                ? 1.0
                : (isFilling ? _stepAnimation.value : 0.0);

            return LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                return Container(
                  height: (2.5).h,
                  width: width,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular((1.5).r),
                  ),
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: (2.5).h,
                    width: width * progress,
                    decoration: BoxDecoration(
                      color: cyanBrand,
                      borderRadius: BorderRadius.circular((1.5).r),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildStepLabel({
    required int stepNum,
    required String label,
    required double width,
    required int currentStep,
  }) {
    final bool isCompleted = currentStep > stepNum;
    return GestureDetector(
      key: ValueKey('stepper_label_$stepNum'),
      behavior: HitTestBehavior.opaque,
      onTap: isCompleted ? () => _goToStep(stepNum) : null,
      child: SizedBox(
        width: width,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: (9.5).sp,
            fontWeight:
                currentStep == stepNum ? FontWeight.w700 : FontWeight.w500,
            color: currentStep == stepNum ? darkText : subText,
          ),
        ),
      ),
    );
  }

  Widget _buildStepCircle({
    required int stepNum,
    required bool isActive,
    required bool isCompleted,
    VoidCallback? onTap,
  }) {
    final bool highlighted = isActive || isCompleted;
    return GestureDetector(
      key: ValueKey('stepper_step_$stepNum'),
      behavior: HitTestBehavior.opaque,
      onTap: isCompleted ? onTap : null,
      child: Container(
        width: (28).w,
        height: (28).w,
        decoration: BoxDecoration(
          color: highlighted ? cyanBrand : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: highlighted ? cyanBrand : const Color(0xFFCBD5E1),
            width: 1.5,
          ),
        ),
        child: Center(
          child: isCompleted
              ? Icon(Icons.check_rounded, color: Colors.white, size: (16).sp)
              : Text(
                  '$stepNum',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w700,
                    color: highlighted ? Colors.white : subText,
                  ),
                ),
        ),
      ),
    );
  }

  // ===========================================================================
  // STEP 1: VEHICLE DETAILS
  // ===========================================================================
  Widget _buildStep1VehicleDetails() {
    return Container(
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BDD6).withValues(alpha: 0.08),
            blurRadius: (12).r,
            offset: Offset(0, (4).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: (5).h),
          // Card Header: Van icon + Title & Subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: (38).w,
                height: (38).w,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/listing_vechile_icone_1.png',
                    width: (22).w,
                    height: (22).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_rounded,
                      color: cyanBrand,
                      size: (20).sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (8).h),
                    Text(
                      'Vehicle Details',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Text(
                      'Enter your vehicle information accurate to RC.',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (27).h),

          // 1. Vehicle Type *
          _buildFieldLabel('Vehicle Type *'),
          SizedBox(height: (12).h),
          _buildVehicleTypeDropdown(),
          SizedBox(height: (22).h),

          // 2. Vehicle Name / Model *
          _buildFieldLabel('Vehicle Name / Model *'),
          SizedBox(height: (12).h),
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              return _buildTextInputField(
                containerKey: const ValueKey('vehicle_name_container'),
                inputKey: const ValueKey('vehicle_name_input'),
                controller: _vehicleNameController,
                hintText: 'e.g. Force Traveller',
                iconPath:
                    'Assets/owner_module/owner_homescreen_assets/listing_icone_1.png',
                fallbackIcon: Icons.directions_car_outlined,
                hasError: listingProvider.step1InvalidFields
                    .contains('vehicle_name'),
                errorText: listingProvider.step1FieldErrors['vehicle_name'],
              );
            },
          ),
          SizedBox(height: (22).h),

          // 3. Reg. Number * & Seating Capacity * Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (14).h),
                    _buildFieldLabel('Reg. Number *'),
                    SizedBox(height: (7).h),
                    Builder(
                      builder: (context) {
                        final listingProvider =
                            context.watch<OwnerVehicleListingProvider>();
                        return _buildTextInputField(
                          containerKey: const ValueKey('reg_number_container'),
                          inputKey: const ValueKey('reg_number_input'),
                          controller: _regNumberController,
                          hintText: 'e.g. AB 11 CD 3456',
                          icon: Icons.credit_card_outlined,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: const [
                            IndianVehicleRegNumberFormatter(),
                          ],
                          hasError: listingProvider.step1InvalidFields
                              .contains('reg_number'),
                          errorText:
                              listingProvider.step1FieldErrors['reg_number'],
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (14).h),
                    _buildFieldLabel('Seating Capacity *'),
                    SizedBox(height: (7).h),
                    Builder(
                      builder: (context) {
                        final listingProvider =
                            context.watch<OwnerVehicleListingProvider>();
                        return _buildEditableDropdownField(
                          fieldKey: _seatingCapacityFieldKey,
                          inputKey: const ValueKey('seating_capacity_input'),
                          toggleKey:
                              const ValueKey('seating_capacity_dropdown_toggle'),
                          iconPath:
                              'Assets/traveller_module/home_assets/seat_icon_1.png',
                          controller: _seatingCapacityController,
                          hintText: 'e.g. 17 Seats',
                          keyboardType: TextInputType.number,
                          inputFormatters: const [
                            SeatingCapacitySeatsFormatter(),
                          ],
                          items:
                              OwnerVehicleListingProvider.seatingCapacityOptions,
                          hasError: listingProvider.step1InvalidFields
                              .contains('seating_capacity'),
                          errorText: listingProvider
                              .step1FieldErrors['seating_capacity'],
                          onChanged: (val) {
                            context
                                .read<OwnerVehicleListingProvider>()
                                .setSeatingCapacity(val);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),

          // 4. Mfg. Year & Luggage Space Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (8).h),
                    _buildFieldLabel('Mfg. Year'),
                    SizedBox(height: (10).h),
                    Builder(
                      builder: (context) {
                        final listingProvider =
                            context.watch<OwnerVehicleListingProvider>();
                        return _buildEditableDropdownField(
                          fieldKey: _mfgYearFieldKey,
                          inputKey: const ValueKey('mfg_year_input'),
                          toggleKey:
                              const ValueKey('mfg_year_dropdown_toggle'),
                          fallbackIcon: Icons.calendar_today_outlined,
                          controller: _mfgYearController,
                          hintText: 'e.g. 2022',
                          keyboardType: TextInputType.number,
                          items: OwnerVehicleListingProvider.mfgYearOptions,
                          hasError: listingProvider.step1InvalidFields
                              .contains('mfg_year'),
                          errorText:
                              listingProvider.step1FieldErrors['mfg_year'],
                          onChanged: (val) {
                            context
                                .read<OwnerVehicleListingProvider>()
                                .setMfgYear(val);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(width: (12).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (8).h),
                    _buildFieldLabel('Luggage Space'),
                    SizedBox(height: (10).h),
                    Builder(
                      builder: (context) {
                        final listingProvider =
                            context.watch<OwnerVehicleListingProvider>();
                        return _buildEditableDropdownField(
                          fieldKey: _luggageSpaceFieldKey,
                          inputKey: const ValueKey('luggage_space_input'),
                          toggleKey:
                              const ValueKey('luggage_space_dropdown_toggle'),
                          iconPath:
                              'Assets/owner_module/owner_homescreen_assets/lagage_icon_5.png',
                          fallbackIcon: Icons.luggage_outlined,
                          controller: _luggageSpaceController,
                          hintText: 'Yes / No',
                          keyboardType: TextInputType.text,
                          items:
                              OwnerVehicleListingProvider.luggageSpaceOptions,
                          hasError: listingProvider.step1InvalidFields
                              .contains('luggage_space'),
                          errorText:
                              listingProvider.step1FieldErrors['luggage_space'],
                          onChanged: (val) {
                            context
                                .read<OwnerVehicleListingProvider>()
                                .setLuggageSpace(val);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (16).h),

          // 5. Amenities (Multi-select Bottom Sheet)
          _buildFieldLabel('Amenities'),
          SizedBox(height: (10).h),
          _buildStep1AmenitiesField(),
          SizedBox(height: (16).h),

          // 6. Fuel Type *
          _buildFieldLabel('Fuel Type *'),
          SizedBox(height: (10).h),
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPresetDropdownField(
                    fieldKey: _fuelTypeFieldKey,
                    containerKey: const ValueKey('fuel_type_container'),
                    dropdownKey: const ValueKey('fuel_type_dropdown'),
                    iconPath:
                        'Assets/traveller_module/home_assets/fuel_icon_1.png',
                    fallbackIcon: Icons.local_gas_station_outlined,
                    value: listingProvider.fuelType,
                    hintText: 'Select fuel type',
                    items: OwnerVehicleListingProvider.fuelTypeOptions,
                    hasError: listingProvider.step1InvalidFields
                        .contains('fuel_type'),
                    errorText: listingProvider.step1FieldErrors['fuel_type'],
                    onSelected: (selected) {
                      if (selected != 'Other') {
                        _customFuelTypeController.clear();
                      }
                      context
                          .read<OwnerVehicleListingProvider>()
                          .setFuelType(selected);
                    },
                  ),
                  if (listingProvider.isOtherFuelType) ...[
                    SizedBox(height: (10).h),
                    _buildTextInputField(
                      containerKey:
                          const ValueKey('custom_fuel_type_container'),
                      inputKey: const ValueKey('custom_fuel_type_input'),
                      controller: _customFuelTypeController,
                      hintText: 'Enter your vehicle fuel type',
                      icon: Icons.edit_outlined,
                      hasError: listingProvider.step1InvalidFields
                          .contains('custom_fuel_type'),
                      errorText: listingProvider
                          .step1FieldErrors['custom_fuel_type'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setCustomFuelType(val);
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          SizedBox(height: (16).h),

          // 6. Seating Configuration *
          _buildFieldLabel('Seating Configuration *'),
          SizedBox(height: (10).h),
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPresetDropdownField(
                    fieldKey: _seatingConfigFieldKey,
                    containerKey:
                        const ValueKey('seating_configuration_container'),
                    dropdownKey:
                        const ValueKey('seating_configuration_dropdown'),
                    iconPath:
                        'Assets/traveller_module/home_assets/seat_icon_1.png',
                    fallbackIcon: Icons.airline_seat_recline_normal_outlined,
                    value: listingProvider.seatingConfiguration,
                    hintText: 'Select seating configuration',
                    items:
                        OwnerVehicleListingProvider.seatingConfigurationOptions,
                    hasError: listingProvider.step1InvalidFields
                        .contains('seating_configuration'),
                    errorText: listingProvider
                        .step1FieldErrors['seating_configuration'],
                    onSelected: (selected) {
                      if (selected != 'Other') {
                        _customSeatingConfigController.clear();
                      }
                      context
                          .read<OwnerVehicleListingProvider>()
                          .setSeatingConfiguration(selected);
                    },
                  ),
                  if (listingProvider.isOtherSeatingConfiguration) ...[
                    SizedBox(height: (10).h),
                    _buildTextInputField(
                      containerKey: const ValueKey(
                        'custom_seating_configuration_container',
                      ),
                      inputKey: const ValueKey(
                        'custom_seating_configuration_input',
                      ),
                      controller: _customSeatingConfigController,
                      hintText: 'Enter seating configuration',
                      icon: Icons.edit_outlined,
                      hasError: listingProvider.step1InvalidFields
                          .contains('custom_seating_configuration'),
                      errorText: listingProvider
                          .step1FieldErrors['custom_seating_configuration'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setCustomSeatingConfiguration(val);
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          SizedBox(height: (16).h),

          // 7. Seating Layout *
          _buildFieldLabel('Seating Layout *'),
          SizedBox(height: (10).h),
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              return _buildPresetDropdownField(
                fieldKey: _seatingLayoutFieldKey,
                containerKey: const ValueKey('seating_layout_container'),
                dropdownKey: const ValueKey('seating_layout_dropdown'),
                iconPath:
                    'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png',
                fallbackIcon: Icons.grid_view_outlined,
                value: listingProvider.seatingLayout,
                hintText: 'Select seating layout',
                items: OwnerVehicleListingProvider.seatingLayoutOptions,
                hasError: listingProvider.step1InvalidFields
                    .contains('seating_layout'),
                errorText:
                    listingProvider.step1FieldErrors['seating_layout'],
                onSelected: (selected) {
                  context
                      .read<OwnerVehicleListingProvider>()
                      .setSeatingLayout(selected);
                },
              );
            },
          ),

          // 8. AC Facility Type * (hidden initially; visible whenever AC amenity is selected)
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              if (!listingProvider.shouldShowAcFacilityTypeInStep1) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: (16).h),
                  _buildFieldLabel('AC Facility Type *'),
                  SizedBox(height: (10).h),
                  _buildPresetDropdownField(
                    fieldKey: _acFacilityFieldKey,
                    containerKey:
                        const ValueKey('ac_facility_type_container'),
                    dropdownKey: const ValueKey('ac_facility_type_dropdown'),
                    iconPath:
                        'Assets/traveller_module/home_assets/ac_icone_1.png',
                    fallbackIcon: Icons.ac_unit_rounded,
                    value: listingProvider.acFacilityType,
                    hintText: 'Select AC facility type',
                    items: OwnerVehicleListingProvider.acFacilityTypeOptions,
                    hasError: listingProvider.step1InvalidFields
                        .contains('ac_facility_type'),
                    errorText: listingProvider
                        .step1FieldErrors['ac_facility_type'],
                    onSelected: (selected) {
                      if (selected != 'Other') {
                        _customAcFacilityController.clear();
                      }
                      context
                          .read<OwnerVehicleListingProvider>()
                          .setAcFacilityType(selected);
                    },
                  ),
                  if (listingProvider.isOtherAcFacilityType) ...[
                    SizedBox(height: (10).h),
                    _buildTextInputField(
                      containerKey: const ValueKey(
                        'custom_ac_facility_type_container',
                      ),
                      inputKey: const ValueKey(
                        'custom_ac_facility_type_input',
                      ),
                      controller: _customAcFacilityController,
                      hintText: 'Enter AC facility type',
                      icon: Icons.edit_outlined,
                      hasError: listingProvider.step1InvalidFields
                          .contains('custom_ac_facility_type'),
                      errorText: listingProvider
                          .step1FieldErrors['custom_ac_facility_type'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setCustomAcFacilityType(val);
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          SizedBox(height: (16).h),

          // 9. Vehicle Description (Optional)
          _buildFieldLabel('Vehicle Description'),
          SizedBox(height: (10).h),
          _buildTextInputField(
            containerKey: const ValueKey('vehicle_description_container'),
            inputKey: const ValueKey('vehicle_description_input'),
            controller: _vehicleDescriptionController,
            hintText: 'Add optional vehicle description or highlights',
            icon: Icons.notes_rounded,
            minLines: 2,
            maxLines: 4,
            onChanged: (val) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setVehicleDescription(val);
            },
          ),
          SizedBox(height: (20).h),
        ],
      ),
    );
  }

  Widget _buildStep1AmenitiesField() {
    final listingProvider = context.watch<OwnerVehicleListingProvider>();
    final selected = listingProvider.orderedSelectedAmenities;
    final bool hasSelection = selected.isNotEmpty;

    return GestureDetector(
      key: const ValueKey('step1_amenities_field'),
      behavior: HitTestBehavior.opaque,
      onTap: _showAmenitiesBottomSheet,
      child: Container(
        key: const ValueKey('step1_amenities_container'),
        constraints: BoxConstraints(minHeight: (44).h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular((10).r),
          border: FormValidationHelper.containerBorder(
            hasError: false,
            normalColor: borderColor,
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'Assets/owner_module/owner_homescreen_assets/amenities_icon_1.png',
              width: (15).w,
              height: (15).w,
              fit: BoxFit.contain,
              color: cyanBrand,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.stars_rounded,
                size: (16).sp,
                color: cyanBrand,
              ),
            ),
            SizedBox(width: (8).w),
            Expanded(
              child: !hasSelection
                  ? Text(
                      'Select Amenities',
                      key: const ValueKey('step1_amenities_placeholder'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                    )
                  : Wrap(
                      spacing: (6).w,
                      runSpacing: (4).h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: selected
                          .map(
                            (amenity) => Container(
                              key: ValueKey('step1_amenity_chip_$amenity'),
                              padding: EdgeInsets.symmetric(
                                horizontal: (8).w,
                                vertical: (4).h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F7FA),
                                borderRadius: BorderRadius.circular((14).r),
                                border: Border.all(
                                  color: const Color(0xFFB2EBF2),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      amenity,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: (10.5).sp,
                                        fontWeight: FontWeight.w600,
                                        color: cyanBrand,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: (4).w),
                                  GestureDetector(
                                    key: ValueKey(
                                      'remove_amenity_chip_$amenity',
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      context
                                          .read<OwnerVehicleListingProvider>()
                                          .toggleAmenity(amenity);
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: (12).sp,
                                      color: cyanBrand,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
            ),
            Padding(
              padding: EdgeInsets.only(left: (4).w),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: subText,
                size: (18).sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Custom Editable Vehicle Type Dropdown matching Figma UI
  Widget _buildVehicleTypeDropdown() {
    final listingProvider = context.watch<OwnerVehicleListingProvider>();
    final vehicleType = listingProvider.vehicleType;
    final hasError =
        listingProvider.step1InvalidFields.contains('vehicle_type');
    final errorText = listingProvider.step1FieldErrors['vehicle_type'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const ValueKey('vehicle_type_container'),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((10).r),
            border: FormValidationHelper.containerBorder(
              hasError: hasError,
              normalColor: borderColor,
            ),
            boxShadow: _isVehicleTypeDropdownOpen
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: (8).r,
                      offset: Offset(0, (2).h),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular((10).r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header / Editable input with chevron toggle
                Container(
                  height: (44).h,
                  padding: EdgeInsets.symmetric(horizontal: (14).w),
                  color: Colors.white,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('vehicle_type_input'),
                          controller: _vehicleTypeController,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w400,
                            color: darkText,
                          ),
                          decoration: AppTheme.borderlessDecoration(
                            hintText: 'Select or enter vehicle type',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w400,
                              color: subText,
                            ),
                            contentPadding: EdgeInsets.zero,
                          ),
                          onTap: () {
                            if (_isVehicleTypeDropdownOpen) {
                              setState(() {
                                _isVehicleTypeDropdownOpen = false;
                              });
                            }
                          },
                          onChanged: (val) {
                            context
                                .read<OwnerVehicleListingProvider>()
                                .setVehicleType(val);
                          },
                        ),
                      ),
                      GestureDetector(
                        key: const ValueKey('vehicle_type_dropdown_toggle'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _isVehicleTypeDropdownOpen =
                                !_isVehicleTypeDropdownOpen;
                          });
                        },
                        child: Padding(
                          padding: EdgeInsets.only(left: (8).w),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: const Color(0xFF475569),
                            size: (20).sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Expanded items matching Figma dropdown specification
                if (_isVehicleTypeDropdownOpen) ...[
                  ...OwnerVehicleListingProvider.vehicleTypeOptions.map((type) {
                    final isSelected = vehicleType == type;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _applyDropdownSelection(
                          _vehicleTypeController,
                          type,
                          (selected) {
                            context
                                .read<OwnerVehicleListingProvider>()
                                .setVehicleType(selected);
                          },
                        );
                        setState(() {
                          _isVehicleTypeDropdownOpen = false;
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        height: (38).h,
                        color: isSelected ? cyanBrand : Colors.white,
                        alignment: Alignment.center,
                        child: Text(
                          type,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight:
                                isSelected ? FontWeight.w500 : FontWeight.w400,
                            color: darkText,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: EdgeInsets.only(top: (4).h, left: (2).w),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFFEF4444),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // STEP 2: SERVICES & PHOTOS
  // ===========================================================================
  Widget _buildStep2ServicesAndPhotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Card 1: Vehicle Photos
        _buildVehiclePhotosCard(),
        SizedBox(height: (14).h),

        // Card 2: Service Area & Trip Types
        _buildServiceAreaAndTripTypesCard(),
      ],
    );
  }

  /// Card 1: Vehicle Photos Card
  Widget _buildVehiclePhotosCard() {
    final hasPhotosError = context
        .watch<OwnerVehicleListingProvider>()
        .step2InvalidFields
        .contains('photos');
    return Container(
      key: const ValueKey('vehicle_photos_card'),
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: FormValidationHelper.containerBorder(
          hasError: hasPhotosError,
          normalColor: const Color(0xFFBAE6FD),
          normalWidth: 1.2,
          errorWidth: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BDD6).withValues(alpha: 0.06),
            blurRadius: (10).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Camera Icon + Title & Subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: (36).w,
                height: (36).w,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular((9).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/camera_icon_1.png',
                    width: (20).w,
                    height: (20).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.camera_alt_outlined,
                      color: cyanBrand,
                      size: (18).sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        text: 'Vehicle Photos',
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                        children: [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: const Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                              fontSize: (13.5).sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: (1.5).h),
                    Text(
                      'Add clear photos of your vehicle (Exterior & Interior).',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (20).h),

          // Horizontal Photos Row
          Builder(
            builder: (context) {
              final listingProvider =
                  context.watch<OwnerVehicleListingProvider>();
              final photos = listingProvider.photos;
              final exteriorPhoto = listingProvider.exteriorPhoto;
              final interiorPhoto = listingProvider.interiorPhoto;
              final additionalPhotos = listingProvider.additionalPhotos;
              final hasPhotosError =
                  listingProvider.step2InvalidFields.contains('photos');
              final photosErrorText =
                  listingProvider.step2FieldErrors['photos'];
              final bool hasBothMandatory =
                  exteriorPhoto != null && interiorPhoto != null;
              final String bannerMessage;
              if (hasBothMandatory) {
                bannerMessage =
                    '${photos.length} of 5 photos added (Exterior & Interior mandatory)';
              } else {
                final missing = <String>[
                  if (exteriorPhoto == null) 'Exterior',
                  if (interiorPhoto == null) 'Interior',
                ].join(' & ');
                bannerMessage =
                    '${photos.length} of 5 photos added ($missing required)';
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: (10).w),
                          child: _buildRequiredPhotoSlotTile(
                            slotKey: OwnerVehicleListingProvider.exteriorPhotoSlot,
                            label: 'Exterior',
                            photo: exteriorPhoto,
                            hasError: hasPhotosError && exteriorPhoto == null,
                            onAddOrReplace: () => _showAddPhotoPickerOptions(
                              targetSlot:
                                  OwnerVehicleListingProvider.exteriorPhotoSlot,
                            ),
                            onRemove: () => context
                                .read<OwnerVehicleListingProvider>()
                                .clearExteriorPhoto(),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(right: (10).w),
                          child: _buildRequiredPhotoSlotTile(
                            slotKey: OwnerVehicleListingProvider.interiorPhotoSlot,
                            label: 'Interior',
                            photo: interiorPhoto,
                            hasError: hasPhotosError && interiorPhoto == null,
                            onAddOrReplace: () => _showAddPhotoPickerOptions(
                              targetSlot:
                                  OwnerVehicleListingProvider.interiorPhotoSlot,
                            ),
                            onRemove: () => context
                                .read<OwnerVehicleListingProvider>()
                                .clearInteriorPhoto(),
                          ),
                        ),
                        ...additionalPhotos.asMap().entries.map((entry) {
                          return Padding(
                            padding: EdgeInsets.only(right: (10).w),
                            child: _buildAdditionalPhotoItem(
                              entry.key,
                              entry.value,
                            ),
                          );
                        }),
                        if (photos.length <
                            OwnerVehicleListingProvider.maxVehiclePhotos)
                          _buildAddPhotoButton(),
                      ],
                    ),
                  ),
                  SizedBox(height: (20).h),

                  // Photos Status Banner
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: (10).w,
                      vertical: (6).h,
                    ),
                    decoration: BoxDecoration(
                      color: hasBothMandatory
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular((8).r),
                      border: Border.all(
                        color: hasBothMandatory
                            ? const Color(0xFFA7F3D0)
                            : const Color(0xFFFDE68A),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          hasBothMandatory
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          color: hasBothMandatory
                              ? const Color(0xFF047857)
                              : const Color(0xFFB45309),
                          size: (14).sp,
                        ),
                        SizedBox(width: (6).w),
                        Expanded(
                          child: Text(
                            bannerMessage,
                            style: GoogleFonts.poppins(
                              fontSize: (8.5).sp,
                              fontWeight: FontWeight.w500,
                              color: hasBothMandatory
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (photosErrorText != null &&
                      photosErrorText.isNotEmpty) ...[
                    SizedBox(height: (8).h),
                    Text(
                      photosErrorText,
                      key: const ValueKey('step2_photos_error_text'),
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w500,
                        color: FormValidationHelper.errorBorderColor,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRequiredPhotoSlotTile({
    required String slotKey,
    required String label,
    required Map<String, String>? photo,
    required bool hasError,
    required VoidCallback onAddOrReplace,
    required VoidCallback onRemove,
  }) {
    if (photo == null) {
      return GestureDetector(
        key: ValueKey('add_${slotKey}_photo_button'),
        onTap: onAddOrReplace,
        child: Container(
          key: ValueKey('photo_slot_$slotKey'),
          width: (100).w,
          height: (100).h,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular((12).r),
            border: Border.all(
              color: hasError
                  ? FormValidationHelper.errorBorderColor
                  : const Color(0xFFCBD5E1),
              width: hasError ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_a_photo_outlined,
                color: hasError
                    ? FormValidationHelper.errorBorderColor
                    : cyanBrand,
                size: (22).sp,
              ),
              SizedBox(height: (6).h),
              Text(
                '$label *',
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  fontWeight: FontWeight.w600,
                  color: darkText,
                ),
              ),
              Text(
                'Tap to add',
                style: GoogleFonts.poppins(
                  fontSize: (8.5).sp,
                  color: subText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildPhotoItemContainer(
      containerKey: ValueKey('photo_slot_$slotKey'),
      removeButtonKey: ValueKey('remove_photo_${slotKey}_button'),
      label: photo['label'] ?? label,
      path: photo['path'] ?? '',
      onTapImage: onAddOrReplace,
      onRemove: onRemove,
    );
  }

  Widget _buildAdditionalPhotoItem(
    int additionalIndex,
    Map<String, String> photo,
  ) {
    return _buildPhotoItemContainer(
      containerKey: ValueKey('photo_slot_additional_$additionalIndex'),
      removeButtonKey: ValueKey('remove_additional_photo_$additionalIndex'),
      label: photo['label'] ?? 'Photo',
      path: photo['path'] ?? '',
      onTapImage: () => _showAddPhotoPickerOptions(
        targetSlot: OwnerVehicleListingProvider.additionalPhotoSlot,
        additionalIndex: additionalIndex,
      ),
      onRemove: () => context
          .read<OwnerVehicleListingProvider>()
          .removeAdditionalPhotoAt(additionalIndex),
    );
  }

  Widget _buildPhotoItemContainer({
    required Key containerKey,
    required Key removeButtonKey,
    required String label,
    required String path,
    required VoidCallback onTapImage,
    required VoidCallback onRemove,
  }) {
    final isAsset = path.startsWith('Assets/') || path.startsWith('assets/');

    return Container(
      key: containerKey,
      width: (100).w,
      height: (100).h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((11).r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: onTapImage,
              child: isAsset
                  ? Image.asset(
                      path,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildPhotoPlaceholder(),
                    )
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildPhotoPlaceholder(),
                    ),
            ),
            // Bottom Label Pill
            Positioned(
              bottom: (4).h,
              left: (4).w,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (6).w,
                  vertical: (1.5).h,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular((4).r),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: (8.5).sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            // Top Right Cross Icon to Remove Image
            Positioned(
              top: (4).h,
              right: (4).w,
              child: GestureDetector(
                key: removeButtonKey,
                onTap: onRemove,
                child: Container(
                  width: (18).w,
                  height: (18).w,
                  decoration: const BoxDecoration(
                    color: Color(0x99000000),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      size: (11).sp,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Icon(
        Icons.image_outlined,
        color: subText,
        size: (26).sp,
      ),
    );
  }

  Widget _buildAddPhotoButton() {
    return GestureDetector(
      key: const ValueKey('add_photo_button'),
      onTap: _showAddPhotoPickerOptions,
      child: Container(
        width: (100).w,
        height: (100).h,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular((12).r)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((12).r),
          child: Image.asset(
            'Assets/owner_module/owner_homescreen_assets/add_photos_image.png',
            fit: BoxFit.fill,
            errorBuilder: (context, error, stackTrace) => Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: const Color(0xFF99F6E4), width: 1.2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    color: cyanBrand,
                    size: (24).sp,
                  ),
                  SizedBox(height: (4).h),
                  Text(
                    '+ Add Photo',
                    style: GoogleFonts.poppins(
                      fontSize: (9.5).sp,
                      fontWeight: FontWeight.w600,
                      color: cyanBrand,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Card 2: Service Area & Trip Types Card
  Widget _buildServiceAreaAndTripTypesCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFBAE6FD), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BDD6).withValues(alpha: 0.06),
            blurRadius: (10).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Service Area Header with owner_location_icon.png
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'Assets/owner_module/owner_homescreen_assets/owner_location_icon.png',
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                color: cyanBrand,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.location_on_outlined,
                  color: cyanBrand,
                  size: (18).sp,
                ),
              ),
              SizedBox(width: (8).w),
              _buildFieldLabel('Service Area *'),
            ],
          ),
          SizedBox(height: (8).h),

          // Chips + Dropdown Arrow Container
          Container(
            key: const ValueKey('service_area_container'),
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (6).h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular((12).r),
              border: FormValidationHelper.containerBorder(
                hasError: context
                    .watch<OwnerVehicleListingProvider>()
                    .step2InvalidFields
                    .contains('service_area'),
                normalColor: borderColor,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  key: const ValueKey('service_area_toggle_button'),
                  onTap: () {
                    if (_showServiceAreaInput) {
                      _serviceAreaFocusNode.unfocus();
                      _cityInputController.clear();
                      _lastSelectedPlaceSuggestion = null;
                    }
                    setState(() {
                      _showServiceAreaInput = !_showServiceAreaInput;
                    });
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final serviceDistricts = context
                                .watch<OwnerVehicleListingProvider>()
                                .serviceDistricts;
                            return serviceDistricts.isEmpty
                                ? Text(
                                    'Select service areas',
                                    style: GoogleFonts.poppins(
                                      fontSize: (11.5).sp,
                                      color: subText,
                                    ),
                                  )
                                : Wrap(
                                    spacing: (6).w,
                                    runSpacing: (4).h,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      ...serviceDistricts.map(
                                        (d) => Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: (8).w,
                                            vertical: (4).h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F7FA),
                                            borderRadius: BorderRadius.circular(
                                              (14).r,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFB2EBF2),
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  d,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: (10.5).sp,
                                                    fontWeight: FontWeight.w600,
                                                    color: cyanBrand,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: (4).w),
                                              GestureDetector(
                                                key: ValueKey(
                                                  'remove_service_area_$d',
                                                ),
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () {
                                                  context
                                                      .read<
                                                          OwnerVehicleListingProvider>()
                                                      .removeServiceDistrict(d);
                                                },
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: (12).sp,
                                                  color: cyanBrand,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                          },
                        ),
                      ),
                      Icon(
                        _showServiceAreaInput
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: subText,
                        size: (20).sp,
                      ),
                    ],
                  ),
                ),
                if (_showServiceAreaInput) ...[
                  SizedBox(height: (8).h),
                  if (!_isPlacesAutocompleteUnavailable &&
                      _isPlacesKeyLoaded &&
                      _serviceAreaPlacesProvider != null) ...[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular((8).r),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: _ServiceAreaAutocompleteField(
                        key: const ValueKey('service_area_autocomplete_input'),
                        controller: _cityInputController,
                        focusNode: _serviceAreaFocusNode,
                        placeApiProvider: _serviceAreaPlacesProvider!,
                        debounceMs: 350,
                        overlayOffset: 6,
                        elevation: 4,
                        overlayDecoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular((10).r),
                          border: Border.all(color: borderColor),
                        ),
                        clearIcon: Icon(
                          Icons.close_rounded,
                          size: (16).sp,
                          color: subText,
                        ),
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          color: darkText,
                        ),
                        decoration: AppTheme.borderlessDecoration(
                          hintText: 'Search city (e.g. Coimbatore)...',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            color: subText,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: (6).w,
                            vertical: (8).h,
                          ),
                        ),
                        itemBuilder: (Suggestion suggestion, int index) {
                          return Container(
                            key: ValueKey('service_area_suggestion_$index'),
                            padding: EdgeInsets.symmetric(
                              horizontal: (12).w,
                              vertical: (10).h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border(
                                bottom: BorderSide(
                                  color: borderColor.withValues(alpha: 0.6),
                                  width: 0.6,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_city_rounded,
                                  size: (16).sp,
                                  color: cyanBrand,
                                ),
                                SizedBox(width: (8).w),
                                Expanded(
                                  child: Text(
                                    suggestion.description,
                                    style: GoogleFonts.poppins(
                                      fontSize: (11.5).sp,
                                      fontWeight: FontWeight.w500,
                                      color: darkText,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        onInitialSuggestionSelected: (Suggestion suggestion) {
                          _lastSelectedPlaceSuggestion = suggestion;
                        },
                        onSuggestionSelected: (Suggestion suggestion, Place place) {
                          final cityName =
                              ServiceAreaPlacesApiProvider.extractCityName(
                            place,
                            fallbackSuggestion:
                                _lastSelectedPlaceSuggestion ?? suggestion,
                          );
                          _lastSelectedPlaceSuggestion = null;
                          if (cityName.isEmpty) return;
                          final added = context
                              .read<OwnerVehicleListingProvider>()
                              .addServiceDistrict(cityName);
                          if (!added && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('$cityName is already added.'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ] else ...[
                    if (_placesFallbackMessage != null &&
                        _placesFallbackMessage!.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(bottom: (6).h),
                        child: Text(
                          _placesFallbackMessage!,
                          key: const ValueKey('service_area_fallback_notice'),
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            color: subText,
                          ),
                        ),
                      ),
                    Container(
                      padding: EdgeInsets.all((6).w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular((8).r),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('service_area_manual_input'),
                              controller: _cityInputController,
                              autofocus: true,
                              style: GoogleFonts.poppins(
                                fontSize: (11.5).sp,
                                color: darkText,
                              ),
                              decoration: AppTheme.borderlessDecoration(
                                hintText: 'Type city or district...',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: subText,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: (6).w,
                                  vertical: (4).h,
                                ),
                              ),
                              onSubmitted: _submitManualServiceArea,
                            ),
                          ),
                          SizedBox(width: (6).w),
                          SizedBox(
                            height: (32).h,
                            child: ElevatedButton(
                              key: const ValueKey(
                                'service_area_manual_add_button',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cyanBrand,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(
                                  horizontal: (12).w,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular((6).r),
                                ),
                              ),
                              onPressed: () => _submitManualServiceArea(
                                _cityInputController.text,
                              ),
                              child: Text(
                                'Add',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          SizedBox(height: (4).h),
          Text(
            'Tap dropdown to add cities or service radius',
            style: GoogleFonts.poppins(
              fontSize: (9.5).sp,
              fontWeight: FontWeight.w400,
              color: subText,
            ),
          ),
          Builder(
            builder: (context) {
              final serviceAreaError = context
                  .watch<OwnerVehicleListingProvider>()
                  .step2FieldErrors['service_area'];
              if (serviceAreaError == null || serviceAreaError.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(top: (4).h),
                child: Text(
                  serviceAreaError,
                  key: const ValueKey('step2_service_area_error_text'),
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w500,
                    color: FormValidationHelper.errorBorderColor,
                  ),
                ),
              );
            },
          ),

          SizedBox(height: (16).h),

          // 2. Trip Types Header with owner_icon_map_1.png
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'Assets/owner_module/owner_homescreen_assets/owner_icon_map_1.png',
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                color: cyanBrand,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(Icons.map_outlined, color: cyanBrand, size: (18).sp),
              ),
              SizedBox(width: (8).w),
              _buildFieldLabel('Suitable For *'),
            ],
          ),
          SizedBox(height: (8).h),
          Builder(
            builder: (context) {
              final hasTripTypesError = context
                  .watch<OwnerVehicleListingProvider>()
                  .step2InvalidFields
                  .contains('trip_types');
              return Container(
                key: const ValueKey('trip_types_container'),
                padding: hasTripTypesError ? EdgeInsets.all((6).w) : EdgeInsets.zero,
                decoration: hasTripTypesError
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular((12).r),
                        border: FormValidationHelper.containerBorder(
                          hasError: true,
                        ),
                      )
                    : null,
                child: _buildTripTypesGrid(),
              );
            },
          ),
          Builder(
            builder: (context) {
              final tripTypesError = context
                  .watch<OwnerVehicleListingProvider>()
                  .step2FieldErrors['trip_types'];
              if (tripTypesError == null || tripTypesError.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(top: (6).h),
                child: Text(
                  tripTypesError,
                  key: const ValueKey('step2_trip_types_error_text'),
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w500,
                    color: FormValidationHelper.errorBorderColor,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTripTypesGrid() {
    final List<String> types = [
      'One Way',
      'Round Trip',
      'Local Trip',
      'Outstation',
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: types.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: (10).w,
        mainAxisSpacing: (8).h,
        childAspectRatio: 3.2,
      ),
      itemBuilder: (context, index) {
        final type = types[index];
        final bool isSelected = context
            .watch<OwnerVehicleListingProvider>()
            .selectedTripTypes
            .contains(type);

        return GestureDetector(
          onTap: () {
            context.read<OwnerVehicleListingProvider>().toggleTripType(type);
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: (10).w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular((10).r),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Row(
              children: [
                // Only the inside square fills with cyan when selected
                Container(
                  width: (18).w,
                  height: (18).w,
                  decoration: BoxDecoration(
                    color: isSelected ? cyanBrand : Colors.white,
                    borderRadius: BorderRadius.circular((4).r),
                    border: Border.all(
                      color: isSelected ? cyanBrand : const Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: (12).sp,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: Text(
                    type,
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: darkText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // STEP 3: REVIEW & SUBMIT
  // ===========================================================================
  Widget _buildStep3ReviewAndSubmit() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Upload Documents Card

        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: (20).h,),
            Container(
              width: (40).w,
              height: (40).h,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F7FA),
                borderRadius: BorderRadius.circular((15).r),
              ),
              child: Center(
                child: Icon(
                  Icons.description_outlined,
                  color: cyanBrand,
                  size: (25).sp,
                ),
              ),
            ),
            SizedBox(width: (10).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Documents',
                    style: GoogleFonts.poppins(
                      fontSize: (16.5).sp,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (1.5).h),
                  Text(
                    'Add required documents for verification',
                    style: GoogleFonts.poppins(
                      fontSize: (10).sp,
                      fontWeight: FontWeight.w400,
                      color: subText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: (30).h,),
        Container(
          padding: EdgeInsets.all((14).w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((16).r),
            border: Border.all(color: const Color(0xFFBAE6FD), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00BDD6).withValues(alpha: 0.06),
                blurRadius: (10).r,
                offset: Offset(0, (3).h),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Document Icon + Title & Subtitle

              SizedBox(height: (15).h),

              // 1. Registration Certificate (RC)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('rc');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_rc_tile'),
                    docKey: 'rc',
                    title: 'Registration Certificate (RC) *',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'PDF / JPG / PNG (Max 5MB)',
                    hasError: listing.step3InvalidFields.contains('doc_rc'),
                    iconWidget: Image.asset(
                      'Assets/traveller_module/images/id_icon_1.png',
                      width: (18).w,
                      height: (18).w,
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.badge_outlined,
                        size: (18).sp,
                        color: cyanBrand,
                      ),
                    ),
                    isUploaded: listing.uploadedDocuments.contains('rc'),
                    onUpload: () => _handleDocumentUpload(
                      'rc',
                      'Registration Certificate (RC)',
                    ),
                    onView: () => _handleDocumentView(
                      'rc',
                      'Registration Certificate (RC)',
                    ),
                    onDelete: () => _handleDocumentDelete(
                      'rc',
                      'Registration Certificate (RC)',
                    ),
                  );
                },
              ),
              SizedBox(height: (15).h),

              // 2. Insurance Certificate
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('insurance');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_insurance_tile'),
                    docKey: 'insurance',
                    title: 'Insurance Certificate *',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'PDF / JPG / PNG (Max 5MB)',
                    hasError:
                        listing.step3InvalidFields.contains('doc_insurance'),
                    iconWidget: Image.asset(
                      'Assets/traveller_module/profile_assets/safety_icon_2.png',
                      width: (18).w,
                      height: (18).w,
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.shield_outlined,
                        size: (18).sp,
                        color: cyanBrand,
                      ),
                    ),
                    isUploaded: listing.uploadedDocuments.contains('insurance'),
                    onUpload: () => _handleDocumentUpload(
                      'insurance',
                      'Insurance Certificate',
                    ),
                    onView: () => _handleDocumentView(
                      'insurance',
                      'Insurance Certificate',
                    ),
                    onDelete: () => _handleDocumentDelete(
                      'insurance',
                      'Insurance Certificate',
                    ),
                  );
                },
              ),
              SizedBox(height: (15).h),

              // 3. Fitness Certificate
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('fitness');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_fitness_tile'),
                    docKey: 'fitness',
                    title: 'Fitness Certificate *',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'PDF / JPG / PNG (Max 5MB)',
                    hasError:
                        listing.step3InvalidFields.contains('doc_fitness'),
                    iconWidget: Icon(
                      Icons.assignment_ind_outlined,
                      size: (18).sp,
                      color: cyanBrand,
                    ),
                    isUploaded: listing.uploadedDocuments.contains('fitness'),
                    onUpload: () => _handleDocumentUpload(
                      'fitness',
                      'Fitness Certificate',
                    ),
                    onView: () => _handleDocumentView(
                      'fitness',
                      'Fitness Certificate',
                    ),
                    onDelete: () => _handleDocumentDelete(
                      'fitness',
                      'Fitness Certificate',
                    ),
                  );
                },
              ),
              SizedBox(height: (15).h),

              // 4. Permit (If Required)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('permit');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_permit_tile'),
                    docKey: 'permit',
                    title: 'Permit (If Required)',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'PDF / JPG / PNG (Max 5MB)',
                    hasError: listing.step3InvalidFields.contains('doc_permit'),
                    iconWidget: Image.asset(
                      'Assets/traveller_module/profile_assets/document_icon_2.png',
                      width: (18).w,
                      height: (18).w,
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.description_outlined,
                        size: (18).sp,
                        color: cyanBrand,
                      ),
                    ),
                    isUploaded: listing.uploadedDocuments.contains('permit'),
                    onUpload: () => _handleDocumentUpload('permit', 'Permit'),
                    onView: () => _handleDocumentView('permit', 'Permit'),
                    onDelete: () => _handleDocumentDelete('permit', 'Permit'),
                  );
                },
              ),
              SizedBox(height: (15).h),

              // 5. PUC Certificate (if required)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('puc');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_puc_tile'),
                    docKey: 'puc',
                    title: 'PUC Certificate (if required)',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'PDF / JPG / PNG (Max 5MB)',
                    hasError: listing.step3InvalidFields.contains('doc_puc'),
                    iconWidget: Image.asset(
                      'Assets/traveller_module/profile_assets/badge_icon_1.png',
                      width: (18).w,
                      height: (18).w,
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.workspace_premium_outlined,
                        size: (18).sp,
                        color: cyanBrand,
                      ),
                    ),
                    isUploaded: listing.uploadedDocuments.contains('puc'),
                    onUpload: () =>
                        _handleDocumentUpload('puc', 'PUC Certificate'),
                    onView: () =>
                        _handleDocumentView('puc', 'PUC Certificate'),
                    onDelete: () =>
                        _handleDocumentDelete('puc', 'PUC Certificate'),
                  );
                },
              ),
              
            ],
          ),
        ),

        SizedBox(height: (18).h),

        // 2. Review & Submit Info Box
        Container(
          padding: EdgeInsets.all((12).w),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F7FA),
            borderRadius: BorderRadius.circular((14).r),
            border: Border.all(color: const Color(0xFFBAE6FD), width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: (15).h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: (22).w,
                    height: (22).w,
                    decoration: const BoxDecoration(
                      color: Color(0xFFB2EBF2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.info_outline_rounded,
                        color: cyanBrand,
                        size: (16).sp,
                      ),
                    ),
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Review & Submit',
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        SizedBox(height: (2).h),
                        Text(
                          "Your vehicle will be reviewed by our team. You'll be notified once the review is completed.",
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            fontWeight: FontWeight.w400,
                            color: subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: (10).h),
              Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('listing_preview_button'),
                    borderRadius: BorderRadius.circular((16).r),
                    onTap: _openPreviewListing,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (12).w,
                        vertical: (5).h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular((16).r),
                        border: Border.all(
                          color: const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'Assets/owner_module/owner_homescreen_assets/eye_icon_1.png',
                            width: (14).w,
                            height: (14).w,
                            fit: BoxFit.contain,
                            color: cyanBrand,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.visibility_outlined,
                              size: (13).sp,
                              color: cyanBrand,
                            ),
                          ),
                          SizedBox(width: (4).w),
                          Text(
                            'Preview Listing',
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: cyanBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: (12).h),

        // 3. Confirmation Checkbox
        Builder(
          builder: (context) {
            final confirmedAccuracy = context
                .watch<OwnerVehicleListingProvider>()
                .confirmedAccuracy;
            return GestureDetector(
              key: const ValueKey('listing_confirm_checkbox'),
              onTap: () {
                context
                    .read<OwnerVehicleListingProvider>()
                    .toggleConfirmedAccuracy();
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: (18).w,
                    height: (18).w,
                    decoration: BoxDecoration(
                      color: confirmedAccuracy ? cyanBrand : Colors.white,
                      borderRadius: BorderRadius.circular((4).r),
                      border: Border.all(
                        color: confirmedAccuracy
                            ? cyanBrand
                            : const Color(0xFFCBD5E1),
                        width: 1.2,
                      ),
                    ),
                    child: confirmedAccuracy
                        ? Center(
                            child: Icon(
                              Icons.check_rounded,
                              size: (12).sp,
                              color: Colors.white,
                            ),
                          )
                        : null,
                  ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'I confirm that the vehicle information and submitted documents are accurate.',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w400,
                    color: darkText,
                  ),
                ),
              ),
            ],
          ),
        );
          },
        ),
      ],
    );
  }

  Widget _buildDocumentTile({
    Key? tileKey,
    required String docKey,
    required String title,
    required String subtitle,
    Widget? iconWidget,
    IconData? icon,
    required bool isUploaded,
    bool hasError = false,
    VoidCallback? onUpload,
    VoidCallback? onView,
    VoidCallback? onDelete,
  }) {
    return Container(
      key: tileKey,
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: FormValidationHelper.containerBorder(
          hasError: hasError,
          normalColor: borderColor,
        ),
      ),
      child: Row(
        children: [
          // Document Icon Container
          Container(
            width: (34).w,
            height: (34).w,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F7FA),
              borderRadius: BorderRadius.circular((8).r),
            ),
            child: Center(
              child: iconWidget ??
                  Icon(
                    icon ?? Icons.description_outlined,
                    size: (18).sp,
                    color: cyanBrand,
                  ),
            ),
          ),
          SizedBox(width: (10).w),

          // Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: (1.5).h),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: (9.5).sp,
                    fontWeight: FontWeight.w400,
                    color: subText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          SizedBox(width: (6).w),

          // Trailing Action / Badge
          if (isUploaded)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  key: ValueKey('doc_${docKey}_view_button'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onView,
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/eye_icon_1.png',
                    width: (18).w,
                    height: (18).w,
                    fit: BoxFit.contain,
                    color: subText,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.visibility_outlined,
                      size: (16).sp,
                      color: subText,
                    ),
                  ),
                ),
                if (onDelete != null) ...[
                  SizedBox(width: (6).w),
                  GestureDetector(
                    key: ValueKey('doc_${docKey}_delete_button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onDelete,
                    child: Container(
                      width: (24).w,
                      height: (24).w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular((6).r),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: (15).sp,
                        color: const Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
                SizedBox(width: (6).w),
                GestureDetector(
                  key: ValueKey('doc_${docKey}_checkmark'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onUpload,
                  child: Container(
                    width: (25).w,
                    height: (25).w,
                    decoration: const BoxDecoration(
                      color: Color(0xFF84CC16),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.check_rounded,
                        color: Colors.black,
                        size: (17).sp,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            GestureDetector(
              key: ValueKey('doc_${docKey}_upload_button'),
              behavior: HitTestBehavior.opaque,
              onTap: onUpload,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 246, 248, 248),
                  borderRadius: BorderRadius.circular((12).r),
                  border:
                      Border.all(color: const Color(0xFFBAE6FD), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'Assets/owner_module/owner_homescreen_assets/upload_icon_2.png',
                      width: (16).w,
                      height: (16).h,
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.cloud_upload_outlined,
                        size: (14).sp,
                        color: cyanBrand,
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Text(
                      'Upload',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w600,
                        color: cyanBrand,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BOTTOM ACTIONS
  // ===========================================================================
  Widget _buildBottomActions() {
    final currentStep = context.watch<OwnerVehicleListingProvider>().currentStep;
    if (currentStep == 1) {
      return Container(
        width: double.infinity,
        height: (48).h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular((14).r),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF03C9DA), Color(0xFF009CA6)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF009CA6).withValues(alpha: 0.25),
              blurRadius: (8).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((14).r),
            ),
          ),
          onPressed: () {
            final listingProvider =
                context.read<OwnerVehicleListingProvider>();
            final isValid = listingProvider.validateStep1OnSubmit(
              vehicleName: _vehicleNameController.text,
              regNumber: _regNumberController.text,
            );
            if (!isValid) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    listingProvider.step1ValidationError ??
                        'Please fill in all required vehicle details (*).',
                  ),
                  backgroundColor: FormValidationHelper.errorBorderColor,
                  duration: const Duration(seconds: 2),
                ),
              );
              return;
            }
            _goToStep(2);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'Next: Services & Photos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              SizedBox(width: (6).w),
              Icon(
                Icons.arrow_forward_rounded,
                size: (16).sp,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
    } else if (currentStep == 2) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: (48).h,
              child: OutlinedButton(
                key: const ValueKey('listing_step2_back_button'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: () {
                  _goToStep(1);
                },
                child: Text(
                  '< Back',
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),
          Expanded(
            flex: 3,
            child: Container(
              height: (48).h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular((12).r),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF03C9DA), Color(0xFF009CA6)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF009CA6).withValues(alpha: 0.25),
                    blurRadius: (8).r,
                    offset: Offset(0, (3).h),
                  ),
                ],
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: () {
                  final listingProvider =
                      context.read<OwnerVehicleListingProvider>();
                  if (!listingProvider.validateStep2OnSubmit()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          listingProvider.step2ValidationError ??
                              'Please complete all required sections (*).',
                        ),
                        backgroundColor: FormValidationHelper.errorBorderColor,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    return;
                  }
                  _goToStep(3);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Next: Documents',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (13).sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: (15).sp,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: (48).h,
              child: OutlinedButton(
                key: const ValueKey('listing_step3_back_button'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: () {
                  _goToStep(2);
                },
                child: Text(
                  '< Back',
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),
          Expanded(
            flex: 4,
            child: Builder(
              builder: (context) {
                final listingProvider =
                    context.watch<OwnerVehicleListingProvider>();
                final isConfirmed = listingProvider.confirmedAccuracy;
                final isSubmitting = listingProvider.isSubmitting;
                final canSubmit = isConfirmed && !isSubmitting;
                return SizedBox(
                  height: (48).h,
                  child: ElevatedButton(
                    key: const ValueKey('listing_submit_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: limeBrand,
                      disabledBackgroundColor: limeBrand.withValues(alpha: 0.45),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular((12).r),
                      ),
                    ),
                    onPressed: canSubmit
                        ? () async {
                            final provider = context
                                .read<OwnerVehicleListingProvider>();
                            if (!provider.beginListingSubmission()) {
                              return;
                            }
                            try {
                              final int? failingStep =
                                  provider.validateAllStepsForReviewSubmit(
                                vehicleName: _vehicleNameController.text,
                                regNumber: _regNumberController.text,
                              );
                              if (failingStep != null) {
                                final String errorMessage;
                                if (failingStep == 3) {
                                  errorMessage = provider.step3ValidationError ??
                                      'Please upload all required documents (*).';
                                } else if (failingStep == 1) {
                                  errorMessage = provider.step1ValidationError ??
                                      'Please complete all required vehicle details (*).';
                                  _goToStep(1);
                                } else {
                                  errorMessage = provider.step2ValidationError ??
                                      'Please complete all required services and photos (*).';
                                  _goToStep(2);
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(errorMessage),
                                    backgroundColor:
                                        FormValidationHelper.errorBorderColor,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                return;
                              }

                              final payload = provider.buildSubmitReviewPayload(
                                vehicleName: _vehicleNameController.text,
                                regNumber: _regNumberController.text,
                              );
                              if (payload == null) {
                                return;
                              }
                              provider.recordSubmittedPendingListing(
                                vehicleName: _vehicleNameController.text,
                                regNumber: _regNumberController.text,
                              );
                              await _showSuccessDialog();
                            } finally {
                              provider.finishListingSubmission();
                            }
                          }
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: (18).sp,
                          color: isConfirmed
                              ? Colors.black
                              : Colors.black.withValues(alpha: 0.45),
                        ),
                        SizedBox(width: (4).w),
                        Flexible(
                          child: Text(
                            'Submit for Review',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (13).sp,
                              fontWeight: FontWeight.w700,
                              color: isConfirmed
                                  ? Colors.black
                                  : Colors.black.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }
  }

  // ===========================================================================
  // COMMON HELPERS
  // ===========================================================================
  Widget _buildFieldLabel(String label) {
    final bool hasAsterisk = label.contains('*');
    final String cleanLabel = label.replaceAll('*', '').trim();

    return RichText(
      text: TextSpan(
        text: cleanLabel,
        style: GoogleFonts.poppins(
          fontSize: (11).sp,
          fontWeight: FontWeight.w600,
          color: darkText,
        ),
        children: [
          if (hasAsterisk)
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.bold,
                fontSize: (11).sp,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextInputField({
    Key? containerKey,
    Key? inputKey,
    required TextEditingController controller,
    required String hintText,
    String? iconPath,
    IconData? fallbackIcon,
    IconData? icon,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    int minLines = 1,
    int maxLines = 1,
    bool hasError = false,
    String? errorText,
  }) {
    final IconData effectiveIcon =
        icon ?? fallbackIcon ?? Icons.directions_car_outlined;
    final bool isMultiLine = maxLines > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: containerKey,
          height: isMultiLine ? null : (44).h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((10).r),
            border: FormValidationHelper.containerBorder(
              hasError: hasError,
              normalColor: borderColor,
            ),
          ),
          padding: isMultiLine
              ? EdgeInsets.symmetric(horizontal: (10).w, vertical: (10).h)
              : EdgeInsets.symmetric(horizontal: (10).w),
          child: Row(
            crossAxisAlignment: isMultiLine
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: isMultiLine ? (2).h : 0),
                child: iconPath != null
                    ? Image.asset(
                        iconPath,
                        width: (16).w,
                        height: (16).w,
                        fit: BoxFit.contain,
                        color: cyanBrand,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          effectiveIcon,
                          size: (16).sp,
                          color: cyanBrand,
                        ),
                      )
                    : Icon(effectiveIcon, size: (16).sp, color: cyanBrand),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: TextField(
                  key: inputKey,
                  controller: controller,
                  textCapitalization: textCapitalization,
                  inputFormatters: inputFormatters,
                  onChanged: onChanged,
                  minLines: minLines,
                  maxLines: maxLines,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                  decoration: AppTheme.borderlessDecoration(
                    hintText: hintText,
                    hintStyle: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w400,
                      color: subText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: EdgeInsets.only(top: (4).h, left: (2).w),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                fontWeight: FontWeight.w500,
                color: FormValidationHelper.errorBorderColor,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  void _applyDropdownSelection(
    TextEditingController controller,
    String selectedValue,
    ValueChanged<String> onSelected,
  ) {
    controller.value = TextEditingValue(
      text: selectedValue,
      selection: TextSelection.collapsed(offset: selectedValue.length),
    );
    onSelected(selectedValue);
  }

  Future<String?> _showSelectionMenu({
    required GlobalKey fieldKey,
    required List<String> items,
    required String currentValue,
  }) async {
    FocusScope.of(context).unfocus();
    final RenderBox? fieldBox =
        fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (fieldBox == null || overlayBox == null) return null;

    final Offset topLeft = fieldBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final RelativeRect position = RelativeRect.fromLTRB(
      topLeft.dx,
      topLeft.dy + fieldBox.size.height + 4,
      overlayBox.size.width - topLeft.dx - fieldBox.size.width,
      overlayBox.size.height - topLeft.dy - fieldBox.size.height - 4,
    );

    return showMenu<String>(
      context: context,
      position: position,
      color: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular((10).r),
        side: const BorderSide(color: borderColor, width: 1.0),
      ),
      constraints: BoxConstraints(
        minWidth: fieldBox.size.width,
        maxWidth: fieldBox.size.width,
      ),
      items: items.map((item) {
        final isSelected =
            currentValue.trim().toLowerCase() == item.toLowerCase();
        return PopupMenuItem<String>(
          value: item,
          height: (38).h,
          child: Text(
            item,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? cyanBrand : darkText,
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showEditableDropdownMenu({
    required GlobalKey fieldKey,
    required TextEditingController controller,
    required List<String> items,
    required ValueChanged<String> onSelected,
  }) async {
    final String? selected = await _showSelectionMenu(
      fieldKey: fieldKey,
      items: items,
      currentValue: controller.text,
    );

    if (!mounted || selected == null) return;
    _applyDropdownSelection(controller, selected, onSelected);
  }

  Widget _buildPresetDropdownField({
    required GlobalKey fieldKey,
    Key? containerKey,
    Key? dropdownKey,
    String? iconPath,
    IconData? fallbackIcon,
    required String value,
    required String hintText,
    required List<String> items,
    required ValueChanged<String> onSelected,
    bool hasError = false,
    String? errorText,
  }) {
    final bool hasValue = value.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          key: dropdownKey,
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            final String? selected = await _showSelectionMenu(
              fieldKey: fieldKey,
              items: items,
              currentValue: value,
            );
            if (!mounted || selected == null) return;
            onSelected(selected);
          },
          child: Container(
            key: containerKey,
            height: (44).h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular((10).r),
              border: FormValidationHelper.containerBorder(
                hasError: hasError,
                normalColor: borderColor,
              ),
            ),
            padding: EdgeInsets.symmetric(horizontal: (10).w),
            child: Row(
              key: fieldKey,
              children: [
                if (iconPath != null)
                  Image.asset(
                    iconPath,
                    width: (15).w,
                    height: (15).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      fallbackIcon ?? Icons.directions_bus_outlined,
                      size: (16).sp,
                      color: cyanBrand,
                    ),
                  )
                else if (fallbackIcon != null)
                  Icon(fallbackIcon, size: (16).sp, color: cyanBrand),
                SizedBox(width: (8).w),
                Expanded(
                  child: Text(
                    hasValue ? value : hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                      color: hasValue ? darkText : subText,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(left: (4).w),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: subText,
                    size: (18).sp,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: EdgeInsets.only(top: (4).h, left: (2).w),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                fontWeight: FontWeight.w500,
                color: FormValidationHelper.errorBorderColor,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  Widget _buildEditableDropdownField({
    required GlobalKey fieldKey,
    Key? inputKey,
    Key? toggleKey,
    String? iconPath,
    IconData? fallbackIcon,
    required TextEditingController controller,
    required String hintText,
    required TextInputType keyboardType,
    List<TextInputFormatter>? inputFormatters,
    required List<String> items,
    required ValueChanged<String> onChanged,
    bool hasError = false,
    String? errorText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: fieldKey,
          height: (44).h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((10).r),
            border: FormValidationHelper.containerBorder(
              hasError: hasError,
              normalColor: borderColor,
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: (10).w),
          child: Row(
            children: [
              if (iconPath != null)
                Image.asset(
                  iconPath,
                  width: (15).w,
                  height: (15).w,
                  fit: BoxFit.contain,
                  color: cyanBrand,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    fallbackIcon ?? Icons.directions_bus_outlined,
                    size: (16).sp,
                    color: cyanBrand,
                  ),
                )
              else if (fallbackIcon != null)
                Icon(fallbackIcon, size: (16).sp, color: cyanBrand),
              SizedBox(width: (8).w),
              Expanded(
                child: TextField(
                  key: inputKey,
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                  decoration: AppTheme.borderlessDecoration(
                    hintText: hintText,
                    hintStyle: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: FontWeight.w400,
                      color: subText,
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: onChanged,
                ),
              ),
              GestureDetector(
                key: toggleKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => _showEditableDropdownMenu(
                  fieldKey: fieldKey,
                  controller: controller,
                  items: items,
                  onSelected: onChanged,
                ),
                child: Padding(
                  padding: EdgeInsets.only(left: (4).w),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: subText,
                    size: (18).sp,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: EdgeInsets.only(top: (4).h, left: (2).w),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFFEF4444),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  /// Decorative bottom landscape matching Figma (border_overlay_image_1.png)
  Widget _buildBottomDecorativeFooter() {
    return SizedBox(
      height: (65).h,
      width: double.infinity,
      child: Image.asset(
        'Assets/owner_module/owner_homescreen_assets/border_overlay_image_1.png',
        fit: BoxFit.fill,
        width: double.infinity,
        alignment: Alignment.bottomCenter,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Service Area city autocomplete input with a [TextFieldTapRegion]-backed
/// suggestion overlay that keeps [focusNode] (and the soft keyboard) open
/// cleanly when suggestions are tapped or input is cleared.
class _ServiceAreaAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final PlaceApiProvider placeApiProvider;
  final Widget Function(Suggestion suggestion, int index) itemBuilder;
  final ValueChanged<Suggestion>? onInitialSuggestionSelected;
  final void Function(Suggestion suggestion, Place place) onSuggestionSelected;
  final int debounceMs;
  final double overlayOffset;
  final double elevation;
  final BoxDecoration? overlayDecoration;
  final Widget? clearIcon;
  final TextStyle? style;
  final InputDecoration decoration;

  const _ServiceAreaAutocompleteField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.placeApiProvider,
    required this.itemBuilder,
    required this.onSuggestionSelected,
    this.onInitialSuggestionSelected,
    this.debounceMs = 350,
    this.overlayOffset = 6,
    this.elevation = 4,
    this.overlayDecoration,
    this.clearIcon,
    this.style,
    required this.decoration,
  });

  @override
  State<_ServiceAreaAutocompleteField> createState() =>
      _ServiceAreaAutocompleteFieldState();
}

class _ServiceAreaAutocompleteFieldState
    extends State<_ServiceAreaAutocompleteField> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _debounceTimer;
  List<Suggestion> _suggestions = const <Suggestion>[];
  int _searchRequestId = 0;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant _ServiceAreaAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChange);
      widget.focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchRequestId++;
    widget.focusNode.removeListener(_handleFocusChange);
    _removeOverlay();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (!widget.focusNode.hasFocus) {
      _debounceTimer?.cancel();
      _searchRequestId++;
      _suggestions = const <Suggestion>[];
      _removeOverlay();
    } else if (_suggestions.isNotEmpty) {
      _showOrUpdateOverlay();
    }
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showOrUpdateOverlay() {
    if (!mounted || !widget.focusNode.hasFocus || _suggestions.isEmpty) {
      _removeOverlay();
      return;
    }
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    final OverlayState? overlay = Overlay.maybeOf(context);
    if (renderBox == null || overlay == null) return;

    _overlayEntry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        final RenderBox? currentBox = context.findRenderObject() as RenderBox?;
        final Size targetSize =
            (currentBox != null && currentBox.hasSize)
                ? currentBox.size
                : renderBox.size;
        return Positioned(
          width: targetSize.width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, targetSize.height + widget.overlayOffset),
            child: TextFieldTapRegion(
              child: Material(
                color: widget.overlayDecoration != null
                    ? Colors.transparent
                    : Colors.white,
                elevation: widget.elevation,
                borderRadius: BorderRadius.circular((10).r),
                child: Container(
                  decoration: widget.overlayDecoration ?? const BoxDecoration(),
                  constraints: BoxConstraints(maxHeight: (220).h),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    itemBuilder: (BuildContext ctx, int index) {
                      final Suggestion suggestion = _suggestions[index];
                      return InkWell(
                        canRequestFocus: false,
                        onTap: () => _handleSuggestionTap(suggestion),
                        child: widget.itemBuilder(suggestion, index),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  Future<void> _handleSuggestionTap(Suggestion suggestion) async {
    _debounceTimer?.cancel();
    _searchRequestId++;
    _suggestions = const <Suggestion>[];
    _removeOverlay();

    widget.onInitialSuggestionSelected?.call(suggestion);
    widget.controller.clear();

    final Place place =
        await widget.placeApiProvider.getPlaceDetailFromId(suggestion.placeId);
    if (!mounted) return;
    widget.onSuggestionSelected(suggestion, place);
  }

  void _onChanged(String text) {
    _debounceTimer?.cancel();
    if (text.trim().isEmpty) {
      _searchRequestId++;
      _suggestions = const <Suggestion>[];
      _removeOverlay();
      return;
    }

    _debounceTimer = Timer(
      Duration(milliseconds: widget.debounceMs),
      () async {
        if (!mounted || !widget.focusNode.hasFocus) return;
        final String query = widget.controller.text;
        if (query.trim().isEmpty) return;

        final int requestId = ++_searchRequestId;
        final List<Suggestion> results =
            await widget.placeApiProvider.fetchSuggestions(
          query,
          includeFullSuggestionDetails: true,
          types: const [AutoCompleteType.cities],
        );
        if (!mounted ||
            requestId != _searchRequestId ||
            !widget.focusNode.hasFocus) {
          return;
        }
        _suggestions = results;
        _showOrUpdateOverlay();
      },
    );
  }

  void _clearTextKeepingFocus() {
    _debounceTimer?.cancel();
    _searchRequestId++;
    widget.controller.clear();
    _suggestions = const <Suggestion>[];
    _removeOverlay();
  }

  @override
  Widget build(BuildContext context) {
    final InputDecoration effectiveDecoration = widget.clearIcon == null
        ? widget.decoration
        : widget.decoration.copyWith(
            suffixIcon: GestureDetector(
              key: const ValueKey('service_area_clear_input_button'),
              behavior: HitTestBehavior.opaque,
              onTap: _clearTextKeepingFocus,
              child: Padding(
                padding: EdgeInsets.all((8).w),
                child: widget.clearIcon,
              ),
            ),
            suffixIconConstraints: const BoxConstraints(),
          );

    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        onChanged: _onChanged,
        decoration: effectiveDecoration,
        style: widget.style,
      ),
    );
  }
}

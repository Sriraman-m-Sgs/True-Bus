import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/document_preview_dialog.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

class ListVehicleScreen extends StatefulWidget {
  final DocumentPickerService? documentPickerService;
  final Future<PickedDocumentData?> Function(ImageSource source)?
      vehiclePhotoPicker;
  final Future<List<PickedDocumentData>?> Function()? vehicleMultiPhotoPicker;

  const ListVehicleScreen({
    super.key,
    this.documentPickerService,
    this.vehiclePhotoPicker,
    this.vehicleMultiPhotoPicker,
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

  // Step 1 Local Controllers & Dropdown Field Keys
  final TextEditingController _vehicleNameController = TextEditingController();
  final TextEditingController _regNumberController = TextEditingController();
  final TextEditingController _seatingCapacityController =
      TextEditingController();
  final TextEditingController _pricePerKmController = TextEditingController();
  final TextEditingController _baseCityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _mfgYearController = TextEditingController();
  final TextEditingController _vehicleDescriptionController =
      TextEditingController();

  final GlobalKey _vehicleCategoryFieldKey = GlobalKey();
  final GlobalKey _acTypeFieldKey = GlobalKey();
  final GlobalKey _seatingLayoutFieldKey = GlobalKey();
  final GlobalKey _fuelTypeFieldKey = GlobalKey();
  final GlobalKey _listingStatusFieldKey = GlobalKey();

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
                            'JPG, JPEG, PNG, WEBP, or PDF (Max 4 MB)',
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
                  subtitle: 'Select JPG, JPEG, PNG, or WEBP image from gallery',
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
                  subtitle: 'Select JPG, JPEG, PNG, WEBP, or PDF document',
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
    _vehicleNameController.text = listing.editVehicleName ?? '';
    _regNumberController.text = listing.editRegNumber ?? '';
    _seatingCapacityController.text = listing.seatingCapacity;
    _pricePerKmController.text = listing.pricePerKm;
    _baseCityController.text = listing.baseCity;
    _stateController.text = listing.state;
    _mfgYearController.text = listing.mfgYear;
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OwnerVehicleListingProvider>().loadDropdownMasterList();
    });
  }

  @override
  void dispose() {
    _stepAnimController.dispose();
    _vehicleNameController.dispose();
    _regNumberController.dispose();
    _seatingCapacityController.dispose();
    _pricePerKmController.dispose();
    _baseCityController.dispose();
    _stateController.dispose();
    _mfgYearController.dispose();
    _vehicleDescriptionController.dispose();
    super.dispose();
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
    int? galleryIndex,
  }) {
    if (targetSlot == OwnerVehicleListingProvider.coverPhotoSlot &&
        listingProvider.hasCoverPhoto) {
      return true;
    }
    if (targetSlot == OwnerVehicleListingProvider.galleryPhotoSlot &&
        galleryIndex != null &&
        galleryIndex >= 0 &&
        galleryIndex < listingProvider.galleryPhotos.length) {
      return true;
    }
    return false;
  }

  Future<PickedDocumentData?> _pickSingleLocalImageFromDevice({
    required String dialogTitle,
  }) async {
    final PlatformFile? file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.custom,
      allowedExtensions:
          FormValidationHelper.allowedVehiclePhotoExtensions.toList(growable: false),
    );
    if (file == null) return null;
    return _platformFileToPickedPhoto(file);
  }

  Future<List<PickedDocumentData>?> _pickMultipleLocalImagesFromDevice() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      dialogTitle: 'Select Gallery / 360° Exterior Photos',
      type: FileType.custom,
      allowedExtensions:
          FormValidationHelper.allowedVehiclePhotoExtensions.toList(growable: false),
    );
    if (files.isEmpty) return null;
    final List<PickedDocumentData> results = <PickedDocumentData>[];
    for (final file in files) {
      results.add(await _platformFileToPickedPhoto(file));
    }
    return results;
  }

  Future<PickedDocumentData> _platformFileToPickedPhoto(PlatformFile file) async {
    final String? rawPath = file.path?.trim();
    final String resolvedPath = rawPath != null && rawPath.isNotEmpty
        ? rawPath
        : '';
    int? resolvedSize = await file.length();
    if (resolvedSize == null && resolvedPath.isNotEmpty) {
      final f = File(resolvedPath);
      if (await f.exists()) {
        resolvedSize = await f.length();
      }
    }
    final String resolvedName = file.name.trim().isNotEmpty
        ? file.name.trim()
        : (resolvedPath.isNotEmpty
            ? resolvedPath.split(RegExp(r'[/\\]')).last.trim()
            : '');
    return PickedDocumentData(
      fileName: resolvedName,
      filePath: resolvedPath.isNotEmpty ? resolvedPath : null,
      fileSizeBytes: resolvedSize,
    );
  }

  Future<String?> _applyPickedVehiclePhoto(
    OwnerVehicleListingProvider listingProvider, {
    required PickedDocumentData picked,
    required String targetSlot,
    int? galleryIndex,
  }) async {
    if (picked.readError != null && picked.readError!.trim().isNotEmpty) {
      return picked.readError!;
    }
    final trimmedPath = picked.filePath?.trim() ?? '';
    final String fileNameOrPath =
        trimmedPath.isNotEmpty ? trimmedPath : picked.fileName.trim();
    int? fileSizeBytes = picked.fileSizeBytes ?? picked.bytes?.length;
    if (fileSizeBytes == null && trimmedPath.isNotEmpty) {
      final file = File(trimmedPath);
      if (await file.exists()) {
        fileSizeBytes = await file.length();
      }
    }
    return listingProvider.validateAndSetVehiclePhoto(
      slot: targetSlot,
      fileNameOrPath: fileNameOrPath,
      fileSizeBytes: fileSizeBytes,
      galleryIndex: galleryIndex,
    );
  }

  Future<void> _pickImageForSlot(
    ImageSource source, {
    required String targetSlot,
    int? galleryIndex,
  }) async {
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final isReplacing = _isReplacingExistingPhotoSlot(
      listingProvider,
      targetSlot: targetSlot,
      galleryIndex: galleryIndex,
    );
    final bool isMultiGalleryAdd =
        source == ImageSource.gallery &&
        targetSlot == OwnerVehicleListingProvider.galleryPhotoSlot &&
        !isReplacing;

    if (targetSlot == OwnerVehicleListingProvider.galleryPhotoSlot &&
        !isReplacing &&
        listingProvider.galleryPhotos.length >=
            OwnerVehicleListingProvider.maxGalleryPhotos) {
      _showPhotoFeedback(
        'Maximum ${OwnerVehicleListingProvider.maxGalleryPhotos} gallery photos allowed',
        isError: true,
      );
      return;
    }

    try {
      if (isMultiGalleryAdd) {
        final List<PickedDocumentData>? pickedBatch;
        if (widget.vehicleMultiPhotoPicker != null) {
          pickedBatch = await widget.vehicleMultiPhotoPicker!();
        } else if (widget.vehiclePhotoPicker != null) {
          final single = await widget.vehiclePhotoPicker!(ImageSource.gallery);
          pickedBatch = single != null
              ? <PickedDocumentData>[single]
              : const <PickedDocumentData>[];
        } else {
          pickedBatch = await _pickMultipleLocalImagesFromDevice();
        }

        if (pickedBatch == null || pickedBatch.isEmpty || !mounted) return;

        String? firstError;
        bool reachedLimit = false;
        for (final picked in pickedBatch) {
          if (listingProvider.galleryPhotos.length >=
              OwnerVehicleListingProvider.maxGalleryPhotos) {
            reachedLimit = true;
            break;
          }
          final err = await _applyPickedVehiclePhoto(
            listingProvider,
            picked: picked,
            targetSlot: targetSlot,
          );
          if (!mounted) return;
          if (err != null && firstError == null) {
            firstError = err;
          }
        }
        if (firstError != null) {
          _showPhotoFeedback(firstError, isError: true);
        } else if (reachedLimit) {
          _showPhotoFeedback(
            'Added up to ${OwnerVehicleListingProvider.maxGalleryPhotos} gallery photos maximum',
            isError: true,
          );
        }
        return;
      }

      if (source == ImageSource.gallery) {
        final PickedDocumentData? picked = widget.vehiclePhotoPicker != null
            ? await widget.vehiclePhotoPicker!(ImageSource.gallery)
            : await _pickSingleLocalImageFromDevice(
                dialogTitle:
                    targetSlot == OwnerVehicleListingProvider.coverPhotoSlot
                        ? 'Select Main Cover Photo'
                        : 'Replace Gallery Photo',
              );
        if (picked == null || !mounted) return;
        final error = await _applyPickedVehiclePhoto(
          listingProvider,
          picked: picked,
          targetSlot: targetSlot,
          galleryIndex: galleryIndex,
        );
        if (error != null && mounted) {
          _showPhotoFeedback(error, isError: true);
        }
        return;
      }

      // Camera capture continues using ImagePicker (or injected test picker).
      if (widget.vehiclePhotoPicker != null) {
        final PickedDocumentData? picked =
            await widget.vehiclePhotoPicker!(ImageSource.camera);
        if (picked == null || !mounted) return;
        final error = await _applyPickedVehiclePhoto(
          listingProvider,
          picked: picked,
          targetSlot: targetSlot,
          galleryIndex: galleryIndex,
        );
        if (error != null && mounted) {
          _showPhotoFeedback(error, isError: true);
        }
      } else {
        final ImagePicker picker = ImagePicker();
        final XFile? image = await picker.pickImage(
          source: ImageSource.camera,
        );
        if (image == null || !mounted) return;
        final String fileNameOrPath =
            image.path.trim().isNotEmpty ? image.path : image.name;
        int? fileSizeBytes;
        try {
          fileSizeBytes = await image.length();
        } catch (_) {
          if (image.path.isNotEmpty && File(image.path).existsSync()) {
            fileSizeBytes = await File(image.path).length();
          }
        }
        if (!mounted) return;
        final error = listingProvider.validateAndSetVehiclePhoto(
          slot: targetSlot,
          fileNameOrPath: fileNameOrPath,
          fileSizeBytes: fileSizeBytes,
          galleryIndex: galleryIndex,
        );
        if (error != null) {
          _showPhotoFeedback(error, isError: true);
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _showAddPhotoPickerOptions({
    required String targetSlot,
    int? galleryIndex,
  }) {
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final isReplacing = _isReplacingExistingPhotoSlot(
      listingProvider,
      targetSlot: targetSlot,
      galleryIndex: galleryIndex,
    );
    if (targetSlot == OwnerVehicleListingProvider.galleryPhotoSlot &&
        !isReplacing &&
        listingProvider.galleryPhotos.length >=
            OwnerVehicleListingProvider.maxGalleryPhotos) {
      _showPhotoFeedback(
        'Maximum ${OwnerVehicleListingProvider.maxGalleryPhotos} gallery photos allowed',
        isError: true,
      );
      return;
    }

    final slotTitle = targetSlot == OwnerVehicleListingProvider.coverPhotoSlot
        ? 'Main Cover Photo'
        : 'Gallery / 360° Exterior Photo';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          key: const ValueKey('vehicle_photo_picker_sheet'),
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
                          'JPG, JPEG, PNG, or WEBP (Max 4 MB per image)',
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
              _buildUploadOptionTile(
                optionKey: const ValueKey('photo_option_gallery'),
                icon: Icons.photo_library_rounded,
                title: 'Gallery',
                subtitle: targetSlot ==
                            OwnerVehicleListingProvider.galleryPhotoSlot &&
                        !isReplacing
                    ? 'Browse local images (select one or more)'
                    : 'Browse local images on this device',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImageForSlot(
                    ImageSource.gallery,
                    targetSlot: targetSlot,
                    galleryIndex: galleryIndex,
                  );
                },
              ),
              SizedBox(height: (12).h),
              _buildUploadOptionTile(
                optionKey: const ValueKey('photo_option_camera'),
                icon: Icons.camera_alt_rounded,
                title: 'Camera',
                subtitle: 'Take a photo using camera',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImageForSlot(
                    ImageSource.camera,
                    targetSlot: targetSlot,
                    galleryIndex: galleryIndex,
                  );
                },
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
      case 'USB Ports':
        assetPath =
            'Assets/owner_module/owner_homescreen_assets/charge_icon_2.png';
        fallbackIcon = Icons.usb_rounded;
      case 'LED TV Audio':
        assetPath = 'Assets/owner_module/owner_homescreen_assets/tv_icon_3.png';
        fallbackIcon = Icons.tv_rounded;
      case 'Fast Wi-Fi':
        fallbackIcon = Icons.wifi_rounded;
      case 'Water Bottles':
        fallbackIcon = Icons.local_drink_outlined;
      case 'First Aid Kit':
        fallbackIcon = Icons.medical_services_outlined;
      case 'Fire Safety':
        fallbackIcon = Icons.local_fire_department_outlined;
      case 'Pushback Seats':
        assetPath =
            'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png';
        fallbackIcon = Icons.event_seat_rounded;
      case 'Luggage Space':
        assetPath =
            'Assets/owner_module/owner_homescreen_assets/lagage_icon_5.png';
        fallbackIcon = Icons.luggage_outlined;
      case 'Music System':
        assetPath = 'Assets/traveller_module/home_assets/music_icon_1.png';
        fallbackIcon = Icons.music_note_rounded;
      case 'GPS Tracking':
        fallbackIcon = Icons.gps_fixed_rounded;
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
    FocusScope.of(context).unfocus();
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

  void _clearStepControllersForNewListing(OwnerVehicleListingProvider provider) {
    _vehicleNameController.clear();
    _regNumberController.clear();
    _seatingCapacityController.text = provider.seatingCapacity;
    _pricePerKmController.text = provider.pricePerKm;
    _baseCityController.text = provider.baseCity;
    _stateController.text = provider.state;
    _mfgYearController.text = provider.mfgYear;
    _vehicleDescriptionController.text = provider.vehicleDescription;
  }

  Future<void> _showSuccessDialog({
    String? busId,
    String? apiMessage,
    bool isUpdate = false,
  }) async {
    final trimmedMessage = apiMessage?.trim() ?? '';
    final String heading = isUpdate
        ? 'Bus Listing Updated'
        : 'Bus Listing Published';
    final String subtitle = trimmedMessage.isNotEmpty
        ? (busId != null && busId.trim().isNotEmpty
            ? '$trimmedMessage (Bus ID: #$busId)'
            : trimmedMessage)
        : (busId != null && busId.trim().isNotEmpty
            ? 'Submitted for verification (Bus ID: #$busId).'
            : 'Your bus listing has been submitted for verification.');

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
                    heading,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: (18).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (6).h),
                  Text(
                    subtitle,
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
      if (isUpdate && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const OwnerHomeScreen(),
          ),
          (route) => false,
        );
      }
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
              _buildStepperHeader(),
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
                            final step = context
                                .watch<OwnerVehicleListingProvider>()
                                .currentStep;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (step == 1) _buildStep1BusDetails(),
                                if (step == 2) _buildStep2AmenitiesAndPhotos(),
                                if (step == 3) _buildStep3DocumentsAndReview(),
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

  /// 3-Step Progress Stepper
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
                label: 'Bus Details',
                width: (82).w,
                currentStep: currentStep,
              ),
              _buildStepLabel(
                stepNum: 2,
                label: 'Amenities & Photos',
                width: (106).w,
                currentStep: currentStep,
              ),
              _buildStepLabel(
                stepNum: 3,
                label: 'Documents & Review',
                width: (104).w,
                currentStep: currentStep,
              ),
            ],
          ),
        ],
      ),
    );
  }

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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: (9).sp,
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
  // STEP 1: BUS DETAILS
  // ===========================================================================
  Widget _buildStep1BusDetails() {
    final listingProvider = context.watch<OwnerVehicleListingProvider>();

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
          SizedBox(height: (4).h),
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
                    Text(
                      'Bus Details',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      'Enter your bus information accurate to RC.',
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
          if (listingProvider.isDropdownLoading) ...[
            SizedBox(height: (12).h),
            Container(
              key: const ValueKey('dropdown_loading_banner'),
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: const Color(0xFFCCFBF1)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.sync_rounded,
                    size: (15).sp,
                    color: cyanBrand,
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Text(
                      'Loading vehicle options...',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: darkText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (listingProvider.dropdownError != null) ...[
            SizedBox(height: (12).h),
            Container(
              key: const ValueKey('dropdown_error_banner'),
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: (16).sp,
                    color: FormValidationHelper.errorBorderColor,
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Text(
                      listingProvider.hasLoadedRemoteDropdowns
                          ? 'Using cached options. ${listingProvider.dropdownError!}'
                          : listingProvider.dropdownError!,
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('dropdown_retry_button'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: (8).w),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      context
                          .read<OwnerVehicleListingProvider>()
                          .loadDropdownMasterList(forceRefresh: true);
                    },
                    child: Text(
                      'Retry',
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
          ],
          SizedBox(height: (20).h),

          // 1. Bus Name *
          _buildFieldLabel('Bus Name *'),
          SizedBox(height: (8).h),
          _buildTextInputField(
            containerKey: const ValueKey('vehicle_name_container'),
            inputKey: const ValueKey('vehicle_name_input'),
            controller: _vehicleNameController,
            hintText: 'e.g. Volvo B11R Sleeper',
            iconPath:
                'Assets/owner_module/owner_homescreen_assets/listing_icone_1.png',
            fallbackIcon: Icons.directions_bus_outlined,
            hasError:
                listingProvider.step1InvalidFields.contains('vehicle_name'),
            errorText: listingProvider.step1FieldErrors['vehicle_name'],
          ),
          SizedBox(height: (16).h),

          // 2. Registration Number *
          _buildFieldLabel('Registration Number *'),
          SizedBox(height: (8).h),
          _buildTextInputField(
            containerKey: const ValueKey('reg_number_container'),
            inputKey: const ValueKey('reg_number_input'),
            controller: _regNumberController,
            hintText: 'e.g. TN 38 AB 4567',
            icon: Icons.credit_card_outlined,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: const [
              IndianVehicleRegNumberFormatter(),
            ],
            hasError: listingProvider.step1InvalidFields.contains('reg_number'),
            errorText: listingProvider.step1FieldErrors['reg_number'],
          ),
          SizedBox(height: (16).h),

          // 3. Vehicle Category *
          _buildFieldLabel('Vehicle Category *'),
          SizedBox(height: (8).h),
          _buildPresetDropdownField(
            fieldKey: _vehicleCategoryFieldKey,
            containerKey: const ValueKey('vehicle_category_container'),
            dropdownKey: const ValueKey('vehicle_category_dropdown'),
            fallbackIcon: Icons.category_outlined,
            value: listingProvider.vehicleCategory,
            hintText: 'Select vehicle category',
            items: OwnerVehicleListingProvider.vehicleCategoryOptions,
            hasError: listingProvider.step1InvalidFields
                .contains('vehicle_category'),
            errorText: listingProvider.step1FieldErrors['vehicle_category'],
            onSelected: (selected) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setVehicleCategory(selected);
            },
          ),
          SizedBox(height: (16).h),

          // 4. Seating Capacity * & 5. AC Type * Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Seating Capacity *'),
                    SizedBox(height: (8).h),
                    _buildTextInputField(
                      containerKey:
                          const ValueKey('seating_capacity_container'),
                      inputKey: const ValueKey('seating_capacity_input'),
                      controller: _seatingCapacityController,
                      hintText: 'e.g. 45',
                      iconPath:
                          'Assets/traveller_module/home_assets/seat_icon_1.png',
                      fallbackIcon: Icons.airline_seat_recline_normal_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      hasError: listingProvider.step1InvalidFields
                          .contains('seating_capacity'),
                      errorText:
                          listingProvider.step1FieldErrors['seating_capacity'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setSeatingCapacity(val);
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
                    _buildFieldLabel('AC Type *'),
                    SizedBox(height: (8).h),
                    _buildPresetDropdownField(
                      fieldKey: _acTypeFieldKey,
                      containerKey: const ValueKey('ac_type_container'),
                      dropdownKey: const ValueKey('ac_type_dropdown'),
                      iconPath:
                          'Assets/traveller_module/home_assets/ac_icone_1.png',
                      fallbackIcon: Icons.ac_unit_rounded,
                      value: listingProvider.acType,
                      hintText: 'Select AC type',
                      items: OwnerVehicleListingProvider.acTypeOptions,
                      hasError: listingProvider.step1InvalidFields
                          .contains('ac_type'),
                      errorText: listingProvider.step1FieldErrors['ac_type'],
                      onSelected: (selected) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setAcType(selected);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (16).h),

          // 6. Seating Layout (Optional) & 7. Fuel Type (Optional)
          _buildFieldLabel('Seating Layout'),
          SizedBox(height: (8).h),
          _buildPresetDropdownField(
            fieldKey: _seatingLayoutFieldKey,
            containerKey: const ValueKey('seating_layout_container'),
            dropdownKey: const ValueKey('seating_layout_dropdown'),
            iconPath:
                'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png',
            fallbackIcon: Icons.grid_view_outlined,
            value: listingProvider.seatingLayout,
            hintText: 'Select seating layout (optional)',
            items: OwnerVehicleListingProvider.seatingLayoutOptions,
            allowClear: true,
            hasError:
                listingProvider.step1InvalidFields.contains('seating_layout'),
            errorText: listingProvider.step1FieldErrors['seating_layout'],
            onSelected: (selected) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setSeatingLayout(selected);
            },
          ),
          SizedBox(height: (16).h),

          // 7. Fuel Type (Optional)
          _buildFieldLabel('Fuel Type'),
          SizedBox(height: (8).h),
          _buildPresetDropdownField(
            fieldKey: _fuelTypeFieldKey,
            containerKey: const ValueKey('fuel_type_container'),
            dropdownKey: const ValueKey('fuel_type_dropdown'),
            iconPath: 'Assets/traveller_module/home_assets/fuel_icon_1.png',
            fallbackIcon: Icons.local_gas_station_outlined,
            value: listingProvider.fuelType,
            hintText: 'Select fuel type (optional)',
            items: OwnerVehicleListingProvider.fuelTypeOptions,
            allowClear: true,
            hasError: listingProvider.step1InvalidFields.contains('fuel_type'),
            errorText: listingProvider.step1FieldErrors['fuel_type'],
            onSelected: (selected) {
              context.read<OwnerVehicleListingProvider>().setFuelType(selected);
            },
          ),
          SizedBox(height: (16).h),

          // 8. Listing Status (positioned right after Fuel Type, matching web)
          _buildFieldLabel('Listing Status'),
          SizedBox(height: (8).h),
          _buildPresetDropdownField(
            fieldKey: _listingStatusFieldKey,
            containerKey: const ValueKey('listing_status_container'),
            dropdownKey: const ValueKey('listing_status_dropdown'),
            fallbackIcon: Icons.toggle_on_outlined,
            value: listingProvider.listingStatus,
            hintText: 'Select status',
            items: OwnerVehicleListingProvider.listingStatusOptions,
            onSelected: (selected) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setListingStatus(selected);
            },
          ),
          SizedBox(height: (16).h),

          // 9. Price per km (₹) *
          _buildFieldLabel('Price per km (₹) *'),
          SizedBox(height: (8).h),
          _buildTextInputField(
            containerKey: const ValueKey('price_per_km_container'),
            inputKey: const ValueKey('price_per_km_input'),
            controller: _pricePerKmController,
            hintText: 'e.g. 24',
            icon: Icons.currency_rupee_rounded,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            hasError:
                listingProvider.step1InvalidFields.contains('price_per_km'),
            errorText: listingProvider.step1FieldErrors['price_per_km'],
            onChanged: (val) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setPricePerKm(val);
            },
          ),
          SizedBox(height: (16).h),

          // 10. Base City * & 11. State (Optional, pre-filled Tamil Nadu) Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Base City *'),
                    SizedBox(height: (8).h),
                    _buildTextInputField(
                      containerKey: const ValueKey('base_city_container'),
                      inputKey: const ValueKey('base_city_input'),
                      controller: _baseCityController,
                      hintText: 'e.g. Coimbatore',
                      icon: Icons.location_city_outlined,
                      hasError: listingProvider.step1InvalidFields
                          .contains('base_city'),
                      errorText: listingProvider.step1FieldErrors['base_city'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setBaseCity(val);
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
                    _buildFieldLabel('State'),
                    SizedBox(height: (8).h),
                    _buildTextInputField(
                      containerKey: const ValueKey('state_container'),
                      inputKey: const ValueKey('state_input'),
                      controller: _stateController,
                      hintText: 'e.g. Tamil Nadu',
                      icon: Icons.map_outlined,
                      hasError:
                          listingProvider.step1InvalidFields.contains('state'),
                      errorText: listingProvider.step1FieldErrors['state'],
                      onChanged: (val) {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .setState(val);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (16).h),

          // 12. Model Year (Optional)
          _buildFieldLabel('Model Year'),
          SizedBox(height: (8).h),
          _buildTextInputField(
            containerKey: const ValueKey('mfg_year_container'),
            inputKey: const ValueKey('mfg_year_input'),
            controller: _mfgYearController,
            hintText: 'e.g. 2023',
            icon: Icons.calendar_today_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            hasError:
                listingProvider.step1InvalidFields.contains('mfg_year'),
            errorText: listingProvider.step1FieldErrors['mfg_year'],
            onChanged: (val) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setMfgYear(val);
            },
          ),
          SizedBox(height: (16).h),

          // 13. Description (Optional multiline)
          _buildFieldLabel('Description'),
          SizedBox(height: (8).h),
          _buildTextInputField(
            containerKey: const ValueKey('vehicle_description_container'),
            inputKey: const ValueKey('vehicle_description_input'),
            controller: _vehicleDescriptionController,
            hintText: 'Add optional bus description or highlights',
            icon: Icons.notes_rounded,
            minLines: 2,
            maxLines: 4,
            onChanged: (val) {
              context
                  .read<OwnerVehicleListingProvider>()
                  .setVehicleDescription(val);
            },
          ),
          SizedBox(height: (12).h),
        ],
      ),
    );
  }

  // ===========================================================================
  // STEP 2: AMENITIES & PHOTOS
  // ===========================================================================
  Widget _buildStep2AmenitiesAndPhotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildAmenitiesCard(),
        SizedBox(height: (14).h),
        _buildVehiclePhotosCard(),
      ],
    );
  }

  Widget _buildAmenitiesCard() {
    final listingProvider = context.watch<OwnerVehicleListingProvider>();
    final selected = listingProvider.orderedSelectedAmenities;
    final bool hasSelection = selected.isNotEmpty;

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
          Row(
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
                    'Assets/owner_module/owner_homescreen_assets/amenities_icon_1.png',
                    width: (20).w,
                    height: (20).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.stars_rounded,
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
                    Text(
                      'Amenities',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (1.5).h),
                    Text(
                      'Select available onboard facilities (optional).',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        color: subText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),
          GestureDetector(
            key: const ValueKey('step2_amenities_field'),
            behavior: HitTestBehavior.opaque,
            onTap: _showAmenitiesBottomSheet,
            child: Container(
              key: const ValueKey('step2_amenities_container'),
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
                            key: const ValueKey('step2_amenities_placeholder'),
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
                                    key: ValueKey('step2_amenity_chip_$amenity'),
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
                                                .read<
                                                    OwnerVehicleListingProvider>()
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
          ),
        ],
      ),
    );
  }

  /// Photos Card: Main Cover Photo (1) + Gallery / 360° Exterior Photos (up to 36)
  Widget _buildVehiclePhotosCard() {
    final listingProvider = context.watch<OwnerVehicleListingProvider>();
    final coverPhoto = listingProvider.coverPhoto;
    final galleryPhotos = listingProvider.galleryPhotos;
    final int totalSelected = (coverPhoto != null ? 1 : 0) + galleryPhotos.length;

    final String bannerMessage = totalSelected == 0
        ? 'No photos uploaded yet (optional • JPG/JPEG/PNG/WEBP, max 4 MB each)'
        : '${coverPhoto != null ? 'Main Cover Photo added' : 'No Main Cover Photo'} • ${galleryPhotos.length}/${OwnerVehicleListingProvider.maxGalleryPhotos} gallery photos';

    return Container(
      key: const ValueKey('vehicle_photos_card'),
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
                    Text(
                      'Vehicle Photos',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (1.5).h),
                    Text(
                      'Upload a Main Cover Photo and Gallery / 360° Exterior Photos (Max 4 MB each).',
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
          SizedBox(height: (16).h),

          // 1. Main Cover Photo
          _buildFieldLabel('Main Cover Photo'),
          SizedBox(height: (8).h),
          _buildCoverPhotoSlot(coverPhoto),
          SizedBox(height: (16).h),

          // 2. Gallery / 360° Exterior Photos
          _buildFieldLabel('Gallery / 360° Exterior Photos (Up to 36)'),
          SizedBox(height: (8).h),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                ...galleryPhotos.asMap().entries.map((entry) {
                  return Padding(
                    padding: EdgeInsets.only(right: (10).w),
                    child: _buildPhotoItemContainer(
                      containerKey: ValueKey('photo_slot_gallery_${entry.key}'),
                      removeButtonKey: ValueKey(
                        'remove_gallery_photo_${entry.key}',
                      ),
                      label: entry.value['label'] ?? 'Gallery ${entry.key + 1}',
                      path: entry.value['path'] ?? '',
                      onTapImage: () => _showAddPhotoPickerOptions(
                        targetSlot:
                            OwnerVehicleListingProvider.galleryPhotoSlot,
                        galleryIndex: entry.key,
                      ),
                      onRemove: () => context
                          .read<OwnerVehicleListingProvider>()
                          .removeGalleryPhotoAt(entry.key),
                    ),
                  );
                }),
                if (galleryPhotos.length <
                    OwnerVehicleListingProvider.maxGalleryPhotos)
                  _buildAddGalleryPhotoButton(),
              ],
            ),
          ),
          SizedBox(height: (16).h),

          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: (10).w,
              vertical: (6).h,
            ),
            decoration: BoxDecoration(
              color: totalSelected > 0
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular((8).r),
              border: Border.all(
                color: totalSelected > 0
                    ? const Color(0xFFA7F3D0)
                    : borderColor,
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  totalSelected > 0
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: totalSelected > 0 ? const Color(0xFF047857) : subText,
                  size: (14).sp,
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    bannerMessage,
                    style: GoogleFonts.poppins(
                      fontSize: (9).sp,
                      fontWeight: FontWeight.w500,
                      color:
                          totalSelected > 0 ? const Color(0xFF047857) : subText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverPhotoSlot(Map<String, String>? coverPhoto) {
    if (coverPhoto == null) {
      return GestureDetector(
        key: const ValueKey('add_cover_photo_button'),
        onTap: () => _showAddPhotoPickerOptions(
          targetSlot: OwnerVehicleListingProvider.coverPhotoSlot,
        ),
        child: Container(
          key: const ValueKey('photo_slot_cover'),
          width: (118).w,
          height: (100).h,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular((12).r),
            border: Border.all(
              color: const Color(0xFFCBD5E1),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_a_photo_outlined,
                color: cyanBrand,
                size: (22).sp,
              ),
              SizedBox(height: (6).h),
              Text(
                'Cover Photo',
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
      containerKey: const ValueKey('photo_slot_cover'),
      removeButtonKey: const ValueKey('remove_cover_photo_button'),
      label: coverPhoto['label'] ?? 'Cover Photo',
      path: coverPhoto['path'] ?? '',
      onTapImage: () => _showAddPhotoPickerOptions(
        targetSlot: OwnerVehicleListingProvider.coverPhotoSlot,
      ),
      onRemove: () =>
          context.read<OwnerVehicleListingProvider>().clearCoverPhoto(),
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
                  ? _buildPhotoPlaceholder()
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildPhotoPlaceholder(),
                    ),
            ),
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

  Widget _buildAddGalleryPhotoButton() {
    return GestureDetector(
      key: const ValueKey('add_gallery_photo_button'),
      onTap: () => _showAddPhotoPickerOptions(
        targetSlot: OwnerVehicleListingProvider.galleryPhotoSlot,
      ),
      child: Container(
        width: (100).w,
        height: (100).h,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular((12).r),
          border: Border.all(
            color: const Color(0xFFCBD5E1),
            width: 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              color: cyanBrand,
              size: (22).sp,
            ),
            SizedBox(height: (6).h),
            Text(
              'Add Photo',
              style: GoogleFonts.poppins(
                fontSize: (10).sp,
                fontWeight: FontWeight.w600,
                color: darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // STEP 3: DOCUMENTS & REVIEW
  // ===========================================================================
  Widget _buildStep3DocumentsAndReview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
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
                    'Optional vehicle documents (JPG, JPEG, PNG, WEBP, PDF • Max 4 MB)',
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
              // 1. Vehicle RC (optional)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('rc');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_rc_tile'),
                    docKey: 'rc',
                    title: 'Vehicle RC',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'JPG / JPEG / PNG / WEBP / PDF (Max 4MB)',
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
                    onUpload: () => _handleDocumentUpload('rc', 'Vehicle RC'),
                    onView: () => _handleDocumentView('rc', 'Vehicle RC'),
                    onDelete: () => _handleDocumentDelete('rc', 'Vehicle RC'),
                  );
                },
              ),
              SizedBox(height: (14).h),

              // 2. Tourist Permit (optional)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('permit');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_permit_tile'),
                    docKey: 'permit',
                    title: 'Tourist Permit',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'JPG / JPEG / PNG / WEBP / PDF (Max 4MB)',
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
                    onUpload: () =>
                        _handleDocumentUpload('permit', 'Tourist Permit'),
                    onView: () =>
                        _handleDocumentView('permit', 'Tourist Permit'),
                    onDelete: () =>
                        _handleDocumentDelete('permit', 'Tourist Permit'),
                  );
                },
              ),
              SizedBox(height: (14).h),

              // 3. Fitness Certificate (FC) (optional)
              Builder(
                builder: (context) {
                  final listing = context.watch<OwnerVehicleListingProvider>();
                  final selectedDoc = listing.getSelectedDocument('fitness');
                  return _buildDocumentTile(
                    tileKey: const ValueKey('doc_fitness_tile'),
                    docKey: 'fitness',
                    title: 'Fitness Certificate (FC)',
                    subtitle: selectedDoc != null
                        ? '${selectedDoc.fileName} (${selectedDoc.formattedSize})'
                        : 'JPG / JPEG / PNG / WEBP / PDF (Max 4MB)',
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
                      'Fitness Certificate (FC)',
                    ),
                    onView: () => _handleDocumentView(
                      'fitness',
                      'Fitness Certificate (FC)',
                    ),
                    onDelete: () => _handleDocumentDelete(
                      'fitness',
                      'Fitness Certificate (FC)',
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        SizedBox(height: (18).h),

        // Review & Publish Info Box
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
                          'Review & Publish',
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        SizedBox(height: (2).h),
                        Text(
                          "Your bus listing will be reviewed before going live. Preview your details before saving locally.",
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

        // Confirmation Checkbox
        Builder(
          builder: (context) {
            final confirmedAccuracy = context
                .watch<OwnerVehicleListingProvider>()
                .confirmedAccuracy;
            return GestureDetector(
              key: const ValueKey('listing_confirm_checkbox'),
              behavior: HitTestBehavior.opaque,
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
                      'I confirm that the bus information and uploaded documents are accurate.',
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
                  border: Border.all(
                    color: const Color(0xFFBAE6FD),
                    width: 0.8,
                  ),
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
          key: const ValueKey('listing_step1_next_button'),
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
                        'Please fill in all required bus details (*).',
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
                  'Next: Amenities & Photos',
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
                key: const ValueKey('listing_step2_next_button'),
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
                              'Please review the highlighted sections.',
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
                        'Next: Documents & Review',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (12.5).sp,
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
                            final messenger = ScaffoldMessenger.of(context);
                            AuthProvider? authProvider;
                            try {
                              authProvider = context.read<AuthProvider>();
                            } catch (_) {}

                            final bool wasEditMode = provider.isEditMode;
                            final String submittedName =
                                _vehicleNameController.text;
                            final String submittedReg =
                                _regNumberController.text;

                            final outcome = wasEditMode
                                ? await provider.updateBusListing(
                                    vehicleName: submittedName,
                                    regNumber: submittedReg,
                                  )
                                : await provider.submitBusListing(
                                    vehicleName: submittedName,
                                    regNumber: submittedReg,
                                  );

                            if (!mounted) return;

                            if (!outcome.success) {
                              if (outcome.failingStep == 1) {
                                _goToStep(1);
                              } else if (outcome.failingStep == 2) {
                                _goToStep(2);
                              }
                              if (outcome.unauthorized && authProvider != null) {
                                try {
                                  await authProvider.logout();
                                } catch (_) {}
                              }
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(outcome.message),
                                  backgroundColor:
                                      FormValidationHelper.errorBorderColor,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                              return;
                            }

                            provider.resetListingForm();
                            _clearStepControllersForNewListing(provider);

                            await _showSuccessDialog(
                              busId: outcome.busId,
                              apiMessage: outcome.message,
                              isUpdate: wasEditMode,
                            );
                          }
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSubmitting)
                          SizedBox(
                            width: (16).w,
                            height: (16).w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                        else
                          Icon(
                            Icons.check_rounded,
                            size: (18).sp,
                            color: isConfirmed
                                ? Colors.black
                                : Colors.black.withValues(alpha: 0.45),
                          ),
                        SizedBox(width: (6).w),
                        Flexible(
                          child: Text(
                            isSubmitting
                                ? (listingProvider.isEditMode
                                    ? 'Updating...'
                                    : 'Publishing...')
                                : (listingProvider.isEditMode
                                    ? 'Update Bus Listing'
                                    : 'Publish Bus Listing'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (13).sp,
                              fontWeight: FontWeight.w700,
                              color: isConfirmed || isSubmitting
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
    TextInputType? keyboardType,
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
                  keyboardType: keyboardType,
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

  Future<String?> _showSelectionMenu({
    required GlobalKey fieldKey,
    required List<String> items,
    required String currentValue,
    bool allowClear = false,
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
      items: [
        if (allowClear && currentValue.trim().isNotEmpty)
          PopupMenuItem<String>(
            value: '',
            height: (38).h,
            child: Text(
              'Clear Selection',
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w500,
                color: subText,
              ),
            ),
          ),
        ...items.map((item) {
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
        }),
      ],
    );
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
    bool allowClear = false,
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
              allowClear: allowClear,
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

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';

/// Result returned by [DocumentPickerService] after camera, gallery, or file
/// selection. `null` from picker methods indicates user cancellation.
class PickedDocumentData {
  final String fileName;
  final String? filePath;
  final Uint8List? bytes;
  final int? fileSizeBytes;
  final String? readError;

  const PickedDocumentData({
    required this.fileName,
    this.filePath,
    this.bytes,
    this.fileSizeBytes,
    this.readError,
  });

  const PickedDocumentData.error(
    String errorMessage, {
    String fileName = '',
  }) : this(
          fileName: fileName,
          readError: errorMessage,
        );
}

/// Abstract service for picking vehicle verification documents so UI flows can
/// use real platform pickers in production and mocks in automated tests.
abstract class DocumentPickerService {
  Future<PickedDocumentData?> pickFromCamera();
  Future<PickedDocumentData?> pickFromGallery();
  Future<PickedDocumentData?> pickDocumentFile();
}

/// Production implementation backed by `image_picker` and `file_picker`.
class DefaultDocumentPickerService implements DocumentPickerService {
  DefaultDocumentPickerService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<PickedDocumentData?> pickFromCamera() =>
      _pickImage(ImageSource.camera);

  @override
  Future<PickedDocumentData?> pickFromGallery() =>
      _pickImage(ImageSource.gallery);

  Future<PickedDocumentData?> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
      );
      if (image == null) return null;

      final String resolvedName = _resolveFileName(image.name, image.path);
      final int reportedLength = await image.length();
      final String? preReadError = FormValidationHelper.validateDocumentFile(
        fileNameOrPath: resolvedName,
        fileSizeBytes: reportedLength,
      );
      if (preReadError != null) {
        return PickedDocumentData(
          fileName: resolvedName,
          filePath: image.path,
          fileSizeBytes: reportedLength,
          readError: preReadError,
        );
      }

      final Uint8List bytes = await image.readAsBytes();
      final String? postReadError = FormValidationHelper.validateDocumentFile(
        fileNameOrPath: resolvedName,
        fileSizeBytes: bytes.length,
      );
      if (postReadError != null) {
        return PickedDocumentData(
          fileName: resolvedName,
          filePath: image.path,
          fileSizeBytes: bytes.length,
          readError: postReadError,
        );
      }
      return PickedDocumentData(
        fileName: resolvedName,
        filePath: image.path,
        bytes: bytes,
        fileSizeBytes: bytes.length,
      );
    } catch (_) {
      return const PickedDocumentData.error(
        'Unable to read selected image. Please choose a valid JPG, JPEG, PNG, WEBP, or PDF file.',
      );
    }
  }

  @override
  Future<PickedDocumentData?> pickDocumentFile() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: FormValidationHelper.allowedDocumentExtensions.toList(),
      );
      if (file == null) return null;

      final String resolvedName = _resolveFileName(file.name, file.path);
      final int? reportedLength = await file.length();
      final String? preReadError = FormValidationHelper.validateDocumentFile(
        fileNameOrPath: resolvedName,
        fileSizeBytes: reportedLength,
      );
      if (preReadError != null) {
        return PickedDocumentData(
          fileName: resolvedName,
          filePath: file.path,
          fileSizeBytes: reportedLength,
          readError: preReadError,
        );
      }

      Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (_) {
        if (file.path != null && file.path!.trim().isNotEmpty) {
          bytes = await File(file.path!).readAsBytes();
        } else {
          rethrow;
        }
      }

      final String? postReadError = FormValidationHelper.validateDocumentFile(
        fileNameOrPath: resolvedName,
        fileSizeBytes: bytes.length,
      );
      if (postReadError != null) {
        return PickedDocumentData(
          fileName: resolvedName,
          filePath: file.path,
          fileSizeBytes: bytes.length,
          readError: postReadError,
        );
      }

      return PickedDocumentData(
        fileName: resolvedName,
        filePath: file.path,
        bytes: bytes,
        fileSizeBytes: bytes.length,
      );
    } catch (_) {
      return const PickedDocumentData.error(
        'Unable to read selected file. Please choose a valid JPG, JPEG, PNG, WEBP, or PDF file.',
      );
    }
  }

  static String _resolveFileName(String name, String? path) {
    final trimmedName = name.trim();
    if (trimmedName.contains('.') && !trimmedName.endsWith('.')) {
      return trimmedName;
    }
    final rawPath = path?.trim() ?? '';
    if (rawPath.isNotEmpty) {
      final segments = rawPath.split(RegExp(r'[/\\]'));
      if (segments.isNotEmpty && segments.last.trim().isNotEmpty) {
        return segments.last.trim();
      }
    }
    return trimmedName;
  }
}


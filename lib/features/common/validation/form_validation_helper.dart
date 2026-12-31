import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Result returned when mapping backend validation responses to UI field keys.
class BackendValidationResult {
  final Set<String> invalidFields;
  final String message;

  const BackendValidationResult({
    required this.invalidFields,
    required this.message,
  });
}

/// Shared form validation, red error-border styling, file checks, and backend
/// error-to-field mapping helpers used across Customer and Owner forms.
class FormValidationHelper {
  FormValidationHelper._();

  /// Consistent error border color across both Customer and Owner modules.
  static const Color errorBorderColor = Color(0xFFEF4444);

  /// Maximum allowed document upload size limit (4 MB).
  static const int maxDocumentSizeBytes = 4 * 1024 * 1024;

  /// Supported document file extensions matching JPG, JPEG, PNG, WEBP, PDF (Max 4 MB).
  static const Set<String> allowedDocumentExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  /// Maximum allowed vehicle photo upload size limit (4 MB per image).
  static const int maxVehiclePhotoSizeBytes = 4 * 1024 * 1024;

  /// Supported vehicle photo image extensions (explicitly image-only, no PDF).
  static const Set<String> allowedVehiclePhotoExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  /// Returns a [BoxBorder] with [errorBorderColor] when [hasError] is true,
  /// preserving normal dimensions and container styling otherwise.
  static Border containerBorder({
    required bool hasError,
    Color normalColor = const Color(0xFFE2E8F0),
    double normalWidth = 1.0,
    double errorWidth = 1.4,
  }) {
    return Border.all(
      color: hasError ? errorBorderColor : normalColor,
      width: hasError ? errorWidth : normalWidth,
    );
  }

  /// Returns an [OutlineInputBorder] with [errorBorderColor] when [hasError] is true.
  static OutlineInputBorder inputBorder({
    required BorderRadius borderRadius,
    required bool hasError,
    Color normalColor = const Color(0xFFE2E8F0),
    double normalWidth = 1.0,
    double errorWidth = 1.4,
  }) {
    return OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(
        color: hasError ? errorBorderColor : normalColor,
        width: hasError ? errorWidth : normalWidth,
      ),
    );
  }

  /// Validates that [raw] represents a positive decimal or integer number (`> 0`).
  static double? parsePositiveDecimal(String raw) {
    final trimmed = raw.trim();
    if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(trimmed)) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  /// Validates that [raw] represents a positive integer (`>= 1`).
  static bool isPositiveInt(String raw) {
    final trimmed = raw.trim();
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return false;
    final parsed = int.tryParse(trimmed);
    return parsed != null && parsed > 0;
  }

  /// Validates a 10-digit Indian mobile number starting with 6-9 after
  /// stripping non-digit characters.
  static bool isValidIndianMobile(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^[6-9]\d{9}$').hasMatch(digits);
  }

  /// Validates optional email input: empty is valid; non-empty must match email pattern.
  static bool isValidEmailIfPresent(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  static final RegExp _indianVehicleRegRegex = RegExp(
    r'^[A-Z]{2}\s\d{1,2}\s[A-Z]{1,3}\s\d{1,4}$',
  );

  static bool _isAsciiLetter(String ch) {
    if (ch.isEmpty) return false;
    final code = ch.codeUnitAt(0);
    return code >= 65 && code <= 90;
  }

  static bool _isAsciiDigit(String ch) {
    if (ch.isEmpty) return false;
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  /// Uppercases [raw] and inserts spaces at letter/digit registration
  /// section boundaries (e.g. `tn38ab4567` -> `TN 38 AB 4567`,
  /// `tn37a4567` -> `TN 37 A 4567`, `tn01abc1234` -> `TN 01 ABC 1234`).
  static String formatIndianVehicleRegNumber(
    String raw, {
    bool keepTrailingSpace = false,
  }) {
    final upper = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '');
    final buffer = StringBuffer();
    String prev = '';

    for (int i = 0; i < upper.length; i++) {
      final ch = upper[i];
      if (ch == ' ') {
        if (buffer.isNotEmpty && prev != ' ') {
          buffer.write(' ');
          prev = ' ';
        }
        continue;
      }

      if ((_isAsciiLetter(prev) && _isAsciiDigit(ch)) ||
          (_isAsciiDigit(prev) && _isAsciiLetter(ch))) {
        buffer.write(' ');
      }
      buffer.write(ch);
      prev = ch;
    }

    final result = buffer.toString();
    if (keepTrailingSpace) {
      return result;
    }
    return result.trim();
  }

  /// Validates Indian vehicle registration numbers matching
  /// `AA 11 A/AB/ABC 1234` (2 state letters, 1-2 RTO digits, 1-3 series
  /// letters, 1-4 registration digits).
  static bool isValidIndianVehicleRegNumber(String raw) {
    final formatted = formatIndianVehicleRegNumber(raw);
    return _indianVehicleRegRegex.hasMatch(formatted);
  }

  /// Validates document format (`.pdf`, `.jpg`, `.jpeg`, `.png`, `.webp`) and
  /// maximum 4 MB size (`<= 4 * 1024 * 1024`).
  /// Returns `null` when valid, or a user-facing error message when invalid.
  static String? validateDocumentFile({
    required String fileNameOrPath,
    int? fileSizeBytes,
  }) {
    final trimmed = fileNameOrPath.trim();
    if (trimmed.isEmpty) {
      return 'Please select a valid JPG, JPEG, PNG, WEBP, or PDF file.';
    }

    final dotIndex = trimmed.lastIndexOf('.');
    final ext = dotIndex >= 0 && dotIndex < trimmed.length - 1
        ? trimmed.substring(dotIndex + 1).toLowerCase()
        : '';

    if (!allowedDocumentExtensions.contains(ext)) {
      return 'Invalid file format. Only JPG, JPEG, PNG, WEBP, or PDF files are allowed.';
    }

    if (fileSizeBytes != null) {
      if (fileSizeBytes <= 0) {
        return 'Selected file is empty. Please choose a valid file.';
      }
      if (fileSizeBytes > maxDocumentSizeBytes) {
        return 'File size must not exceed 4 MB.';
      }
    }

    return null;
  }

  /// Validates Step 2 vehicle photo image format (`.jpg`, `.jpeg`, `.png`,
  /// `.webp`) and confirmed size up to 4 MB (`<= 4 * 1024 * 1024`).
  /// Rejects PDFs, non-image files, bundled assets, empty files, and unverified sizes.
  static String? validateVehiclePhotoFile({
    required String fileNameOrPath,
    required int? fileSizeBytes,
  }) {
    final trimmed = fileNameOrPath.trim();
    if (trimmed.isEmpty) {
      return 'Please select a valid JPG, JPEG, PNG, or WEBP image.';
    }
    if (trimmed.toLowerCase().startsWith('assets/')) {
      return 'Bundled placeholder assets cannot be used as uploaded photos.';
    }

    final dotIndex = trimmed.lastIndexOf('.');
    final ext = dotIndex >= 0 && dotIndex < trimmed.length - 1
        ? trimmed.substring(dotIndex + 1).toLowerCase()
        : '';

    if (ext == 'pdf') {
      return 'PDF files are not allowed for vehicle photos. Please choose a JPG, JPEG, PNG, or WEBP image.';
    }
    if (!allowedVehiclePhotoExtensions.contains(ext)) {
      return 'Invalid photo format. Only JPG, JPEG, PNG, or WEBP images are allowed.';
    }

    if (fileSizeBytes == null) {
      return 'Unable to verify photo file size. Please choose a valid image up to 4 MB.';
    }
    if (fileSizeBytes <= 0) {
      return 'Selected photo is empty. Please choose a valid image.';
    }
    if (fileSizeBytes > maxVehiclePhotoSizeBytes) {
      return 'Photo size must not exceed 4 MB.';
    }

    return null;
  }

  /// Maps a backend API error JSON response to UI field keys without fabricating
  /// keys or guessing arbitrary fields.
  ///
  /// 1. Extracts field-specific keys from common structured maps (`errors`,
  ///    `field_errors`, `validation_errors`, or direct map entries matching
  ///    [backendToUiFieldMap]).
  /// 2. Preserves the backend's actual message (`error_msg`, `msg`, `message`,
  ///    or first field error message).
  /// 3. If only a general message is returned with no field-specific map, uses
  ///    [fallbackLocalInvalidFields] when supplied so only reliably missing local
  ///    fields are highlighted; otherwise returns an empty field set.
  static BackendValidationResult mapBackendValidationErrors({
    required Map<String, dynamic> responseJson,
    required Map<String, String> backendToUiFieldMap,
    Set<String> Function()? fallbackLocalInvalidFields,
    String fallbackMessage = 'Please check the highlighted fields and try again.',
  }) {
    final Set<String> mappedFields = <String>{};
    final List<String> extractedMessages = <String>[];

    final dynamic structuredErrors = responseJson['errors'] ??
        responseJson['field_errors'] ??
        responseJson['validation_errors'];

    if (structuredErrors is Map) {
      structuredErrors.forEach((rawKey, rawValue) {
        final key = rawKey.toString().trim();
        final uiKey = backendToUiFieldMap[key];
        if (uiKey != null) {
          mappedFields.add(uiKey);
        }
        if (rawValue is String && rawValue.trim().isNotEmpty) {
          extractedMessages.add(rawValue.trim());
        } else if (rawValue is List && rawValue.isNotEmpty) {
          final first = rawValue.first?.toString().trim() ?? '';
          if (first.isNotEmpty) {
            extractedMessages.add(first);
          }
        }
      });
    } else if (structuredErrors is List) {
      for (final entry in structuredErrors) {
        if (entry is Map) {
          final field =
              (entry['field'] ?? entry['param'] ?? entry['key'])?.toString().trim();
          final uiKey = field != null ? backendToUiFieldMap[field] : null;
          if (uiKey != null) {
            mappedFields.add(uiKey);
          }
          final msg = (entry['message'] ?? entry['msg'] ?? entry['error'])
              ?.toString()
              .trim();
          if (msg != null && msg.isNotEmpty) {
            extractedMessages.add(msg);
          }
        } else if (entry is String && entry.trim().isNotEmpty) {
          extractedMessages.add(entry.trim());
        }
      }
    }

    // Also inspect top-level response keys if the backend places field errors directly
    // (skipping metadata keys like error/error_msg/msg/message/status).
    const ignoredMetaKeys = {
      'error',
      'error_msg',
      'msg',
      'message',
      'status',
      'errors',
      'field_errors',
      'validation_errors',
      'data',
    };
    responseJson.forEach((key, value) {
      if (ignoredMetaKeys.contains(key)) return;
      final uiKey = backendToUiFieldMap[key.trim()];
      if (uiKey != null && value != null && value.toString().trim().isNotEmpty) {
        mappedFields.add(uiKey);
        if (value is String) {
          extractedMessages.add(value.trim());
        }
      }
    });

    final String primaryBackendMessage = _firstNonEmpty([
      responseJson['error_msg']?.toString(),
      responseJson['msg']?.toString(),
      responseJson['message']?.toString(),
      if (extractedMessages.isNotEmpty) extractedMessages.first,
      fallbackMessage,
    ]);

    if (mappedFields.isEmpty && fallbackLocalInvalidFields != null) {
      mappedFields.addAll(fallbackLocalInvalidFields());
    }

    return BackendValidationResult(
      invalidFields: mappedFields,
      message: primaryBackendMessage,
    );
  }

  static String _firstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }
}

/// Formats Indian vehicle registration numbers in uppercase with automatic
/// section spacing (`AA 11 A/AB/ABC 1234`) while preserving cursor position
/// during middle-of-text edits.
class IndianVehicleRegNumberFormatter extends TextInputFormatter {
  const IndianVehicleRegNumberFormatter();

  static final RegExp _alnumRegex = RegExp(r'[A-Za-z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final bool keepTrailingSpace = raw.endsWith(' ') &&
        newValue.selection.isValid &&
        newValue.selection.extentOffset == raw.length;
    final formatted = FormValidationHelper.formatIndianVehicleRegNumber(
      raw,
      keepTrailingSpace: keepTrailingSpace,
    );

    if (!newValue.selection.isValid) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    final int rawOffset = newValue.selection.extentOffset.clamp(0, raw.length);
    final String prefix = raw.substring(0, rawOffset);
    final int alnumBeforeCursor = _alnumRegex.allMatches(prefix).length;
    final bool hadSpaceAfterLastAlnum =
        rawOffset > 0 && raw[rawOffset - 1] == ' ';

    int targetOffset = 0;
    if (alnumBeforeCursor > 0) {
      int seen = 0;
      for (int i = 0; i < formatted.length; i++) {
        if (_alnumRegex.hasMatch(formatted[i])) {
          seen++;
          if (seen == alnumBeforeCursor) {
            targetOffset = i + 1;
            break;
          }
        }
      }
      if (seen < alnumBeforeCursor) {
        targetOffset = formatted.length;
      }
      if (hadSpaceAfterLastAlnum &&
          targetOffset < formatted.length &&
          formatted[targetOffset] == ' ') {
        targetOffset++;
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: targetOffset.clamp(0, formatted.length),
      ),
    );
  }
}

/// Automatically formats numeric seating capacity with a single `' Seats'`
/// suffix while avoiding duplicate suffixes and preserving natural cursor edits.
class SeatingCapacitySeatsFormatter extends TextInputFormatter {
  const SeatingCapacitySeatsFormatter();

  static final RegExp _oldSeatsRegex = RegExp(
    r'^(\d+)\s+Seats$',
    caseSensitive: false,
  );
  static final RegExp _inputSeatsRegex = RegExp(
    r'^\s*(\d+)(?:\s*seats?)*\s*$',
    caseSensitive: false,
  );
  static final RegExp _trailingSingleSeatsRegex = RegExp(
    r'^\d+\s+Seats$',
    caseSensitive: false,
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.trim().isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Handle backspace when cursor was inside/at end of `' Seats'`.
    final oldMatch = _oldSeatsRegex.firstMatch(oldValue.text);
    if (oldMatch != null &&
        raw.length < oldValue.text.length &&
        oldValue.text.startsWith(raw) &&
        !_trailingSingleSeatsRegex.hasMatch(raw)) {
      final oldDigits = oldMatch.group(1)!;
      final shortened = oldDigits.length > 1
          ? oldDigits.substring(0, oldDigits.length - 1)
          : '';
      if (shortened.isEmpty) {
        return const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
      }
      final formatted = '$shortened Seats';
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: shortened.length),
      );
    }

    final match = _inputSeatsRegex.firstMatch(raw);
    if (match == null) {
      return newValue;
    }

    final digits = match.group(1)!;
    final formatted = '$digits Seats';

    if (!newValue.selection.isValid) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: digits.length),
      );
    }

    final rawOffset = newValue.selection.extentOffset.clamp(0, raw.length);
    final digitsBeforeCursor = RegExp(r'\d')
        .allMatches(raw.substring(0, rawOffset))
        .length
        .clamp(0, digits.length);

    final bool keepEndCursor =
        _trailingSingleSeatsRegex.hasMatch(raw.trim()) &&
            rawOffset > raw.indexOf(digits) + digits.length;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: keepEndCursor ? formatted.length : digitsBeforeCursor,
      ),
    );
  }
}


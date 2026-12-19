import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfx/pdfx.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Opens an in-app preview dialog for either a selected image (JPG/JPEG/PNG)
/// with zoom/pan or a selected PDF using an in-app multi-page PDF viewer.
Future<void> showInAppDocumentPreviewDialog(
  BuildContext context, {
  required String docTitle,
  required VehicleDocumentFile document,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (ctx) => _InAppDocumentPreviewDialog(
      docTitle: docTitle,
      document: document,
    ),
  );
}

class _InAppDocumentPreviewDialog extends StatefulWidget {
  final String docTitle;
  final VehicleDocumentFile document;

  const _InAppDocumentPreviewDialog({
    required this.docTitle,
    required this.document,
  });

  @override
  State<_InAppDocumentPreviewDialog> createState() =>
      _InAppDocumentPreviewDialogState();
}

class _InAppDocumentPreviewDialogState
    extends State<_InAppDocumentPreviewDialog> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);

  PdfController? _pdfController;
  String? _pdfInitError;

  @override
  void initState() {
    super.initState();
    if (widget.document.isPdf) {
      _initPdfController();
    }
  }

  void _initPdfController() {
    final doc = widget.document;
    try {
      if (doc.bytes != null && doc.bytes!.isNotEmpty) {
        _pdfController = PdfController(
          document: PdfDocument.openData(doc.bytes!),
        );
      } else if (doc.filePath != null &&
          doc.filePath!.trim().isNotEmpty &&
          File(doc.filePath!).existsSync()) {
        _pdfController = PdfController(
          document: PdfDocument.openFile(doc.filePath!),
        );
      } else {
        _pdfInitError =
            'Unable to preview this PDF. The selected file is unreadable.';
      }
    } catch (_) {
      _pdfInitError =
          'Unable to preview this PDF. The selected file may be corrupted.';
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isPdf = widget.document.isPdf;
    final Size screenSize = MediaQuery.of(context).size;

    return Dialog(
      key: ValueKey(
        isPdf ? 'document_pdf_preview_dialog' : 'document_image_preview_dialog',
      ),
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (24).h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular((18).r),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: screenSize.height * 0.82,
          maxWidth: screenSize.width * 0.94,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB((16).w, (14).h, (12).w, (10).h),
              child: Row(
                children: [
                  Container(
                    width: (34).w,
                    height: (34).w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F7FA),
                      borderRadius: BorderRadius.circular((8).r),
                    ),
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.image_outlined,
                      color: cyanBrand,
                      size: (18).sp,
                    ),
                  ),
                  SizedBox(width: (10).w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.docTitle,
                          key: const ValueKey('document_preview_title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (13.5).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        Text(
                          '${widget.document.fileName} • ${widget.document.formattedSize}',
                          key: const ValueKey('document_preview_subtitle'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            color: subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isPdf && _pdfController != null)
                    ValueListenableBuilder<int>(
                      valueListenable: _pdfController!.pageListenable,
                      builder: (context, page, _) {
                        final count = _pdfController!.pagesCount;
                        if (count == null || count <= 0) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          margin: EdgeInsets.only(right: (4).w),
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (4).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular((8).r),
                          ),
                          child: Text(
                            '$page / $count',
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                        );
                      },
                    ),
                  IconButton(
                    key: const ValueKey('document_preview_close_icon'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: subText,
                      size: (20).sp,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Body: PDF Viewer or Interactive Image Viewer
            Flexible(
              child: Container(
                width: double.infinity,
                height: screenSize.height * 0.56,
                color: const Color(0xFFF8FAFC),
                child: isPdf ? _buildPdfBody() : _buildImageBody(),
              ),
            ),

            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Footer Close button
            Padding(
              padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
              child: SizedBox(
                width: double.infinity,
                height: (42).h,
                child: ElevatedButton(
                  key: const ValueKey('document_preview_close_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cyanBrand,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular((10).r),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Close',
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
      ),
    );
  }

  Widget _buildImageBody() {
    final doc = widget.document;
    Widget? imageWidget;

    if (doc.bytes != null && doc.bytes!.isNotEmpty) {
      imageWidget = Image.memory(
        doc.bytes!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildErrorState(
          icon: Icons.broken_image_outlined,
          message:
              'Unable to preview this image. The selected file may be corrupted or unreadable.',
        ),
      );
    } else if (doc.filePath != null &&
        doc.filePath!.trim().isNotEmpty &&
        File(doc.filePath!).existsSync()) {
      imageWidget = Image.file(
        File(doc.filePath!),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildErrorState(
          icon: Icons.broken_image_outlined,
          message:
              'Unable to preview this image. The selected file may be corrupted or unreadable.',
        ),
      );
    }

    if (imageWidget == null) {
      return _buildErrorState(
        icon: Icons.broken_image_outlined,
        message: 'Selected image file is unavailable or unreadable.',
      );
    }

    return InteractiveViewer(
      key: const ValueKey('document_image_interactive_viewer'),
      minScale: 0.5,
      maxScale: 4.0,
      child: Center(child: imageWidget),
    );
  }

  Widget _buildPdfBody() {
    if (_pdfInitError != null || _pdfController == null) {
      return _buildErrorState(
        icon: Icons.picture_as_pdf_outlined,
        message: _pdfInitError ??
            'Unable to preview this PDF. The selected file is unreadable.',
      );
    }

    return PdfView(
      key: const ValueKey('document_pdf_viewer'),
      controller: _pdfController!,
      scrollDirection: Axis.vertical,
      pageSnapping: false,
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: cyanBrand),
        ),
        pageLoaderBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: cyanBrand),
        ),
        errorBuilder: (_, error) => _buildErrorState(
          icon: Icons.picture_as_pdf_outlined,
          message:
              'Unable to render this PDF. The file may be corrupted or unsupported.',
        ),
      ),
    );
  }

  Widget _buildErrorState({
    required IconData icon,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all((20).w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: (40).sp, color: subText),
            SizedBox(height: (10).h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: subText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


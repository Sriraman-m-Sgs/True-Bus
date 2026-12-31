import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Prompts the user to pick one of the approved predefined [reasons] or enter
/// a custom reason when `'Other'` is selected.
///
/// Returns the trimmed validated reason string, or `null` when dismissed.
Future<String?> showBookingReasonSelectionDialog({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<String> reasons,
  required String submitButtonLabel,
  required String dismissButtonLabel,
  String? bookingReferenceText,
  Key? dialogKey,
  Key? submitButtonKey,
  Key? dismissButtonKey,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _BookingReasonSelectionDialog(
      title: title,
      subtitle: subtitle,
      reasons: reasons,
      submitButtonLabel: submitButtonLabel,
      dismissButtonLabel: dismissButtonLabel,
      bookingReferenceText: bookingReferenceText,
      dialogKey: dialogKey,
      submitButtonKey: submitButtonKey,
      dismissButtonKey: dismissButtonKey,
    ),
  );
}

class _BookingReasonSelectionDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> reasons;
  final String submitButtonLabel;
  final String dismissButtonLabel;
  final String? bookingReferenceText;
  final Key? dialogKey;
  final Key? submitButtonKey;
  final Key? dismissButtonKey;

  const _BookingReasonSelectionDialog({
    required this.title,
    required this.subtitle,
    required this.reasons,
    required this.submitButtonLabel,
    required this.dismissButtonLabel,
    this.bookingReferenceText,
    this.dialogKey,
    this.submitButtonKey,
    this.dismissButtonKey,
  });

  @override
  State<_BookingReasonSelectionDialog> createState() =>
      _BookingReasonSelectionDialogState();
}

class _BookingReasonSelectionDialogState
    extends State<_BookingReasonSelectionDialog> {
  static const Color _dangerColor = Color(0xFFB91C1C);
  static const Color _dangerBg = Color(0xFFFEF2F2);
  static const Color _dangerBorder = Color(0xFFFECACA);

  final TextEditingController _otherController = TextEditingController();
  String? _selectedReason;
  String? _validationError;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final resolved = BookingCancellationReasons.resolveReason(
      selectedReason: _selectedReason,
      customReason: _otherController.text,
    );
    if (resolved == null) {
      setState(() {
        _validationError =
            _selectedReason == BookingCancellationReasons.otherOption
                ? 'Please enter a reason.'
                : 'Please select a reason.';
      });
      return;
    }
    Navigator.of(context).pop(resolved);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color headingColor = isDark
        ? Theme.of(context).colorScheme.onSurface
        : BookingWebsiteTheme.darkTeal;
    final Color tileColor = isDark
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : BookingWebsiteTheme.tealSummaryTile;
    final bool isOtherSelected =
        _selectedReason == BookingCancellationReasons.otherOption;

    return AlertDialog(
      key: widget.dialogKey,
      insetPadding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular((16).r),
      ),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: _dangerColor,
            size: (22).sp,
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              widget.title,
              style: GoogleFonts.poppins(
                fontSize: (15.5).sp,
                fontWeight: FontWeight.w700,
                color: headingColor,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: (420).w),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if ((widget.bookingReferenceText ?? '').trim().isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all((10).w),
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular((10).r),
                    border: Border.all(
                      color: BookingWebsiteTheme.cardBorder,
                    ),
                  ),
                  child: Text(
                    widget.bookingReferenceText!.trim(),
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                ),
                SizedBox(height: (10).h),
              ],
              Text(
                widget.subtitle,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: headingColor,
                ),
              ),
              SizedBox(height: (10).h),
              for (int i = 0; i < widget.reasons.length; i++) ...[
                _buildReasonOption(
                  context,
                  reason: widget.reasons[i],
                  index: i,
                  isDark: isDark,
                  headingColor: headingColor,
                  tileColor: tileColor,
                ),
                if (i < widget.reasons.length - 1) SizedBox(height: (6).h),
              ],
              if (isOtherSelected) ...[
                SizedBox(height: (10).h),
                TextField(
                  key: const ValueKey('booking_reason_other_input'),
                  controller: _otherController,
                  maxLines: 2,
                  maxLength: 250,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_validationError != null) {
                      setState(() {
                        _validationError = null;
                      });
                    }
                  },
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: headingColor,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Please describe your reason...',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      color: BookingWebsiteTheme.mutedText,
                    ),
                    filled: true,
                    fillColor: tileColor,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: (12).w,
                      vertical: (10).h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular((10).r),
                      borderSide: const BorderSide(
                        color: BookingWebsiteTheme.cardBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular((10).r),
                      borderSide: const BorderSide(
                        color: BookingWebsiteTheme.cardBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular((10).r),
                      borderSide: const BorderSide(
                        color: BookingWebsiteTheme.tealAccent,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
              if (_validationError != null) ...[
                SizedBox(height: (8).h),
                Container(
                  key: const ValueKey('booking_reason_error_text'),
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: (10).w,
                    vertical: (7).h,
                  ),
                  decoration: BoxDecoration(
                    color: _dangerBg,
                    borderRadius: BorderRadius.circular((8).r),
                    border: Border.all(color: _dangerBorder),
                  ),
                  child: Text(
                    _validationError!,
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: FontWeight.w600,
                      color: _dangerColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: widget.dismissButtonKey,
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            widget.dismissButtonLabel,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: BookingWebsiteTheme.tealAccent,
            ),
          ),
        ),
        ElevatedButton(
          key: widget.submitButtonKey,
          style: ElevatedButton.styleFrom(
            backgroundColor: _dangerColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((10).r),
            ),
          ),
          onPressed: _handleSubmit,
          child: Text(
            widget.submitButtonLabel,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildReasonOption(
    BuildContext context, {
    required String reason,
    required int index,
    required bool isDark,
    required Color headingColor,
    required Color tileColor,
  }) {
    final bool isSelected = _selectedReason == reason;
    return InkWell(
      key: ValueKey('booking_reason_option_$index'),
      borderRadius: BorderRadius.circular((10).r),
      onTap: () {
        setState(() {
          _selectedReason = reason;
          _validationError = null;
        });
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (7).h),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                  ? BookingWebsiteTheme.tealAccent.withValues(alpha: 0.2)
                  : _dangerBg)
              : tileColor,
          borderRadius: BorderRadius.circular((10).r),
          border: Border.all(
            color: isSelected
                ? _dangerColor
                : BookingWebsiteTheme.cardBorder,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: (18).sp,
              color: isSelected
                  ? _dangerColor
                  : BookingWebsiteTheme.mutedText,
            ),
            SizedBox(width: (8).w),
            Expanded(
              child: Text(
                reason,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: headingColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared card displaying actual backend-provided cancellation / rejection metadata.
///
/// Only renders rows whose fields exist in [cancellation] so neither Customer nor
/// Owner screens ever fabricate actors, reasons, or timestamps.
class BookingCancellationInfoCard extends StatelessWidget {
  final String bookingStatusLabel;
  final BookingCancellation cancellation;

  const BookingCancellationInfoCard({
    super.key,
    required this.bookingStatusLabel,
    required this.cancellation,
  });

  static const Color _dangerColor = Color(0xFFB91C1C);
  static const Color _dangerBg = Color(0xFFFEF2F2);
  static const Color _dangerBorder = Color(0xFFFECACA);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color headingColor = isDark
        ? Theme.of(context).colorScheme.onSurface
        : BookingWebsiteTheme.darkTeal;
    final Color surfaceColor =
        isDark ? Theme.of(context).colorScheme.surface : Colors.white;
    final Color tileColor = isDark
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : _dangerBg;

    final String? cancelledBy = cancellation.cancelledBy?.trim();
    final String? reason = cancellation.cancellationReason?.trim();
    final String? cancelledAt = cancellation.cancelledAt?.trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: _dangerBorder),
        boxShadow: isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x0D0A4046),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: BoxDecoration(
                  color: tileColor,
                  borderRadius: BorderRadius.circular((8).r),
                  border: Border.all(color: _dangerBorder),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: (16).sp,
                  color: _dangerColor,
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Cancellation Information',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all((12).w),
            decoration: BoxDecoration(
              color: tileColor,
              borderRadius: BorderRadius.circular((12).r),
              border: Border.all(color: _dangerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bookingStatusLabel.trim().isNotEmpty)
                  _buildRow(
                    label: 'Booking Status',
                    value: bookingStatusLabel.trim(),
                    headingColor: headingColor,
                  ),
                if (cancelledBy != null && cancelledBy.isNotEmpty) ...[
                  if (bookingStatusLabel.trim().isNotEmpty)
                    SizedBox(height: (8).h),
                  _buildRow(
                    label: 'Cancelled By',
                    value: cancelledBy,
                    headingColor: headingColor,
                  ),
                ],
                if (reason != null && reason.isNotEmpty) ...[
                  SizedBox(height: (8).h),
                  _buildRow(
                    label: 'Reason',
                    value: reason,
                    headingColor: headingColor,
                  ),
                ],
                if (cancelledAt != null && cancelledAt.isNotEmpty) ...[
                  SizedBox(height: (8).h),
                  _buildRow(
                    label: 'Cancelled Date & Time',
                    value: cancelledAt,
                    headingColor: headingColor,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow({
    required String label,
    required String value,
    required Color headingColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 2,
          fit: FlexFit.tight,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
        ),
        SizedBox(width: (10).w),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w600,
              color: headingColor,
            ),
          ),
        ),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Shows the Login Successful / Role Selection Dialog as a popup (matching Frame 2147228972)
Future<void> showRoleSelectionPopup(
  BuildContext context, {
  required String phoneNumber,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xFF333333).withValues(alpha: 0.72),
    builder: (dialogCtx) => RoleSelectionDialog(phoneNumber: phoneNumber),
  );
}

/// Standalone Screen for Role Selection (matching Frame 2147228972)
class RoleSelectionScreen extends StatelessWidget {
  final String phoneNumber;

  const RoleSelectionScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF484848),
        body: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (24).h),
            child: RoleSelectionDialog(
              phoneNumber: phoneNumber,
              isEmbeddedInScaffold: true,
            ),
          ),
        ),
      ),
    );
  }
}

/// The Role Selection Card Dialog (matching Frame 2147228972)
class RoleSelectionDialog extends StatefulWidget {
  final String phoneNumber;
  final bool isEmbeddedInScaffold;

  const RoleSelectionDialog({
    super.key,
    required this.phoneNumber,
    this.isEmbeddedInScaffold = false,
  });

  @override
  State<RoleSelectionDialog> createState() => _RoleSelectionDialogState();
}

class _RoleSelectionDialogState extends State<RoleSelectionDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  static const Color travellerColor = Color(0xFF6ECAD6);
  static const Color ownerColor = Color(0xFF00A88F);

  static const List<CategoryItem> _fallbackCategories = [
    CategoryItem(value: '2', name: 'Traveller'),
    CategoryItem(value: '1', name: 'Owner'),
  ];

  bool _usingFallbackCategories = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    // Smooth top-to-bottom (up to down) entrance animation
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.0, -0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _fadeAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    ));
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuthProvider>().fetchRoleCategories(forceRefresh: true);
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onContinue() {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.selectedCategoryValue == null &&
        (authProvider.categories.isNotEmpty ||
            authProvider.categoryErrorMessage == null ||
            _usingFallbackCategories)) {
      final fallback = authProvider.categories.isNotEmpty
          ? authProvider.categories.first
          : _fallbackCategories.firstWhere(
              (c) => c.toUserRole == authProvider.selectedRole,
              orElse: () => _fallbackCategories.first,
            );
      authProvider.selectCategory(fallback);
    }
    final selectedRole = authProvider.selectedRole;
    if (selectedRole == UserRole.traveller) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (context, anim, secAnim) => EditProfileScreen(
            phoneNumber: widget.phoneNumber,
            isInitialSetup: true,
            isOwner: false,
          ),
          transitionsBuilder: (context, anim, secAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (context, anim, secAnim) => EditProfileScreen(
            phoneNumber: widget.phoneNumber,
            isInitialSetup: true,
            isOwner: true,
          ),
          transitionsBuilder: (context, anim, secAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
        (route) => false,
      );
    }
  }

  Widget _buildRoleCard({
    required CategoryItem category,
    required bool isSelected,
  }) {
    final bool isOwner = category.toUserRole == UserRole.owner;
    final Color activeColor = isOwner ? ownerColor : travellerColor;
    final Color inactiveCircleColor =
        isOwner ? const Color(0xFFE1FAF0) : const Color(0xFFE0F7FA);
    final Color selectedTextColor =
        isOwner ? ownerColor : const Color(0xFF007A87);
    final String iconAsset = isOwner
        ? 'Assets/loginscreen_Assets/owner_icon_1.png'
        : 'Assets/loginscreen_Assets/traveller_icon_1.png';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.read<AuthProvider>().selectCategory(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: (12).w,
          vertical: (14).h,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(
            color: isSelected
                ? activeColor
                : Theme.of(context).colorScheme.outline,
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.35)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isSelected ? (12).r : (8).r,
              spreadRadius: isSelected ? (1).r : 0,
              offset: Offset(0, (2).h),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: (46).w,
              height: (46).w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? activeColor : inactiveCircleColor,
              ),
              child: Center(
                child: Image.asset(
                  iconAsset,
                  width: (24).w,
                  height: (24).w,
                  fit: BoxFit.contain,
                  color: isSelected ? Colors.white : null,
                ),
              ),
            ),
            SizedBox(height: (10).h),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? selectedTextColor
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCards(AuthProvider authProvider) {
    if (authProvider.isCategoryLoading && authProvider.categories.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: (20).h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: (24).w,
              height: (24).w,
              child: const CircularProgressIndicator(
                strokeWidth: 2.4,
                color: travellerColor,
              ),
            ),
            SizedBox(height: (10).h),
            Text(
              'Loading roles...',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (authProvider.categories.isEmpty &&
        authProvider.categoryErrorMessage != null &&
        !_usingFallbackCategories) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all((14).w),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(
            color: Colors.redAccent.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: (24).sp,
            ),
            SizedBox(height: (6).h),
            Text(
              authProvider.categoryErrorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: (12).h),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: (8).w,
              runSpacing: (8).h,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _usingFallbackCategories = false);
                    context.read<AuthProvider>().fetchRoleCategories(
                      forceRefresh: true,
                    );
                  },
                  icon: Icon(Icons.refresh_rounded, size: (16).sp),
                  label: Text(
                    'Retry',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _usingFallbackCategories = true);
                    context.read<AuthProvider>().selectCategory(
                      _fallbackCategories.first,
                    );
                  },
                  child: Text(
                    'Use Default',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF007A87),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final categories = authProvider.categories.isNotEmpty
        ? authProvider.categories
        : _fallbackCategories;
    final selectedRole = authProvider.selectedRole;
    final selectedCategoryValue = authProvider.selectedCategoryValue;

    bool isCategorySelected(CategoryItem item) {
      return selectedCategoryValue != null
          ? selectedCategoryValue == item.value
          : selectedRole == item.toUserRole;
    }

    if (categories.length <= 2) {
      return Row(
        children: [
          for (int i = 0; i < categories.length; i++) ...[
            if (i > 0) SizedBox(width: (14).w),
            Expanded(
              child: _buildRoleCard(
                category: categories[i],
                isSelected: isCategorySelected(categories[i]),
              ),
            ),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = (14).w;
        final cardWidth = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: (12).h,
          children: [
            for (final item in categories)
              SizedBox(
                width: cardWidth,
                child: _buildRoleCard(
                  category: item,
                  isSelected: isCategorySelected(item),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final authProvider = context.watch<AuthProvider>();

    final cardContent = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: (350).w,
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB((22).w, (26).h, (22).w, (24).h),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular((24).r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: (20).r,
              offset: Offset(0, (8).h),
            ),
          ],
        ),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Tick Icon from Assets/loginscreen_Assets/tick_icon_4.png (74x70 in Figma)
          Image.asset(
            'Assets/loginscreen_Assets/tick_icon_4.png',
            width: (74).w,
            height: (70).h,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Container(
              width: (70).w,
              height: (70).w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF70CF45), width: 4),
              ),
              child: Icon(
                Icons.check_rounded,
                size: (44).sp,
                color: const Color(0xFF70CF45),
              ),
            ),
          ),

          SizedBox(height: (16).h),

          // 2. Title: Login Successful!
          Text(
            'Login Successful!',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (18.5).sp,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),

          SizedBox(height: (8).h),

          // 3. Subtitle: Welcome to TrueBus. One last step — tell us who you are.
          Text(
            'Welcome to TrueBus. One last\nstep — tell us who you are.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (12.5).sp,
              fontWeight: FontWeight.w400,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),

          SizedBox(height: (20).h),

          // 4. "I am" Label
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(left: (2).w),
              child: Text(
                'I am',
                style: GoogleFonts.poppins(
                  fontSize: (13.5).sp,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),

          SizedBox(height: (12).h),

          // 5. Role Selection Cards (from Category List API or fallback)
          _buildCategoryCards(authProvider),

          SizedBox(height: (24).h),

          // 6. Continue Button with gradient matching Frame 2147228972
          Builder(
            builder: (context) {
              final canContinue =
                  !authProvider.isCategoryLoading &&
                  (authProvider.categories.isNotEmpty ||
                      authProvider.categoryErrorMessage == null ||
                      _usingFallbackCategories);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: canContinue ? _onContinue : null,
                child: Opacity(
                  opacity: canContinue ? 1.0 : 0.45,
                  child: Container(
                    height: (44).h,
                    width: (180).w,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF5AE4F5),
                          Color(0xFFABE9C5),
                        ],
                      ),
                      borderRadius: BorderRadius.circular((22).r),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5AE4F5).withValues(alpha: 0.35),
                          blurRadius: (8).r,
                          offset: Offset(0, (3).h),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'Continue',
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E3A3A),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          ],
        ),
      ),
    ),
    );

    final animatedCardContent = SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: cardContent,
      ),
    );

    if (widget.isEmbeddedInScaffold) {
      return animatedCardContent;
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (24).h),
      child: animatedCardContent,
    );
  }
}

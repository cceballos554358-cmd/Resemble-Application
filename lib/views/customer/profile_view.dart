import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/onboarding_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../authentication/login_view.dart';
import '../onboarding/onboarding_view.dart';
import '../business_owner/store_settings_view.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _changeProfilePicture(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final user = auth.currentUser;
    if (user == null) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 88,
    );
    if (picked == null || !context.mounted) return;

    try {
      final uploaded = await CloudinaryService().uploadImageBytes(
        await picked.readAsBytes(),
        folder: 'profiles',
        filename: '${user.userId}_${picked.name}',
      );
      if (uploaded == null || !context.mounted) return;
      final saved = await auth.updateProfile(
        fullName: user.fullName,
        contactNumber: user.contactNumber,
        profileImage: uploaded,
      );
      if (!context.mounted) return;
      _showFeedback(
        context,
        saved
            ? 'Profile picture updated.'
            : auth.errorMessage ?? 'Profile picture update failed.',
        isSuccess: saved,
      );
    } catch (error) {
      if (!context.mounted) return;
      _showFeedback(context, 'Could not upload profile picture: $error');
    }
  }

  Future<void> _editAccountProfile(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final user = auth.currentUser;
    if (user == null) return;

    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _AccountProfileDialog(
        fullName: user.fullName,
        contactNumber: user.contactNumber,
      ),
    );
    if (values == null || !context.mounted) return;
    final saved = await auth.updateProfile(
      fullName: values['fullName']!,
      contactNumber: values['contactNumber']!,
    );
    if (!context.mounted) return;
    _showFeedback(
      context,
      saved
          ? 'Account profile updated.'
          : auth.errorMessage ?? 'Profile update failed.',
      isSuccess: saved,
    );
  }

  Future<void> _editBusinessInformation(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final business = auth.currentBusiness;
    if (business == null) {
      _showFeedback(context, 'Business information is not available.');
      return;
    }

    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _BusinessInformationDialog(
        businessName: business.businessName,
        description: business.businessDescription,
        address: business.businessAddress,
        contactInformation: business.contactInformation,
      ),
    );
    if (values == null || !context.mounted) return;
    final saved = await auth.updateBusinessProfile(
      businessName: values['businessName']!,
      businessDescription: values['businessDescription']!,
      businessAddress: values['businessAddress']!,
      contactInformation: values['contactInformation']!,
    );
    if (!context.mounted) return;
    _showFeedback(
      context,
      saved
          ? 'Business information updated.'
          : auth.errorMessage ?? 'Business information update failed.',
      isSuccess: saved,
    );
  }

  Future<void> _confirmSignOut(BuildContext context, AuthProvider auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your account will be signed out on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await auth.logout();
      if (!context.mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!context.mounted) return;
      _showFeedback(
        context,
        'Could not sign out: ${error.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  void _showFeedback(
    BuildContext context,
    String message, {
    bool isSuccess = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess
            ? context.appPalette.statusActiveRental
            : context.appPalette.statusRejected,
      ),
    );
  }

  void _showBusinessAccessDialog(BuildContext context, AuthProvider auth) {
    final nameCtrl = TextEditingController(
      text: auth.currentBusiness?.businessName ?? 'Resemble Boutique',
    );
    final descCtrl = TextEditingController(
      text:
          auth.currentBusiness?.businessDescription ??
          'Costume rentals and alterations',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Row(
          children: [
            Icon(Icons.storefront_rounded, color: context.appPalette.primary),
            SizedBox(width: AppDimensions.sm),
            Expanded(child: Text('Business Owner Access')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Access the Business Management area to manage costumes, handle reservation approvals, and review performance reports.',
              style: context.appTypography.bodySecondary,
            ),
            const SizedBox(height: AppDimensions.md),
            if (!auth.isBusinessOwner) ...[
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Boutique / Business Name',
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Boutique Description',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (!auth.isBusinessOwner) {
                final enabled = await auth.enableBusinessAccess(
                  businessName: nameCtrl.text.trim(),
                  businessDescription: descCtrl.text.trim(),
                );
                if (!enabled) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          auth.errorMessage ??
                              'Unable to enable business access.',
                        ),
                        backgroundColor: context.appPalette.statusRejected,
                      ),
                    );
                  }
                  return;
                }
              }
            },
            child: Text(
              auth.isBusinessOwner
                  ? 'Enter Business Dashboard'
                  : 'Activate Boutique Access',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final onboardingProv = Provider.of<OnboardingProvider>(context);
    final themePreference = Provider.of<ThemePreference>(context);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          auth.isBusinessOwner ? 'Business Owner Settings' : 'Account Profile',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          children: [
            // User Header Card
            Container(
              padding: const EdgeInsets.all(AppDimensions.xl),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: context.appPalette.border),
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: context.appPalette.primarySubtle,
                        backgroundImage: user?.profileImage?.isNotEmpty == true
                            ? CachedNetworkImageProvider(user!.profileImage!)
                            : null,
                        child: user?.profileImage?.isNotEmpty != true
                            ? Text(
                                user != null && user.fullName.isNotEmpty
                                    ? user.fullName[0].toUpperCase()
                                    : 'G',
                                style: context.appTypography.heading1.copyWith(
                                  color: context.appPalette.primary,
                                ),
                              )
                            : null,
                      ),
                      if (user != null)
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: IconButton(
                              tooltip: 'Change profile picture',
                              style: IconButton.styleFrom(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onPrimary,
                              ),
                              onPressed: () =>
                                  _changeProfilePicture(context, auth),
                              icon: const Icon(
                                Icons.camera_alt_rounded,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppDimensions.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user != null ? user.fullName : 'Guest User',
                          style: context.appTypography.heading2.copyWith(
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user != null
                              ? user.email
                              : 'Explore costumes & rentals',
                          style: context.appTypography.bodySecondary.copyWith(
                            color: context.appPalette.textMuted,
                          ),
                        ),
                        if (user != null && user.isBusinessOwner) ...[
                          const SizedBox(height: AppDimensions.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.appPalette.primary.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusRound,
                              ),
                            ),
                            child: Text(
                              'Verified Business Owner',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: context.appPalette.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            // Profile Actions List
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: context.appPalette.border),
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    // Business Access (Admin Area per Section 8)
                    ListTile(
                      leading: Icon(
                        Icons.store_rounded,
                        color: context.appPalette.primary,
                      ),
                      title: Text(
                        auth.isBusinessOwner
                            ? 'Business Information'
                            : 'Business Access (Admin)',
                        style: context.appTypography.heading3,
                      ),
                      subtitle: Text(
                        auth.isBusinessOwner
                            ? auth.currentBusiness?.businessName ??
                                  'Edit business profile and contact details'
                            : 'Manage costumes, rentals, inventory, and revenue',
                        style: context.appTypography.caption,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (auth.isGuest) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LoginView(
                                onAuthSuccess: () {
                                  Navigator.pop(context);
                                  if (!auth.isBusinessOwner) {
                                    _showBusinessAccessDialog(context, auth);
                                  }
                                },
                              ),
                            ),
                          );
                        } else if (auth.isBusinessOwner) {
                          _editBusinessInformation(context, auth);
                        } else {
                          _showBusinessAccessDialog(context, auth);
                        }
                      },
                    ),
                    const Divider(height: 1),

                    if (auth.isBusinessOwner) ...[
                      ListTile(
                        leading: Icon(
                          Icons.storefront_outlined,
                          color: context.appPalette.primary,
                        ),
                        title: Text(
                          'Store Settings',
                          style: context.appTypography.heading3,
                        ),
                        subtitle: Text(
                          'Store hours, payment accounts, and delivery zones',
                          style: context.appTypography.caption,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StoreSettingsView(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                    ],

                    if (user != null) ...[
                      ListTile(
                        leading: Icon(
                          Icons.manage_accounts_outlined,
                          color: context.appPalette.primary,
                        ),
                        title: Text(
                          'Account Settings',
                          style: context.appTypography.heading3,
                        ),
                        subtitle: Text(
                          'Update your name and contact number',
                          style: context.appTypography.caption,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _editAccountProfile(context, auth),
                      ),
                      const Divider(height: 1),
                    ],

                    ListTile(
                      title: Text(
                        'Application Preferences',
                        style: context.appTypography.heading3,
                      ),
                      dense: true,
                    ),

                    // User Guide / App Tutorial
                    ListTile(
                      leading: Icon(
                        Icons.menu_book_rounded,
                        color: context.appPalette.secondary,
                      ),
                      title: Text(
                        'User Guide / App Tutorial',
                        style: context.appTypography.heading3,
                      ),
                      subtitle: Text(
                        'Replay the interactive onboarding walkthrough',
                        style: context.appTypography.caption,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        onboardingProv.replay();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const OnboardingView(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.dark_mode_outlined,
                        color: context.appPalette.textMuted,
                      ),
                      title: Text(
                        'Theme Preferences',
                        style: context.appTypography.heading3,
                      ),
                      subtitle: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {themePreference.themeMode},
                        onSelectionChanged: (selection) {
                          themePreference.setThemeMode(selection.first);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.notifications_none_rounded,
                        color: context.appPalette.textMuted,
                      ),
                      title: Text(
                        'Notification Preferences',
                        style: context.appTypography.heading3,
                      ),
                      subtitle: Text(
                        'Notification delivery is not currently connected.',
                        style: context.appTypography.caption,
                      ),
                    ),
                    const Divider(height: 1),

                    // Customer Support & Policies
                    ListTile(
                      leading: Icon(
                        Icons.verified_user_outlined,
                        color: context.appPalette.statusActiveRental,
                      ),
                      title: Text(
                        'Rental Policies & Terms',
                        style: context.appTypography.heading3,
                      ),
                      subtitle: Text(
                        'Security deposits, return deadlines, and care rules',
                        style: context.appTypography.caption,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Rental Policies'),
                            content: const Text(
                              '1. Rental fees are calculated per day.\n2. Security deposits are refundable upon undamaged costume return.\n3. Late returns may incur daily charges.\n4. Clean and sanitization procedures are undertaken after each rental.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            // Authentication Action Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: auth.isAuthenticated
                        ? context.appPalette.statusRejected
                        : context.appPalette.primary,
                  ),
                  foregroundColor: auth.isAuthenticated
                      ? context.appPalette.statusRejected
                      : context.appPalette.primary,
                ),
                onPressed: auth.isLoading
                    ? null
                    : () async {
                        if (auth.isAuthenticated) {
                          await _confirmSignOut(context, auth);
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginView(),
                            ),
                          );
                        }
                      },
                child: Text(
                  auth.isAuthenticated ? 'Sign Out' : 'Log In / Register',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountProfileDialog extends StatefulWidget {
  const _AccountProfileDialog({
    required this.fullName,
    required this.contactNumber,
  });

  final String fullName;
  final String contactNumber;

  @override
  State<_AccountProfileDialog> createState() => _AccountProfileDialogState();
}

class _AccountProfileDialogState extends State<_AccountProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.fullName);
    _contactController = TextEditingController(text: widget.contactNumber);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Account Settings'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your name.'
                  : null,
            ),
            const SizedBox(height: AppDimensions.md),
            TextFormField(
              controller: _contactController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Contact number'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'fullName': _nameController.text,
              'contactNumber': _contactController.text,
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _BusinessInformationDialog extends StatefulWidget {
  const _BusinessInformationDialog({
    required this.businessName,
    required this.description,
    required this.address,
    required this.contactInformation,
  });

  final String businessName;
  final String description;
  final String address;
  final String contactInformation;

  @override
  State<_BusinessInformationDialog> createState() =>
      _BusinessInformationDialogState();
}

class _BusinessInformationDialogState
    extends State<_BusinessInformationDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _contactController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.businessName);
    _descriptionController = TextEditingController(text: widget.description);
    _addressController = TextEditingController(text: widget.address);
    _contactController = TextEditingController(text: widget.contactInformation);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Business Information'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Business name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a business name.'
                    : null,
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                controller: _contactController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Contact information',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'businessName': _nameController.text,
              'businessDescription': _descriptionController.text,
              'businessAddress': _addressController.text,
              'contactInformation': _contactController.text,
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

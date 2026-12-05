import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/task_item.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/task_service.dart';
import '../services/user_service.dart';
import '../utils/theme.dart';
import '../utils/ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthService();
  final _tasks = TaskService();
  final _userService = UserService();
  late final Stream<List<TaskItem>> _taskStream;
  late final Stream<UserProfile> _profileStream;

  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _taskStream = _tasks.watchTasks();
    _profileStream = _userService.watchProfile();
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(
      context,
      title: 'Log out?',
      message:
          'Are you sure you want to exit TaskMate? Unsynced offline edits will be preserved locally.',
      confirmLabel: 'Log out',
    );
    if (ok) await _auth.signOut();
  }

  void _copyUserId(String uid) {
    if (uid.isEmpty) return;
    Clipboard.setData(ClipboardData(text: uid));
    setState(() => _copied = true);
    showMessage('User ID copied to clipboard!', isSuccess: true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _showEditProfileModal(UserProfile profile) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: profile.name);
    final programCtrl = TextEditingController(text: profile.program);
    final trackCtrl = TextEditingController(text: profile.academicTrack);
    final yearCtrl = TextEditingController(text: profile.classYear);
    final semesterCtrl = TextEditingController(text: profile.semester);
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: TaskMateColors.surfaceCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 48,
                            height: 4,
                            decoration: BoxDecoration(
                              color: TaskMateColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Edit Student Profile',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: TaskMateColors.onSurface,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full Name *',
                            hintText: 'Enter your full name',
                          ),
                          validator: (v) {
                            if ((v ?? '').trim().isEmpty) {
                              return 'Please enter your name.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: programCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Program / Major',
                            hintText: 'Enter your degree or major',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: trackCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Academic Track',
                            hintText: 'Enter track (e.g. Undergrad)',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: yearCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Class Year',
                                  hintText: 'e.g. Class of 2027',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: semesterCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Semester',
                                  hintText: 'e.g. 1st Sem 2026',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: TaskMateColors.primaryContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: saving
                                ? null
                                : () async {
                                    if (!(formKey.currentState?.validate() ??
                                        false)) {
                                      return;
                                    }
                                    setModalState(() => saving = true);
                                    try {
                                      await _userService.updateProfile(
                                        name: nameCtrl.text,
                                        program: programCtrl.text,
                                        academicTrack: trackCtrl.text,
                                        classYear: yearCtrl.text,
                                        semester: semesterCtrl.text,
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      showMessage(
                                        'Profile saved to Firebase!',
                                        isSuccess: true,
                                      );
                                    } catch (e) {
                                      showMessage('Could not save profile: $e');
                                    } finally {
                                      if (ctx.mounted) {
                                        setModalState(() => saving = false);
                                      }
                                    }
                                  },
                            child: saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Save Profile',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nameCtrl.dispose();
      programCtrl.dispose();
      trackCtrl.dispose();
      yearCtrl.dispose();
      semesterCtrl.dispose();
    });
  }

  void _showNotificationPreferencesModal(UserProfile profile) {
    bool pushEnabled = profile.pushNotifications;
    bool emailEnabled = profile.emailWarnings;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: TaskMateColors.surfaceCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 4,
                      decoration: BoxDecoration(
                        color: TaskMateColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Notification Preferences',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: TaskMateColors.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: Text(
                      'Push Notifications',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: TaskMateColors.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Instant alerts for coursework and due updates',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: TaskMateColors.onSurfaceVariant,
                      ),
                    ),
                    value: pushEnabled,
                    activeThumbColor: TaskMateColors.primary,
                    onChanged: (val) {
                      setModalState(() => pushEnabled = val);
                    },
                  ),
                  const Divider(color: TaskMateColors.surfaceContainer),
                  SwitchListTile(
                    title: Text(
                      'Deadline Email Warnings',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: TaskMateColors.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Reminders sent 24 hours prior to deadline',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: TaskMateColors.onSurfaceVariant,
                      ),
                    ),
                    value: emailEnabled,
                    activeThumbColor: TaskMateColors.primary,
                    onChanged: (val) {
                      setModalState(() => emailEnabled = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TaskMateColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              setModalState(() => saving = true);
                              try {
                                await _userService
                                    .updateNotificationPreferences(
                                  pushNotifications: pushEnabled,
                                  emailWarnings: emailEnabled,
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                showMessage(
                                  'Preferences saved to Firebase',
                                  isSuccess: true,
                                );
                              } catch (e) {
                                showMessage('Could not save preferences: $e');
                              } finally {
                                if (ctx.mounted) {
                                  setModalState(() => saving = false);
                                }
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Save Preferences',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: TaskMateColors.background,
      body: StreamBuilder<UserProfile>(
        stream: _profileStream,
        builder: (context, profileSnap) {
          final profile = profileSnap.data ??
              UserProfile.fromMap(null, authUser: authUser);
          final displayName = profile.displayName;
          final email = profile.email;
          final uid = profile.uid;
          final initials = profile.initials;

          return StreamBuilder<List<TaskItem>>(
            stream: _taskStream,
            builder: (context, snapshot) {
              final allTasks = snapshot.data ?? [];
              final completedCount =
                  allTasks.where((t) => t.isCompleted).length;
              final totalCount = allTasks.length;
              final onTimeRate = totalCount == 0
                  ? '0%'
                  : '${((completedCount / totalCount) * 100).toInt()}%';

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Profile Avatar Card
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: TaskMateColors.surfaceLow,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: TaskMateColors.outlineVariant),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Stack(
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: const BoxDecoration(
                                        color: TaskMateColors.primaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          initials,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: TaskMateColors.surfaceCard,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: TaskMateColors.surfaceLow,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.verified_rounded,
                                          size: 14,
                                          color: TaskMateColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              displayName,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: TaskMateColors.onSurface,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (profile
                                              .academicTrack.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: TaskMateColors
                                                    .secondaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(9999),
                                              ),
                                              child: Text(
                                                profile.academicTrack,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: TaskMateColors.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        profile.program.isNotEmpty
                                            ? profile.program
                                            : 'Tap edit to set your program',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12,
                                          color: TaskMateColors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.school_outlined,
                                            size: 14,
                                            color: TaskMateColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            profile.classYear.isNotEmpty
                                                ? profile.classYear
                                                : 'Set class year',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: TaskMateColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit Profile',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                    color: TaskMateColors.primary,
                                  ),
                                  onPressed: () =>
                                      _showEditProfileModal(profile),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Academic Velocity 3-card grid
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'ACADEMIC VELOCITY',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: TaskMateColors.onSurfaceVariant,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: TaskMateColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Synced',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: TaskMateColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          Row(
                            children: [
                              Expanded(
                                child: _buildVelocityCard(
                                  icon: Icons.calendar_month_outlined,
                                  iconBg: TaskMateColors.surfaceContainer,
                                  iconColor: TaskMateColors.primary,
                                  label: 'Semester',
                                  value: profile.semester.isNotEmpty
                                      ? profile.semester
                                      : 'Not set',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildVelocityCard(
                                  icon: Icons.task_alt_rounded,
                                  iconBg: TaskMateColors.secondaryContainer,
                                  iconColor: TaskMateColors.secondary,
                                  label: 'Done',
                                  value: '$completedCount',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildVelocityCard(
                                  icon: Icons.bolt_rounded,
                                  iconBg: TaskMateColors.tertiaryFixed,
                                  iconColor: TaskMateColors.tertiary,
                                  label: 'Completion',
                                  value: onTimeRate,
                                  valueColor: TaskMateColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // User Entity Credentials
                          Text(
                            'USER ENTITY CREDENTIALS',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: TaskMateColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),

                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: TaskMateColors.surfaceCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: TaskMateColors.outlineVariant),
                            ),
                            child: Column(
                              children: [
                                // User ID row
                                Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: const BoxDecoration(
                                        color: TaskMateColors.surfaceContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.badge_outlined,
                                        size: 18,
                                        color: TaskMateColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'User ID',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              color: TaskMateColors
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            uid.isNotEmpty ? uid : 'Not signed in',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: TaskMateColors.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        backgroundColor:
                                            TaskMateColors.surfaceLow,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                      ),
                                      icon: Icon(
                                        _copied
                                            ? Icons.check_rounded
                                            : Icons.content_copy_rounded,
                                        size: 14,
                                        color: TaskMateColors.primary,
                                      ),
                                      label: Text(
                                        _copied ? 'Copied' : 'Copy',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: TaskMateColors.primary,
                                        ),
                                      ),
                                      onPressed: () => _copyUserId(uid),
                                    ),
                                  ],
                                ),
                                const Divider(
                                    color: TaskMateColors.surfaceContainer,
                                    height: 18),

                                // Email row
                                Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: const BoxDecoration(
                                        color: TaskMateColors.surfaceContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.mail_outline_rounded,
                                        size: 18,
                                        color: TaskMateColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Account Email',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              color: TaskMateColors
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            email.isNotEmpty
                                                ? email
                                                : 'No email',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              color: TaskMateColors.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            TaskMateColors.secondaryContainer,
                                        borderRadius:
                                            BorderRadius.circular(9999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            size: 12,
                                            color: TaskMateColors.primary,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            authUser?.emailVerified == true
                                                ? 'Verified'
                                                : 'Active',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: TaskMateColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Preferences & Security
                          Text(
                            'PREFERENCES & SECURITY',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: TaskMateColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),

                          Container(
                            decoration: BoxDecoration(
                              color: TaskMateColors.surfaceCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: TaskMateColors.outlineVariant),
                            ),
                            child: Column(
                              children: [
                                ListTile(
                                  leading: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: TaskMateColors.surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.notifications_active_outlined,
                                      size: 18,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  title: Text(
                                    'Notification Preferences',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Push: ${profile.pushNotifications ? 'On' : 'Off'} • Email: ${profile.emailWarnings ? 'On' : 'Off'}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                  onTap: () =>
                                      _showNotificationPreferencesModal(profile),
                                ),
                                const Divider(
                                    color: TaskMateColors.surfaceContainer,
                                    height: 1),
                                ListTile(
                                  leading: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: TaskMateColors.surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.sync_rounded,
                                      size: 18,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  title: Text(
                                    'Offline Cache & Sync',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Firestore local persistence active',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                  onTap: () {
                                    showMessage(
                                        'Local persistence is enabled. Offline changes sync automatically.');
                                  },
                                ),
                                const Divider(
                                    color: TaskMateColors.surfaceContainer,
                                    height: 1),
                                ListTile(
                                  leading: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: TaskMateColors.surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.lock_person_outlined,
                                      size: 18,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  title: Text(
                                    'Firebase Account & Security',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Connected to Firebase Auth',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: TaskMateColors.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                  onTap: () {
                                    showMessage(
                                        'Authenticated via Firebase Auth.');
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Log out button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: TaskMateColors.surfaceLow,
                                foregroundColor: TaskMateColors.error,
                                side: const BorderSide(
                                  color: Color(0xFFF6D0D0),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 20),
                              label: Text(
                                'Log Out',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: _signOut,
                            ),
                          ),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildVelocityCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TaskMateColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TaskMateColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: TaskMateColors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: valueColor ?? TaskMateColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

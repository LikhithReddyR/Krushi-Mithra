import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/screens/login_screen.dart';
import 'package:smart_farm/screens/orders_screen.dart';
import 'package:smart_farm/screens/locate_farm_screen.dart';
import 'package:smart_farm/widgets/farm_loader.dart';
import 'package:provider/provider.dart';
import 'package:smart_farm/screens/scan_history_screen.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/services/theme_service.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/screens/language_selection_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  String _name = '';
  String _fatherName = '';
  String _location = '';
  String _majorCrops = '';
  String _phone = '';
  String _farmSize = '2.5 Acres';
  String _profileImageUrl = '';
  Uint8List? _decodedProfileImage;

  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _cropsController = TextEditingController();
  final _phoneController = TextEditingController();
  final _farmSizeController = TextEditingController(text: '2.5 Acres');

  String _activeUid = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _locationController.dispose();
    _cropsController.dispose();
    _phoneController.dispose();
    _farmSizeController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      // 1. Resolve user by active login email first (primary identity for OTP-based accounts)
      String? email;
      try {
        email = await AuthService.getUserEmail();
      } catch (_) {}
      if (email == null || email.trim().isEmpty) {
        try {
          email = FirebaseAuth.instance.currentUser?.email;
        } catch (_) {}
      }

      String uid = '';
      try {
        uid = (await AuthService.getUserId()) ?? '';
      } catch (_) {}
      if (uid.isEmpty) {
        try {
          uid = FirebaseAuth.instance.currentUser?.uid ?? '';
        } catch (_) {}
      }

      DocumentSnapshot<Map<String, dynamic>>? userDoc;

      if (email != null && email.trim().isNotEmpty) {
        final cleanEmail = email.trim();
        try {
          var query = await FirebaseFirestore.instance
              .collection('users')
              .where('email', isEqualTo: cleanEmail)
              .limit(1)
              .get();
          if (query.docs.isEmpty && cleanEmail != cleanEmail.toLowerCase()) {
            query = await FirebaseFirestore.instance
                .collection('users')
                .where('email', isEqualTo: cleanEmail.toLowerCase())
                .limit(1)
                .get();
          }
          if (query.docs.isNotEmpty) {
            userDoc = query.docs.first;
            _activeUid = userDoc.id;
            await AuthService.saveSession(
              email: cleanEmail,
              uid: _activeUid,
              name: userDoc.data()?['name'],
            );
          }
        } catch (e) {
          debugPrint('ProfileScreen: Error querying user by email: $e');
        }
      }

      // 2. Fallback to UID query if not resolved by email
      if (userDoc == null && uid.isNotEmpty) {
        try {
          final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
          if (doc.exists) {
            userDoc = doc;
            _activeUid = uid;
          }
        } catch (e) {
          debugPrint('ProfileScreen: Error querying user by uid: $e');
        }
      }

      if (userDoc != null && userDoc.exists) {
        final data = userDoc.data()!;
        _name = data['name'] ?? '';
        _fatherName = data['fatherName'] ?? '';
        _location = data['location'] ?? '';
        _majorCrops = data['majorCrops'] ?? '';
        _phone = data['phone'] ?? '';
        _farmSize = (data['farmSize'] != null && (data['farmSize'] as String).isNotEmpty)
            ? data['farmSize']
            : '2.5 Acres';
        _profileImageUrl = data['profileImageUrl'] ?? data['profileUrl'] ?? '';

        if (_name.trim().isNotEmpty) {
          AuthService.updateUserName(_name.trim());
        }
      } else {
        // 3. Brand new profile: populate clean initial display name from email
        if (email != null && email.trim().isNotEmpty) {
          final rawPrefix = email.trim().split('@').first;
          final cleanLetters = rawPrefix.replaceAll(RegExp(r'[^a-zA-Z]'), ' ').trim();
          _name = cleanLetters.isNotEmpty
              ? cleanLetters.split(RegExp(r'\s+')).map((s) => s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : '').join(' ').trim()
              : 'Farmer';
        } else {
          _name = 'Farmer';
        }
        _location = 'Karnataka, India';
        _farmSize = '2.5 Acres';
      }

      _nameController.text = _name;
      _fatherNameController.text = _fatherName;
      _locationController.text = _location;
      _cropsController.text = _majorCrops;
      _phoneController.text = _phone;
      _farmSizeController.text = _farmSize;

      if (_profileImageUrl.startsWith('base64:')) {
        try {
          _decodedProfileImage = base64Decode(_profileImageUrl.substring(7));
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('ProfileScreen: Exception in _loadProfile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    final currentEmail = (await AuthService.getUserEmail()) ?? FirebaseAuth.instance.currentUser?.email ?? '';

    if (_activeUid.isEmpty) {
      if (currentEmail.isNotEmpty) {
        try {
          final query = await FirebaseFirestore.instance
              .collection('users')
              .where('email', isEqualTo: currentEmail.trim())
              .limit(1)
              .get();
          if (query.docs.isNotEmpty) {
            _activeUid = query.docs.first.id;
          }
        } catch (_) {}
      }
      if (_activeUid.isEmpty) {
        _activeUid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid ?? '';
      }
      if (_activeUid.isEmpty) {
        final newDoc = FirebaseFirestore.instance.collection('users').doc();
        _activeUid = newDoc.id;
      }
    }

    setState(() => _isSaving = true);
    try {
      final newName = _nameController.text.trim();
      final newFather = _fatherNameController.text.trim();
      final newLoc = _locationController.text.trim();
      final newCrops = _cropsController.text.trim();
      final newPhone = _phoneController.text.trim();
      final newFarmSize = _farmSizeController.text.trim().isEmpty ? '2.5 Acres' : _farmSizeController.text.trim();

      final profileData = <String, dynamic>{
        'name': newName.isNotEmpty ? newName : 'Farmer',
        'fatherName': newFather,
        'location': newLoc,
        'majorCrops': newCrops,
        'phone': newPhone,
        'farmSize': newFarmSize,
        'profileImageUrl': _profileImageUrl,
        'profileUrl': _profileImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (currentEmail.isNotEmpty) {
        profileData['email'] = currentEmail.trim();
      }

      await FirebaseFirestore.instance.collection('users').doc(_activeUid).set(
        profileData,
        SetOptions(merge: true),
      );

      await AuthService.updateUserName(newName.isNotEmpty ? newName : 'Farmer');
      if (currentEmail.isNotEmpty) {
        await AuthService.saveSession(
          email: currentEmail.trim(),
          uid: _activeUid,
          name: newName.isNotEmpty ? newName : 'Farmer',
        );
      }

      setState(() {
        _name = newName;
        _fatherName = newFather;
        _location = newLoc;
        _majorCrops = newCrops;
        _phone = newPhone;
        _farmSize = newFarmSize;
        _isEditing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Profile updated successfully!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to save profile: $e', style: const TextStyle(color: Colors.white)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickAvatar() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);
      setState(() {
        _profileImageUrl = 'base64:$base64String';
        _decodedProfileImage = bytes;
      });

      // If user isn't actively editing text fields, auto-save the avatar directly
      if (!_isEditing && _activeUid.isNotEmpty) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(_activeUid).set({
            'profileImageUrl': _profileImageUrl,
            'profileUrl': _profileImageUrl,
          }, SetOptions(merge: true));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: const Color(0xFF1E293B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                content: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Profile photo updated!', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            );
          }
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final isDark = themeService.isDarkMode;
    final primaryColor = Theme.of(context).primaryColor;
    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF7F9F6);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        body: Center(child: FarmLoader(size: 80, color: primaryColor)),
      );
    }

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Stack(
        children: [
          // 1. Lush Green Landscape Header Banner
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 250,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/farm_bg.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF14532D), const Color(0xFF0F172A)]
                            : [const Color(0xFF2E7D32), const Color(0xFFE8F5E9)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                // Soft gradient fading into content
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: isDark ? 0.65 : 0.25),
                        Colors.transparent,
                        scaffoldBg.withValues(alpha: 0.85),
                        scaffoldBg,
                      ],
                      stops: const [0.0, 0.45, 0.85, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Main Scrollable Content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar: "My Profile" + Subtitle + Menu Button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                TranslationService.translate('my_profile'),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : const Color(0xFF0F291E),
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                TranslationService.translate('farmer_quote'),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Circular Menu Button
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _showSettingsAndActivityMenu(context),
                            borderRadius: BorderRadius.circular(22),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                                border: Border.all(
                                  color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.menu_rounded,
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Hero Farmer Profile Card
                  _buildHeroProfileCard(isDark),

                  const SizedBox(height: 14),

                  // 4 Quick Stats Grid
                  _buildQuickStatsRow(isDark),

                  const SizedBox(height: 20),

                  // Personal Information Section Header + Card
                  _buildPersonalInformationSection(isDark),

                  const SizedBox(height: 16),

                  // "Keep your profile updated" Advisory Banner
                  _buildAdvisoryBanner(isDark),

                  const SizedBox(height: 18),

                  // Primary Action Button: "Edit Profile ➔" or "Save Profile ➔"
                  _buildPrimaryActionButton(isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 1. HERO FARMER CARD ----------

  Widget _buildHeroProfileCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.antiAlias,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar with camera icon overlay
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : Colors.white,
                        width: 3.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFDCFCE7),
                      backgroundImage: _profileImageUrl.isEmpty
                          ? const NetworkImage('https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=300&q=80')
                          : (_profileImageUrl.startsWith('http')
                              ? NetworkImage(_profileImageUrl)
                              : _profileImageUrl.startsWith('base64:')
                                  ? (_decodedProfileImage != null ? MemoryImage(_decodedProfileImage!) : null)
                                  : FileImage(File(_profileImageUrl)) as ImageProvider),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickAvatar,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF166534),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 14),

              // Farmer Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Badge: "🌱 Farmer"
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.eco,
                            size: 13,
                            color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Farmer",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Name
                    Text(
                      _name.isNotEmpty
                          ? (_name.contains('🌱') ? _name : "$_name 🌱")
                          : "Farmer 🌱",
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 3),

                    // Location Pin + Name
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            _location.isNotEmpty ? _location : "Karnataka, India",
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    // Motto / Quote
                    Text(
                      "“Growing better food for a healthier tomorrow.”",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- 2. QUICK STATS 4-CARD ROW ----------

  Widget _buildQuickStatsRow(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // 1. Major Crop
          Expanded(
            child: _buildQuickStatCard(
              icon: Icons.eco,
              iconColor: const Color(0xFF16A34A),
              bgColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
              borderColor: isDark ? Colors.white12 : const Color(0xFFDCFCE7),
              label: "Major Crop",
              value: _majorCrops.isNotEmpty ? _majorCrops : "Not set",
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 6),

          // 2. Farm Size
          Expanded(
            child: _buildQuickStatCard(
              icon: Icons.grain,
              iconColor: const Color(0xFF65A30D),
              bgColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF7FEE7),
              borderColor: isDark ? Colors.white12 : const Color(0xFFECFCCB),
              label: "Farm Size",
              value: _farmSize.isNotEmpty ? _farmSize : "2.5 Acres",
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 6),

          // 3. Status
          Expanded(
            child: _buildQuickStatCard(
              icon: Icons.wb_sunny,
              iconColor: const Color(0xFFEAB308),
              bgColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFFEFCE8),
              borderColor: isDark ? Colors.white12 : const Color(0xFFFEF08A),
              label: "Status",
              value: "Active",
              valueColor: const Color(0xFF16A34A),
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 6),

          // 4. Location
          Expanded(
            child: _buildQuickStatCard(
              icon: Icons.location_on,
              iconColor: const Color(0xFF0284C7),
              bgColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F9FF),
              borderColor: isDark ? Colors.white12 : const Color(0xFFBAE6FD),
              label: "Location",
              value: _location.isNotEmpty ? _location : "Karnataka, India",
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String label,
    required String value,
    Color? valueColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: valueColor ?? (isDark ? Colors.white : const Color(0xFF0F172A)),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ---------- 3. PERSONAL INFORMATION SECTION ----------

  Widget _buildPersonalInformationSection(bool isDark) {
    return Column(
      children: [
        // Section Header Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                flex: 3,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person, color: Color(0xFF166534), size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "Personal Information 🌱",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F291E),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: InkWell(
                  onTap: _isSaving ? null : () {
                    if (_isEditing) {
                      _saveProfile();
                    } else {
                      setState(() => _isEditing = true);
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF334155) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isSaving)
                          const SizedBox(width: 14, height: 14, child: FarmLoader.small())
                        else ...[
                          Icon(
                            _isEditing ? Icons.check : Icons.edit,
                            size: 14,
                            color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _isEditing ? TranslationService.translate('save_profile') : TranslationService.translate('edit_profile'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 5-Item Personal Information Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            children: [
              // 1. Full Name
              _buildInfoRow(
                icon: Icons.person,
                iconColor: const Color(0xFF166534),
                iconBgColor: isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7),
                label: TranslationService.translate('full_name'),
                controller: _nameController,
                fallbackValue: _name.isNotEmpty ? _name : "Farmer",
                isDark: isDark,
              ),
              _buildRowDivider(isDark),

              // 2. Father's Name
              _buildInfoRow(
                icon: Icons.people_alt,
                iconColor: const Color(0xFF0D9488),
                iconBgColor: isDark ? const Color(0xFF134E4A) : const Color(0xFFCCFBF1),
                label: TranslationService.translate('father_name'),
                controller: _fatherNameController,
                fallbackValue: _fatherName.isNotEmpty ? _fatherName : "Not specified",
                isDark: isDark,
              ),
              _buildRowDivider(isDark),

              // 3. Address / Location
              _buildInfoRow(
                icon: Icons.location_on,
                iconColor: const Color(0xFFDC2626),
                iconBgColor: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFEE2E2),
                label: TranslationService.translate('location'),
                controller: _locationController,
                fallbackValue: _location.isNotEmpty ? _location : "Karnataka, India",
                isDark: isDark,
              ),
              _buildRowDivider(isDark),

              // 4. Major Crops
              _buildInfoRow(
                icon: Icons.eco,
                iconColor: const Color(0xFFD97706),
                iconBgColor: isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7),
                label: TranslationService.translate('major_crops'),
                controller: _cropsController,
                fallbackValue: _majorCrops.isNotEmpty ? _majorCrops : "Not specified",
                isDark: isDark,
              ),
              _buildRowDivider(isDark),

              // 5. Phone
              _buildInfoRow(
                icon: Icons.phone,
                iconColor: const Color(0xFF7C3AED),
                iconBgColor: isDark ? const Color(0xFF581C87) : const Color(0xFFF3E8FF),
                label: TranslationService.translate('mobile_number'),
                controller: _phoneController,
                fallbackValue: _phone.isNotEmpty ? _phone : "Not specified",
                keyboardType: TextInputType.phone,
                isDark: isDark,
              ),

              if (_isEditing) ...[
                _buildRowDivider(isDark),
                // 6. Farm Size (editable)
                _buildInfoRow(
                  icon: Icons.grain,
                  iconColor: const Color(0xFF65A30D),
                  iconBgColor: isDark ? const Color(0xFF365314) : const Color(0xFFF7FEE7),
                  label: TranslationService.translate('farm_size'),
                  controller: _farmSizeController,
                  fallbackValue: _farmSize,
                  isDark: isDark,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRowDivider(bool isDark) {
    return Divider(
      height: 14,
      thickness: 0.8,
      indent: 52,
      endIndent: 4,
      color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String label,
    required TextEditingController controller,
    required String fallbackValue,
    TextInputType keyboardType = TextInputType.text,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Circular Icon Container
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Label & Value or TextField
          Expanded(
            child: _isEditing
                ? TextField(
                    controller: controller,
                    keyboardType: keyboardType,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      labelText: label,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                        ),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFF16A34A), width: 1.5),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        controller.text.trim().isEmpty ? fallbackValue : controller.text.trim(),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: controller.text.trim().isEmpty && (fallbackValue == "Not specified" || fallbackValue == "Not set")
                              ? (isDark ? Colors.white38 : Colors.black38)
                              : (isDark ? Colors.white : const Color(0xFF0F172A)),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
          ),

          // Trailing Chevron
          Icon(
            Icons.chevron_right,
            color: isDark ? Colors.white24 : const Color(0xFF94A3B8),
            size: 20,
          ),
        ],
      ),
    );
  }

  // ---------- 4. ADVISORY BANNER ----------

  Widget _buildAdvisoryBanner(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14532D).withValues(alpha: 0.35) : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF22C55E).withValues(alpha: 0.25) : const Color(0xFFC8E6C9),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF166534) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.spa_rounded,
                color: Color(0xFF16A34A),
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Keep your profile updated",
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Accurate information helps us provide better crop advisories, market prices and schemes.",
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.nature_people_rounded,
            color: isDark ? const Color(0xFF4ADE80).withValues(alpha: 0.5) : const Color(0xFF2E7D32).withValues(alpha: 0.45),
            size: 36,
          ),
        ],
      ),
    );
  }

  // ---------- 5. PRIMARY ACTION BUTTON ----------

  Widget _buildPrimaryActionButton(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF14532D),
            foregroundColor: Colors.white,
            elevation: 2,
            shadowColor: const Color(0xFF14532D).withValues(alpha: 0.35),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: _isSaving ? null : () {
            if (_isEditing) {
              _saveProfile();
            } else {
              setState(() => _isEditing = true);
            }
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isSaving)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
              else ...[
                Icon(
                  _isEditing ? Icons.check_circle_outline : Icons.edit_outlined,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _isEditing ? TranslationService.translate('save_profile') : TranslationService.translate('edit_profile'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- SETTINGS & ACTIVITY DRAWER / BOTTOM SHEET ----------

  void _showSettingsAndActivityMenu(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context, listen: false);
    final isDark = themeService.isDarkMode;
    final primaryColor = Theme.of(context).primaryColor;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Material(
            color: surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              TranslationService.translate('settings_and_activity'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.receipt_long, color: primaryColor, size: 20),
              ),
              title: Text(TranslationService.translate('my_orders'), style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, FastPageRoute(page: OrdersScreen()));
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.history, color: Color(0xFF2563EB), size: 20),
              ),
              title: Text(TranslationService.translate('scan_history'), style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, FastPageRoute(page: const ScanHistoryScreen()));
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.map, color: Color(0xFFD97706), size: 20),
              ),
              title: Text(TranslationService.translate('locate_my_farm'), style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  FastPageRoute(page: const LocateFarmScreen()),
                );
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF065F46) : const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.translate, color: Color(0xFF059669), size: 20),
              ),
              title: Text(TranslationService.translate('change_language'), style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              subtitle: Text(
                TranslationService.currentLanguage.value,
                style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () {
                Navigator.pop(context);
                LanguageSelectionScreen.showLanguageBottomSheet(context);
              },
            ),
            const Divider(height: 20),
            StatefulBuilder(
              builder: (context, setModalState) {
                final currentIsDark = themeService.isDarkMode;
                return SwitchListTile(
                  title: Text(TranslationService.translate('dark_mode'), style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      currentIsDark ? Icons.dark_mode : Icons.light_mode,
                      color: currentIsDark ? const Color(0xFFFBBF24) : const Color(0xFF0284C7),
                      size: 20,
                    ),
                  ),
                  value: currentIsDark,
                  activeTrackColor: primaryColor,
                  onChanged: (val) {
                    themeService.setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
                    setModalState(() {});
                  },
                );
              },
            ),
            const Divider(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.logout, color: Colors.red, size: 20),
              ),
              title: Text(TranslationService.translate('log_out'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                await AuthService.logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    FastPageRoute(page: const LoginScreen()),
                    (route) => false,
                  );
                }
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    ),
  ),
),
);
  }
}

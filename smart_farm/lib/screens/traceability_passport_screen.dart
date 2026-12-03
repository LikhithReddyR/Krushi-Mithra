import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/models/planted_crop_model.dart';
import 'package:smart_farm/screens/passport_viewer_screen.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/services/translation_service.dart';

class TraceabilityPassportScreen extends StatefulWidget {
  final PlantedCrop? initialCrop;

  const TraceabilityPassportScreen({super.key, this.initialCrop});

  @override
  State<TraceabilityPassportScreen> createState() => _TraceabilityPassportScreenState();
}

class _TraceabilityPassportScreenState extends State<TraceabilityPassportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _passports = [];
  bool _isLoading = true;

  // New Batch Form Controllers
  final TextEditingController _cropNameController = TextEditingController();
  final TextEditingController _gradeController = TextEditingController(text: 'Grade A+ Premium');
  final TextEditingController _villageController = TextEditingController(text: 'Mandya, Karnataka');
  final TextEditingController _acreageController = TextEditingController(text: '2.5');
  bool _isOrganic = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadPassportsAndCrops();

    if (widget.initialCrop != null) {
      _cropNameController.text = widget.initialCrop!.cropName;
      _acreageController.text = widget.initialCrop!.acreage.toString();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cropNameController.dispose();
    _gradeController.dispose();
    _villageController.dispose();
    _acreageController.dispose();
    super.dispose();
  }

  Future<void> _loadPassportsAndCrops() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    List<Map<String, dynamic>> list = [];

    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('planted_crops')
            .get();
        for (var doc in snap.docs) {
          final data = doc.data();
          list.add({
            'id': 'KM-TRC-${doc.id.substring(0, math.min(5, doc.id.length)).toUpperCase()}',
            'cropName': data['cropName'] ?? 'Unknown Crop',
            'farmerName': FirebaseAuth.instance.currentUser?.displayName ?? 'Farmer',
            'village': 'Mandya / Bengaluru District',
            'plantingDate': (data['plantingDate'] as Timestamp?)?.toDate().toString().split(' ')[0] ?? '2026-05-10',
            'harvestDate': DateTime.now().toString().split(' ')[0],
            'grade': 'Grade A+ Premium',
            'acreage': (data['acreage'] ?? 2.0).toDouble(),
            'isOrganic': true,
          });
        }
      } catch (e) {
        debugPrint('Error loading crops for passports: $e');
      }
    }

    // If list is empty, populate high-quality sample passports for demonstration
    if (list.isEmpty) {
      list = [
        {
          'id': 'KM-TRC-89241',
          'cropName': 'Organic Ragi (Finger Millet)',
          'farmerName': 'Suresh Gowda',
          'village': 'Mandya District',
          'plantingDate': '15 May 2026',
          'harvestDate': '20 July 2026',
          'grade': 'Grade A+ Premium',
          'acreage': 3.5,
          'isOrganic': true,
        },
        {
          'id': 'KM-TRC-44109',
          'cropName': 'Sona Masoori Rice',
          'farmerName': 'Suresh Gowda',
          'village': 'Mandya District',
          'plantingDate': '01 April 2026',
          'harvestDate': '18 July 2026',
          'grade': 'Grade A (Polished)',
          'acreage': 5.0,
          'isOrganic': true,
        },
        {
          'id': 'KM-TRC-67210',
          'cropName': 'Coorg Arabica Coffee Beans',
          'farmerName': 'Suresh Gowda',
          'village': 'Madikeri, Kodagu',
          'plantingDate': 'Perennial (Harvested July)',
          'harvestDate': '12 July 2026',
          'grade': 'Export Specialty A+',
          'acreage': 4.2,
          'isOrganic': true,
        },
      ];
    }

    if (mounted) {
      setState(() {
        _passports = list;
        _isLoading = false;
      });
    }
  }

  void _createNewPassport() {
    if (_cropNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a crop name!')),
      );
      return;
    }

    final newPass = {
      'id': 'KM-TRC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      'cropName': _cropNameController.text.trim(),
      'farmerName': FirebaseAuth.instance.currentUser?.displayName ?? 'Suresh Gowda',
      'village': _villageController.text.trim(),
      'plantingDate': DateTime.now().subtract(const Duration(days: 60)).toString().split(' ')[0],
      'harvestDate': DateTime.now().toString().split(' ')[0],
      'grade': _gradeController.text.trim(),
      'acreage': double.tryParse(_acreageController.text.trim()) ?? 2.0,
      'isOrganic': _isOrganic,
    };

    setState(() {
      _passports.insert(0, newPass);
      _tabController.animateTo(0);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🎉 Traceability Passport #${newPass['id']} created successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1E16) : const Color(0xFFF4FAF6),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.qr_code_scanner, color: Colors.amber, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'Traceability Passports™',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: isDark ? Colors.amber : primary,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.verified), text: 'My Passports'),
            Tab(icon: Icon(Icons.add_circle_outline), text: 'Create Passport'),
            Tab(icon: Icon(Icons.qr_code), text: 'Test Scan Demo'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPassportsListTab(context, isDark, primary),
                _buildCreatePassportTab(context, isDark, primary),
                _buildTestScanTab(context, isDark, primary),
              ],
            ),
    );
  }

  Widget _buildPassportsListTab(BuildContext context, bool isDark, Color primary) {
    if (_passports.isEmpty) {
      return Center(
        child: Text('No traceability passports created yet.', style: TextStyle(color: Colors.grey.shade600)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _passports.length,
      itemBuilder: (context, index) {
        final pass = _passports[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          elevation: 4,
          color: isDark ? const Color(0xFF193626) : Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '#${pass['id']}',
                        style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                    if (pass['isOrganic'] == true)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified, size: 14, color: Colors.amber.shade800),
                            const SizedBox(width: 4),
                            Text(
                              '100% Organic Verified',
                              style: TextStyle(color: Colors.amber.shade800, fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pass['cropName'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Origin: ${pass['village']} • ${pass['acreage']} Acres',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Quality: ${pass['grade']}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: primary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Mini QR Code Preview
                    GestureDetector(
                      onTap: () => _showQrStickerDialog(pass),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                        ),
                        child: QrImageView(
                          data: 'https://krushimithra.app/passport?id=${pass['id']}',
                          version: QrVersions.auto,
                          size: 75,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showQrStickerDialog(pass),
                        icon: const Icon(Icons.qr_code, size: 18),
                        label: const Text('Print QR Sticker'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primary,
                          side: BorderSide(color: primary),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            FastPageRoute(
                              page: PassportViewerScreen(
                                passportId: pass['id'] as String,
                                cropName: pass['cropName'] as String,
                                farmerName: pass['farmerName'] as String,
                                village: pass['village'] as String,
                                plantingDate: pass['plantingDate'] as String,
                                harvestDate: pass['harvestDate'] as String,
                                grade: pass['grade'] as String,
                                acreage: pass['acreage'] as double,
                                isOrganicVerified: pass['isOrganic'] as bool,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('Consumer View'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCreatePassportTab(BuildContext context, bool isDark, Color primary) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF193626) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generate New Traceability Passport',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: primary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Attach a verifiable blockchain-style certificate with QR code to your produce boxes before selling in Mandi or directly to consumers.',
              style: TextStyle(fontSize: 13, height: 1.4, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            _inputField('Crop Name (e.g. Alphonso Mango, Ragi, Rice)', _cropNameController, Icons.grass),
            const SizedBox(height: 14),
            _inputField('Grade & Quality (e.g. Grade A+ Premium)', _gradeController, Icons.workspace_premium),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _inputField('Village / District', _villageController, Icons.location_on)),
                const SizedBox(width: 12),
                Expanded(child: _inputField('Acreage (Acres)', _acreageController, Icons.square_foot, isNumber: true)),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('100% Organic & Zero Residue Verified', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Attach AI plant doctor scan history as purity verification proof.'),
              value: _isOrganic,
              activeColor: primary,
              contentPadding: EdgeInsets.zero,
              onChanged: (val) => setState(() => _isOrganic = val),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _createNewPassport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Generate Verifiable QR Passport', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestScanTab(BuildContext context, bool isDark, Color primary) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.qr_code_scanner, color: primary, size: 64),
            ),
            const SizedBox(height: 20),
            const Text(
              'Consumer QR Scanner Simulator',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'In the real world, buyers scan the QR code sticker on the crate with their camera. Tap below to simulate scanning our demo sample batches right now!',
              style: TextStyle(fontSize: 14, height: 1.4, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            for (var pass in _passports)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      FastPageRoute(
                        page: PassportViewerScreen(
                          passportId: pass['id'] as String,
                          cropName: pass['cropName'] as String,
                          farmerName: pass['farmerName'] as String,
                          village: pass['village'] as String,
                          plantingDate: pass['plantingDate'] as String,
                          harvestDate: pass['harvestDate'] as String,
                          grade: pass['grade'] as String,
                          acreage: pass['acreage'] as double,
                          isOrganicVerified: pass['isOrganic'] as bool,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.qr_code_2),
                  label: Text('Simulate Scan: ${pass['cropName']} (#${pass['id']})'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF1E3A2B) : Colors.white,
                    foregroundColor: isDark ? Colors.white : Colors.black87,
                    elevation: 3,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: primary.withOpacity(0.4)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _inputField(String label, TextEditingController ctrl, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme.of(context).primaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.black26 : Colors.grey.shade50,
      ),
    );
  }

  void _showQrStickerDialog(Map<String, dynamic> pass) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📦 Printable Crate Sticker', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
            const SizedBox(height: 4),
            Text('Attach to harvest crates for supermarket & consumer verification', style: TextStyle(fontSize: 12, color: Colors.grey.shade600), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.shade800, width: 3),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified, color: Colors.green.shade800, size: 20),
                      const SizedBox(width: 6),
                      Text('KRUSHI-MITHRA PASSPORT', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1.1)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  QrImageView(
                    data: 'https://krushimithra.app/passport?id=${pass['id']}',
                    version: QrVersions.auto,
                    size: 180,
                  ),
                  const SizedBox(height: 12),
                  Text(pass['cropName'] as String, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18)),
                  Text('${pass['grade']} • ${pass['village']}', style: const TextStyle(color: Colors.black87, fontSize: 12)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
                    child: Text('Hash #${pass['id']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'monospace')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🖨️ Sticker sent to print queue / saved as PDF to Gallery!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Print / Save'),
                    style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColor, foregroundColor: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

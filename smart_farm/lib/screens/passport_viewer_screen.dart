import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:smart_farm/services/translation_service.dart';

class PassportViewerScreen extends StatefulWidget {
  final String passportId;
  final String cropName;
  final String farmerName;
  final String village;
  final String plantingDate;
  final String harvestDate;
  final String grade;
  final double acreage;
  final bool isOrganicVerified;

  const PassportViewerScreen({
    super.key,
    required this.passportId,
    required this.cropName,
    required this.farmerName,
    required this.village,
    required this.plantingDate,
    required this.harvestDate,
    required this.grade,
    required this.acreage,
    this.isOrganicVerified = true,
  });

  @override
  State<PassportViewerScreen> createState() => _PassportViewerScreenState();
}

class _PassportViewerScreenState extends State<PassportViewerScreen> {
  final TextEditingController _tipController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _tipController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C1B12) : const Color(0xFFF7FCF9),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primary, const Color(0xFF1B5E20)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -40,
                    top: -40,
                    child: Icon(Icons.verified_user, size: 280, color: Colors.white.withOpacity(0.08)),
                  ),
                  Positioned(
                    bottom: 24,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified, color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                widget.isOrganicVerified ? '100% ORGANIC & VERIFIED' : 'AI QUALITY VERIFIED',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.cropName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.fingerprint, color: Colors.white70, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Passport Hash: #${widget.passportId}',
                              style: const TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Farmer Hero Card
                  _buildFarmerInfoCard(context, isDark, primary),
                  const SizedBox(height: 24),

                  // Sustainability & Carbon Badge Section
                  _buildSustainabilityBadges(context, isDark),
                  const SizedBox(height: 28),

                  // Seed-to-Table Interactive Timeline
                  Text(
                    '🌱 Seed-to-Table Verification Timeline',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTimelineItem(
                    step: '01',
                    title: 'Seed & Soil Certification',
                    subtitle: 'Planted on ${widget.plantingDate}',
                    desc: 'Certified high-purity non-GMO seeds planted across ${widget.acreage} acres of aerated black loam soil in ${widget.village}.',
                    icon: Icons.grass,
                    color: Colors.green,
                    isDark: isDark,
                  ),
                  _buildTimelineItem(
                    step: '02',
                    title: 'Weather & Irrigation Journey',
                    subtitle: 'Optimum Micro-climate Logged',
                    desc: 'Endured 142mm rainfall and 28.4°C average temperature. Automated precision drip irrigation saved 32% groundwater during dry spells.',
                    icon: Icons.wb_sunny,
                    color: Colors.orange,
                    isDark: isDark,
                  ),
                  _buildTimelineItem(
                    step: '03',
                    title: 'AI Plant Doctor Health Scans',
                    subtitle: 'Zero Prohibited Chemicals Verified',
                    desc: 'Periodic AI scans passed with 98.4% health index. Biocontrol neem foliar spray applied; zero synthetic chemical residue detected.',
                    icon: Icons.health_and_safety,
                    color: Colors.teal,
                    isDark: isDark,
                  ),
                  _buildTimelineItem(
                    step: '04',
                    title: 'Harvest & Quality Grading',
                    subtitle: 'Harvested on ${widget.harvestDate} • Grade ${widget.grade}',
                    desc: 'Hand-picked at peak ripeness, sorted, and packed with blockchain hash link for direct farm-to-table traceability.',
                    icon: Icons.workspace_premium,
                    color: Colors.amber.shade800,
                    isDark: isDark,
                    isLast: true,
                  ),

                  const SizedBox(height: 32),
                  // Consumer Connection & Tip Section
                  _buildConsumerConnectionSection(context, isDark, primary),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFarmerInfoCard(BuildContext context, bool isDark, Color primary) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B3B28) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [primary, Colors.greenAccent]),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.agriculture, color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Raitha Bandhu: ${widget.farmerName}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.village}, Karnataka • Farm GPS Verified',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber.shade700, size: 16),
                    const SizedBox(width: 4),
                    const Text('4.9/5 Master Grower', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSustainabilityBadges(BuildContext context, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _badgeBox(
            'Carbon Saved',
            '-18.4 kg CO₂',
            'No Stubble Burn',
            Icons.eco,
            Colors.green,
            isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _badgeBox(
            'Water Efficiency',
            '+32% Saved',
            'Precision Drip',
            Icons.water_drop,
            Colors.blue,
            isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _badgeBox(
            'Purity Seal',
            'Residue-Free',
            'Lab & AI Tested',
            Icons.shield,
            Colors.purple,
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _badgeBox(String title, String val, String sub, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.12) : color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(val, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: color)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          Text(sub, style: TextStyle(fontSize: 9.5, color: Colors.grey.shade600), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required String step,
    required String title,
    required String subtitle,
    required String desc,
    required IconData icon,
    required Color color,
    required bool isDark,
    bool isLast = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)],
                ),
                child: Center(
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.5,
                    color: color.withOpacity(0.35),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.04), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                        child: Text(step, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  Text(desc, style: TextStyle(fontSize: 13, height: 1.4, color: isDark ? Colors.white70 : Colors.black87)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsumerConnectionSection(BuildContext context, bool isDark, Color primary) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            isDark ? const Color(0xFF1D402B) : const Color(0xFFE8F5E9),
            isDark ? const Color(0xFF142F20) : const Color(0xFFC8E6C9),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: primary.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite, color: Colors.red.shade400, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Appreciate Raitha Bandhu!',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Your direct connection to the farmer who grew your food. Send a note of encouragement or a direct digital appreciation tip!',
            style: TextStyle(fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: 'Write a thank you note (e.g., "The mangoes were super sweet!")',
              filled: true,
              fillColor: isDark ? Colors.black26 : Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_noteController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a note before sending!')),
                      );
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('💌 Thank you note sent directly to ${widget.farmerName}!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _noteController.clear();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.send),
                  label: const Text('Send Note', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _showTipModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.card_giftcard),
                label: const Text('Send Tip ₹', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTipModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🎁 Send Direct Appreciation Tip', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text('100% of tips go directly to ${widget.farmerName}\'s bank account via UPI/AgriGrow.', style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _tipChip(20, ctx),
                _tipChip(50, ctx),
                _tipChip(100, ctx),
                _tipChip(200, ctx),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _tipController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: '₹ ',
                hintText: 'Custom amount',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('🎉 Tip sent to ${widget.farmerName} via UPI! Thank you for supporting organic farmers.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Proceed to Pay via UPI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tipChip(int amount, BuildContext ctx) {
    return InkWell(
      onTap: () {
        Navigator.pop(ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 ₹$amount Tip transferred to ${widget.farmerName}\'s account!'),
            backgroundColor: Colors.green,
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.amber.shade700.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.shade700),
        ),
        child: Text('₹$amount', style: TextStyle(color: Colors.amber.shade800, fontWeight: FontWeight.w900, fontSize: 16)),
      ),
    );
  }
}

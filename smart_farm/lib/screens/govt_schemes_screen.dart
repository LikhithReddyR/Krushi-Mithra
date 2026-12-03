import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class GovtSchemesScreen extends StatefulWidget {
  const GovtSchemesScreen({super.key});

  @override
  State<GovtSchemesScreen> createState() => _GovtSchemesScreenState();
}

class _GovtSchemesScreenState extends State<GovtSchemesScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<Map<String, dynamic>> _schemes = [
    {
      'title': 'PM-KISAN Samman Nidhi',
      'kannada_title': 'ಪ್ರಧಾನ ಮಂತ್ರಿ ಕಿಸಾನ್ ಸಮ್ಮಾನ್ ನಿಧಿ',
      'category': 'Financial Support',
      'benefit': '₹6,000 / year',
      'frequency': '3 Installments of ₹2,000 via DBT',
      'description':
          'Central sector scheme providing income support to all landholding farmer families across India to supplement financial needs for agricultural inputs.',
      'eligibility': 'All landholding farmers with cultivable land registered in state land records.',
      'portalUrl': 'https://pmkisan.gov.in',
      'icon': Icons.account_balance,
      'color': Colors.green,
    },
    {
      'title': 'Krishi Bhagya Scheme (Karnataka)',
      'kannada_title': 'ಕೃಷಿ ಭಾಗ್ಯ ಯೋಜನೆ',
      'category': 'Subsidies',
      'benefit': 'Up to 80% - 90% Subsidy',
      'frequency': 'One-time farm infrastructure grant',
      'description':
          'Flagship Karnataka state government scheme for rainfed dryland agriculture, supporting farm ponds (Krishi Honda), polythene tarpaulin lining, diesel/solar pumps, and micro-irrigation (drip/sprinkler).',
      'eligibility': 'Rainfed and dryland farmers in notified taluks of Karnataka.',
      'portalUrl': 'https://raitamitra.karnataka.gov.in',
      'icon': Icons.water_drop,
      'color': Colors.blue,
    },
    {
      'title': 'Pradhan Mantri Fasal Bima Yojana (PMFBY)',
      'kannada_title': 'ಪ್ರಧಾನ ಮಂತ್ರಿ ಫಸಲ್ ಬಿಮಾ ಯೋಜನೆ',
      'category': 'Insurance',
      'benefit': 'Comprehensive Crop Loss Coverage',
      'frequency': 'Per cropping season (Kharif & Rabi)',
      'description':
          'Low-cost crop insurance shielding farmers against crop failure due to drought, unseasonal heavy rain, flood, pest outbreaks, and post-harvest cyclone damage.',
      'eligibility': 'All farmers growing notified crops (Kharif: 2% premium, Rabi: 1.5% premium, Commercial: 5%).',
      'portalUrl': 'https://pmfby.gov.in',
      'icon': Icons.security,
      'color': Colors.orange,
    },
    {
      'title': 'Raitha Siri Scheme (Millets)',
      'kannada_title': 'ರೈತ ಸಿರಿ ಸಿರಿಧಾನ್ಯ ಪ್ರೋತ್ಸಾಹ ಯೋಜನೆ',
      'category': 'Financial Support',
      'benefit': '₹10,000 / Hectare',
      'frequency': 'Direct DBT transfer per crop cycle',
      'description':
          'Karnataka government incentive deposited directly into bank accounts of farmers cultivating nutri-millets (Ragi, Navane, Same, Haraka, Korale, Baragu).',
      'eligibility': 'Farmers cultivating notified millets on verified RTC / Pahani land in Karnataka.',
      'portalUrl': 'https://raitamitra.karnataka.gov.in',
      'icon': Icons.grass,
      'color': Colors.teal,
    },
    {
      'title': 'Kisan Credit Card (KCC)',
      'kannada_title': 'ಕಿಸಾನ್ ಕ್ರೆಡಿಟ್ ಕಾರ್ಡ್ ಯೋಜನೆ',
      'category': 'Financial Support',
      'benefit': 'Low-Interest Loans up to ₹3 Lakh at 4%',
      'frequency': 'Revolving crop loan facility',
      'description':
          'Affordable institutional credit for buying seeds, fertilizers, pesticides, animal feed, and meeting farm operational costs with interest subvention.',
      'eligibility': 'Individual farmers, joint liability groups, tenant farmers, dairy & poultry farmers.',
      'portalUrl': 'https://myscheme.gov.in/schemes/kcc',
      'icon': Icons.credit_card,
      'color': Colors.purple,
    },
    {
      'title': 'Soil Health Card Scheme',
      'kannada_title': 'ಮಣ್ಣು ಆರೋಗ್ಯ ಕಾರ್ಡ್ ಯೋಜನೆ',
      'category': 'Soil & Tech',
      'benefit': 'Free Periodic Soil Testing & Advice',
      'frequency': 'Issued every 2 years',
      'description':
          'Provides farmers with detailed lab test reports of soil nutrient status (N, P, K, pH, EC, Zinc, Iron) and crop-wise dosage recommendations to cut fertilizer waste.',
      'eligibility': 'All agricultural landholders in rural and peri-urban districts.',
      'portalUrl': 'https://soilhealth.dac.gov.in',
      'icon': Icons.science,
      'color': Colors.brown,
    },
    {
      'title': 'PM KUSUM Solar Pump Scheme',
      'kannada_title': 'ಪಿಎಂ ಕುಸುಮ್ ಸೌರ ಪಂಪ್ ಯೋಜನೆ',
      'category': 'Subsidies',
      'benefit': '60% - 90% Subsidy on Solar Pumps',
      'frequency': 'Standalone solar water pump grant',
      'description':
          'Solarization of agricultural water pumps to eliminate diesel reliance, provide free daylight irrigation, and let farmers sell surplus solar energy to DISCOMs.',
      'eligibility': 'Farmers, farmer groups, cooperatives, and water user associations with borewell or surface water.',
      'portalUrl': 'https://pmkusum.mnre.gov.in',
      'icon': Icons.wb_sunny,
      'color': Colors.amber.shade800,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black87;

    final filteredSchemes = _schemes.where((scheme) {
      final matchesCat = _selectedCategory == 'All' || scheme['category'] == _selectedCategory;
      final q = _searchQuery.toLowerCase().trim();
      final matchesSearch = q.isEmpty ||
          scheme['title'].toString().toLowerCase().contains(q) ||
          scheme['kannada_title'].toString().toLowerCase().contains(q) ||
          scheme['description'].toString().toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Government Schemes'),
      ),
      body: Column(
        children: [
          // Header search bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            color: isDark ? const Color(0xFF1E293B) : Colors.green.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search schemes (e.g. PM-KISAN, Krishi Bhagya)...',
                    hintStyle: TextStyle(
                      color: isDark ? const Color(0xFFCBD5E1) : Colors.grey.shade600,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(Icons.search, color: Theme.of(context).primaryColor),
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'All',
                      'Financial Support',
                      'Subsidies',
                      'Insurance',
                      'Soil & Tech',
                    ].map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.white : textColor,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: Theme.of(context).primaryColor,
                          backgroundColor: surfaceColor,
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Schemes List
          Expanded(
            child: filteredSchemes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 54, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text(
                          'No schemes found matching your search.',
                          style: TextStyle(fontSize: 15, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    itemCount: filteredSchemes.length,
                    itemBuilder: (context, index) {
                      final scheme = filteredSchemes[index];
                      final Color badgeColor = scheme['color'] as Color;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Category badge & Icon
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(scheme['icon'] as IconData, color: badgeColor, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          scheme['title'],
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          scheme['kannada_title'],
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      scheme['category'],
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Benefit Highlight Card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF0F172A) : Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark ? Colors.white12 : Colors.green.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.stars, color: Colors.amber.shade700, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          style: TextStyle(fontSize: 13, color: textColor),
                                          children: [
                                            TextSpan(
                                              text: '${scheme['benefit']} • ',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF22C55E),
                                              ),
                                            ),
                                            TextSpan(
                                              text: scheme['frequency'],
                                              style: TextStyle(
                                                color: isDark ? const Color(0xFFCBD5E1) : Colors.grey.shade700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Description
                              Text(
                                scheme['description'],
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  color: isDark ? const Color(0xFFCBD5E1) : Colors.grey.shade800,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Eligibility
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.check_circle, size: 16, color: Color(0xFF22C55E)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Eligibility: ${scheme['eligibility']}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action Button: Apply / Official Portal
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Theme.of(context).primaryColor),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  icon: const Icon(Icons.open_in_browser, size: 18),
                                  label: const Text('View Official Portal / Apply Online'),
                                  onPressed: () async {
                                    final url = Uri.parse(scheme['portalUrl']);
                                    if (await canLaunchUrl(url)) {
                                      await launchUrl(url, mode: LaunchMode.externalApplication);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

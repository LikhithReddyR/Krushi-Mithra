import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/services/machinery_booking_service.dart';
import 'package:smart_farm/services/machinery_location_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/machinery_image.dart';

class MachineryBookingDetailsScreen extends StatefulWidget {
  final MachineVariant variant;
  final MachineCategory category;
  final DateTime selectedDate;
  final String timeSlot;
  final int durationDays;
  final bool includeOperator;
  final double totalAmount;

  const MachineryBookingDetailsScreen({
    super.key,
    required this.variant,
    required this.category,
    required this.selectedDate,
    required this.timeSlot,
    required this.durationDays,
    required this.includeOperator,
    required this.totalAmount,
  });

  @override
  State<MachineryBookingDetailsScreen> createState() =>
      _MachineryBookingDetailsScreenState();
}

class _MachineryBookingDetailsScreenState
    extends State<MachineryBookingDetailsScreen> {
  static const Color primaryOrange = Color(0xFFF5A623);
  static const Color darkForestGreen = Color(0xFF15803D);

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _landmarkController;
  late TextEditingController _purposeController;

  String _roadAccessibility = 'wide_paved_road';
  String _selectedWorkType = 'work_ploughing';
  String _paymentMethod = 'pay_after_work';
  bool _isSubmitting = false;

  final List<String> _quickWorkTypeKeys = [
    'work_ploughing',
    'work_rotavator',
    'work_canal',
    'work_levelling',
    'work_haulage',
  ];

  @override
  void initState() {
    super.initState();
    final initialName = AuthService.userNameNotifier.value;
    _nameController = TextEditingController(
      text: (initialName.isNotEmpty && initialName != 'Farmer') ? initialName : '',
    );
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _landmarkController = TextEditingController();

    final currentLoc = MachineryLocationService.instance.currentLocation;
    _addressController = TextEditingController(
      text: (currentLoc.isNotEmpty && currentLoc != 'Select Location')
          ? currentLoc
          : 'Agricultural Land, Ramanagara, Karnataka',
    );

    _purposeController = TextEditingController(
      text: TranslationService.translate('work_ploughing'),
    );

    _loadUserSession();
  }

  Future<void> _loadUserSession() async {
    final email = await AuthService.getUserEmail();
    final name = await AuthService.getUserName();
    if (mounted) {
      setState(() {
        if (email != null && email.isNotEmpty && _emailController.text.isEmpty) {
          _emailController.text = email;
        }
        if (name != null && name.isNotEmpty && _nameController.text.isEmpty && name != 'Farmer') {
          _nameController.text = name;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _landmarkController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  String _getShiftDisplayName(String shift) {
    if (shift.contains('Full Day')) {
      return TranslationService.translate('full_day_shift_title');
    } else if (shift.contains('Morning')) {
      return TranslationService.translate('morning_shift_title');
    } else if (shift.contains('Afternoon')) {
      return TranslationService.translate('afternoon_shift_title');
    }
    return shift;
  }

  Future<void> _handleConfirmBooking() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    final bookingId = 'KM-BKG-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    final roadAccessDisplay = TranslationService.translate(_roadAccessibility);
    final fullAddress = _landmarkController.text.trim().isNotEmpty
        ? '${_addressController.text.trim()} (Near: ${_landmarkController.text.trim()}, Access: $roadAccessDisplay)'
        : '${_addressController.text.trim()} (Access: $roadAccessDisplay)';

    final workTypeName = TranslationService.translate(_selectedWorkType);
    final workNotes = _purposeController.text.trim().isNotEmpty
        ? (_purposeController.text.trim() == workTypeName
            ? workTypeName
            : '$workTypeName - ${_purposeController.text.trim()}')
        : workTypeName;

    final paymentDisplay = _paymentMethod == 'online_upi'
        ? TranslationService.translate('online_upi')
        : TranslationService.translate('pay_after_work');

    final booking = MachineryBooking(
      bookingId: bookingId,
      machineId: widget.variant.id,
      machineName: widget.variant.localizedLabel,
      categoryId: widget.category.id,
      brand: widget.variant.brand,
      imageUrl: widget.variant.imageUrl,
      customerName: _nameController.text.trim(),
      customerPhone: _phoneController.text.trim(),
      customerEmail: _emailController.text.trim(),
      farmAddress: fullAddress,
      workPurpose: workNotes,
      bookingDate: widget.selectedDate,
      timeSlot: _getShiftDisplayName(widget.timeSlot),
      durationDays: widget.durationDays,
      includeOperator: widget.includeOperator,
      totalAmount: widget.totalAmount,
      paymentMethod: paymentDisplay,
      createdAt: DateTime.now(),
    );

    // 1. Dispatch Email Receipt via EmailJS
    await MachineryBookingService.instance.sendBookingEmail(booking);

    // 2. Persist booking locally
    await MachineryBookingService.instance.saveBooking(booking);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    // 3. Show Celebration Digital Gate Pass Dialog
    _showBookingSuccessDialog(booking);
  }

  void _showBookingSuccessDialog(MachineryBooking booking) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = NumberFormat('#,##,###');
    final dateStr = DateFormat('EEE, dd MMM yyyy').format(booking.bookingDate);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(22.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                // Top Success Emblem
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF16A34A),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  TranslationService.translate('booking_confirmed_title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF15803D),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${TranslationService.translate('token_label')} ${booking.bookingId}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF334155),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Email notification message pill
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.mark_email_read, color: Color(0xFF2563EB), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${TranslationService.translate('receipt_dispatched_to')} ${booking.customerEmail}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF1E40AF),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Ticket breakdown
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildReceiptRow(
                        TranslationService.translate('equipment_label'),
                        booking.machineName,
                        isBold: true,
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        TranslationService.translate('dispatch_date'),
                        dateStr,
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        TranslationService.translate('work_shift'),
                        booking.timeSlot,
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        TranslationService.translate('operator_label'),
                        booking.includeOperator
                            ? TranslationService.translate('certified_driver_included')
                            : TranslationService.translate('self_operated_included'),
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        TranslationService.translate('payment_method_title'),
                        booking.paymentMethod,
                      ),
                      const Divider(height: 16),
                      _buildReceiptRow(
                        TranslationService.translate('total_payable_amount'),
                        '₹${currency.format(booking.totalAmount.toInt())}',
                        isBold: true,
                        valueColor: const Color(0xFF16A34A),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Done CTA Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx); // Close dialog
                      Navigator.pop(context); // Close details screen back to list
                    },
                    child: Text(
                      TranslationService.translate('back_to_yard'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value,
      {bool isBold = false, Color? valueColor}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: valueColor ?? (isDark ? Colors.white : const Color(0xFF1E293B)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLang, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final currency = NumberFormat('#,##,###');
        final dateStr = DateFormat('EEE, dd MMM yyyy').format(widget.selectedDate);

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TranslationService.translate('farm_dispatch_booking'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  TranslationService.translate('step_2_of_2'),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 14),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified, size: 14, color: Color(0xFF059669)),
                    const SizedBox(width: 4),
                    Text(
                      TranslationService.translate('yard_verified'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Perforated Booking Ticket Card
                        _buildRentalTicketCard(isDark, dateStr),
                        const SizedBox(height: 18),

                        // 2. Farmer Contact Information Card
                        _buildCardWrapper(
                          isDark: isDark,
                          icon: Icons.person_pin_rounded,
                          title: TranslationService.translate('farmer_identity_contact'),
                          subtitle: TranslationService.translate('farmer_contact_desc'),
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _nameController,
                                label: TranslationService.translate('farmer_full_name'),
                                hint: TranslationService.translate('farmer_name_hint'),
                                icon: Icons.person_outline,
                                isDark: isDark,
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return TranslationService.translate('enter_full_name_error');
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),

                              _buildPhoneField(isDark),
                              const SizedBox(height: 12),

                              _buildTextField(
                                controller: _emailController,
                                label: TranslationService.translate('email_for_receipt'),
                                hint: 'e.g. ramesh.farmer@gmail.com',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                isDark: isDark,
                                helperText: TranslationService.translate('email_helper'),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return TranslationService.translate('enter_email_error');
                                  }
                                  if (!val.contains('@') || !val.contains('.')) {
                                    return TranslationService.translate('enter_valid_email_error');
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 3. Farm Land Delivery & Rural Access Card
                        _buildCardWrapper(
                          isDark: isDark,
                          icon: Icons.add_location_alt_rounded,
                          title: TranslationService.translate('farm_location_approach'),
                          subtitle: TranslationService.translate('farm_location_desc'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTextField(
                                controller: _addressController,
                                label: TranslationService.translate('farm_delivery_address'),
                                hint: TranslationService.translate('farm_address_hint'),
                                icon: Icons.location_on_outlined,
                                maxLines: 2,
                                isDark: isDark,
                                suffix: IconButton(
                                  icon: const Icon(Icons.my_location, color: primaryOrange),
                                  tooltip: TranslationService.translate('use_current_location'),
                                  onPressed: () {
                                    final loc = MachineryLocationService.instance.currentLocation;
                                    if (loc.isNotEmpty && loc != 'Select Location') {
                                      setState(() => _addressController.text = loc);
                                    }
                                  },
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return TranslationService.translate('enter_farm_address_error');
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),

                              _buildTextField(
                                controller: _landmarkController,
                                label: TranslationService.translate('nearest_landmark'),
                                hint: TranslationService.translate('landmark_hint'),
                                icon: Icons.storefront_outlined,
                                isDark: isDark,
                              ),
                              const SizedBox(height: 14),

                              // Approach road accessibility
                              Text(
                                TranslationService.translate('approach_road_accessibility'),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildRoadAccessPill(
                                      'wide_paved_road',
                                      Icons.local_shipping_outlined,
                                      isDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildRoadAccessPill(
                                      'narrow_mud_path',
                                      Icons.agriculture_outlined,
                                      isDark,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Nature of field work
                              Text(
                                TranslationService.translate('nature_of_field_work'),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _quickWorkTypeKeys.map((key) {
                                  final isSelected = _selectedWorkType == key;
                                  final label = TranslationService.translate(key);
                                  return ChoiceChip(
                                    label: Text(label),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val) {
                                        setState(() {
                                          _selectedWorkType = key;
                                          _purposeController.text = label;
                                        });
                                      }
                                    },
                                    selectedColor: primaryOrange.withValues(alpha: 0.15),
                                    backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      color: isSelected
                                          ? const Color(0xFFB45309)
                                          : (isDark ? Colors.white70 : Colors.black87),
                                    ),
                                    side: BorderSide(
                                      color: isSelected
                                          ? primaryOrange
                                          : (isDark ? Colors.white12 : Colors.grey.shade300),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 4. Transparent Rental Invoice Card
                        _buildCardWrapper(
                          isDark: isDark,
                          icon: Icons.receipt_long_rounded,
                          title: TranslationService.translate('transparent_fare_breakdown'),
                          subtitle: TranslationService.translate('zero_hidden_fees_desc'),
                          child: Column(
                            children: [
                              _buildFareRow(
                                '${TranslationService.translate('base_machinery_rental')} (${widget.durationDays} ${widget.durationDays == 1 ? TranslationService.translate('day_singular') : TranslationService.translate('days_plural')})',
                                '₹${currency.format((widget.durationDays * widget.variant.pricePerDay).toInt())}',
                                isDark,
                              ),
                              const SizedBox(height: 8),
                              _buildFareRow(
                                TranslationService.translate('yard_certified_operator'),
                                widget.includeOperator
                                    ? '₹${currency.format((widget.durationDays * 500).toInt())}'
                                    : TranslationService.translate('self_operated'),
                                isDark,
                                isFree: !widget.includeOperator,
                              ),
                              const SizedBox(height: 8),
                              _buildFareRow(
                                TranslationService.translate('fuel_policy'),
                                TranslationService.translate('full_tank_return'),
                                isDark,
                              ),
                              const SizedBox(height: 8),
                              _buildFareRow(
                                TranslationService.translate('security_deposit'),
                                TranslationService.translate('no_advance_lock'),
                                isDark,
                                isFree: true,
                              ),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          TranslationService.translate('total_payable_amount'),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          TranslationService.translate('includes_gst'),
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '₹${currency.format(widget.totalAmount.toInt())}',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF16A34A),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 5. Payment Preference
                        _buildCardWrapper(
                          isDark: isDark,
                          icon: Icons.payments_rounded,
                          title: TranslationService.translate('payment_method_title'),
                          subtitle: TranslationService.translate('payment_method_desc'),
                          child: Column(
                            children: [
                              _buildPaymentOption(
                                titleKey: 'pay_after_work',
                                subtitleKey: 'pay_after_work_desc',
                                value: 'pay_after_work',
                                icon: Icons.money_rounded,
                                isRecommended: true,
                                isDark: isDark,
                              ),
                              _buildPaymentOption(
                                titleKey: 'online_upi',
                                subtitleKey: 'online_upi_desc',
                                value: 'online_upi',
                                icon: Icons.qr_code_rounded,
                                isRecommended: false,
                                isDark: isDark,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),

              // Pinned Bottom Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  border: Border(
                    top: BorderSide(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                    ),
                  ),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              TranslationService.translate('total_payable'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.grey,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              '₹${currency.format(widget.totalAmount.toInt())}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                            Text(
                              _paymentMethod == 'online_upi'
                                  ? TranslationService.translate('upi_on_delivery')
                                  : TranslationService.translate('pay_after_work_short'),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white60 : Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryOrange,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _isSubmitting ? null : _handleConfirmBooking,
                            child: _isSubmitting
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        TranslationService.translate('sending_email'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.send_rounded, size: 18),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          TranslationService.translate('confirm_send_email'),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRentalTicketCard(bool isDark, String dateStr) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                MachineryImage(
                  imageUrl: widget.variant.imageUrl,
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.variant.localizedLabel,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (widget.variant.brand != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.variant.brand!,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              dateStr,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${widget.durationDays} ${widget.durationDays == 1 ? TranslationService.translate('day_singular') : TranslationService.translate('days_plural')}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Perforated separator
          Row(
            children: [
              Container(
                width: 10,
                height: 20,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(10),
                    bottomRight: Radius.circular(10),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final boxWidth = constraints.constrainWidth();
                    const dashWidth = 5.0;
                    final dashCount = (boxWidth / (2 * dashWidth)).floor();
                    return Flex(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      direction: Axis.horizontal,
                      children: List.generate(dashCount, (_) {
                        return SizedBox(
                          width: dashWidth,
                          height: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white24 : Colors.grey.shade300,
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
              Container(
                width: 10,
                height: 20,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule, size: 14, color: Colors.grey),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _getShiftDisplayName(widget.timeSlot),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.includeOperator
                        ? const Color(0xFF10B981).withValues(alpha: 0.12)
                        : (isDark ? Colors.white10 : Colors.grey.shade100),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: widget.includeOperator
                          ? const Color(0xFF10B981).withValues(alpha: 0.3)
                          : (isDark ? Colors.white12 : Colors.grey.shade300),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.includeOperator ? Icons.person : Icons.agriculture_rounded,
                        size: 13,
                        color: widget.includeOperator ? darkForestGreen : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.includeOperator
                            ? '${TranslationService.translate('operator_label')}: ${TranslationService.translate('with_operator')}'
                            : '${TranslationService.translate('operator_label')}: ${TranslationService.translate('machine_only')}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: widget.includeOperator ? darkForestGreen : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardWrapper({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: primaryOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: primaryOrange),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    Widget? suffix,
    String? helperText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        helperStyle: const TextStyle(fontSize: 11, color: Color(0xFF2563EB)),
        prefixIcon: Icon(icon, size: 19, color: Colors.grey.shade500),
        suffixIcon: suffix,
        filled: true,
        fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Colors.white12 : Colors.grey.shade300,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildPhoneField(bool isDark) {
    return TextFormField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      maxLength: 10,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: TranslationService.translate('mobile_phone_number'),
        hintText: '9876543210',
        helperText: TranslationService.translate('phone_helper'),
        helperStyle: const TextStyle(fontSize: 11, color: Color(0xFF2563EB)),
        counterText: '',
        prefixIcon: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: isDark ? Colors.white12 : Colors.grey.shade300,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🇮🇳', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Text(
                '+91',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
        filled: true,
        fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Colors.white12 : Colors.grey.shade300,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
      ),
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return TranslationService.translate('enter_10_digit_phone');
        }
        if (val.trim().length < 10) {
          return TranslationService.translate('enter_10_digit_phone');
        }
        return null;
      },
    );
  }

  Widget _buildRoadAccessPill(String key, IconData icon, bool isDark) {
    final isSelected = _roadAccessibility == key;
    final title = TranslationService.translate(key);
    return InkWell(
      onTap: () => setState(() => _roadAccessibility = key),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryOrange.withValues(alpha: 0.1)
              : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primaryOrange
                : (isDark ? Colors.white12 : Colors.grey.shade300),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? primaryOrange : Colors.grey.shade600,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFFB45309)
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFareRow(String label, String value, bool isDark, {bool isFree = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isFree ? const Color(0xFF16A34A) : (isDark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required String titleKey,
    required String subtitleKey,
    required String value,
    required IconData icon,
    required bool isRecommended,
    required bool isDark,
  }) {
    final isSelected = _paymentMethod == value;
    final title = TranslationService.translate(titleKey);
    final subtitle = TranslationService.translate(subtitleKey);

    return InkWell(
      onTap: () => setState(() => _paymentMethod = value),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryOrange.withValues(alpha: 0.08)
              : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? primaryOrange
                : (isDark ? Colors.white10 : Colors.grey.shade300),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryOrange.withValues(alpha: 0.15)
                    : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? primaryOrange : Colors.grey.shade600,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isSelected
                                ? const Color(0xFFB45309)
                                : (isDark ? Colors.white : Colors.black87),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isRecommended) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            TranslationService.translate('preferred').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isSelected ? primaryOrange : Colors.grey.shade400,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

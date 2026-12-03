import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/screens/machinery_booking_details_screen.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/widgets/machinery_image.dart';

class MachineryBookingScheduleSheet extends StatefulWidget {
  final MachineVariant variant;
  final MachineCategory category;
  final String currentLocation;

  const MachineryBookingScheduleSheet({
    super.key,
    required this.variant,
    required this.category,
    required this.currentLocation,
  });

  static Future<void> show({
    required BuildContext context,
    required MachineVariant variant,
    required MachineCategory category,
    required String currentLocation,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => MachineryBookingScheduleSheet(
        variant: variant,
        category: category,
        currentLocation: currentLocation,
      ),
    );
  }

  @override
  State<MachineryBookingScheduleSheet> createState() =>
      _MachineryBookingScheduleSheetState();
}

class _MachineryBookingScheduleSheetState
    extends State<MachineryBookingScheduleSheet> {
  static const Color primaryOrange = Color(0xFFF5A623);
  static const Color darkForestGreen = Color(0xFF15803D);

  late DateTime _selectedDate;
  String _selectedShift = 'Full Day (07:00 AM - 06:00 PM)';
  int _durationDays = 1;
  bool _includeOperator = false;

  @override
  void initState() {
    super.initState();
    // Default to tomorrow morning so the farmer has time to prepare
    _selectedDate = DateTime.now().add(const Duration(days: 1));
  }

  double get _calculatedTotal {
    double baseRate;
    if (_durationDays >= 30) {
      final months = (_durationDays / 30).floor();
      final remDays = _durationDays % 30;
      baseRate = (months * widget.variant.pricePerMonth) +
          (remDays * widget.variant.pricePerDay);
    } else if (_durationDays >= 7) {
      final weeks = (_durationDays / 7).floor();
      final remDays = _durationDays % 7;
      baseRate = (weeks * widget.variant.pricePerWeek) +
          (remDays * widget.variant.pricePerDay);
    } else {
      baseRate = _durationDays * widget.variant.pricePerDay;
    }

    final operatorRate = _includeOperator ? (_durationDays * 500.0) : 0.0;
    return baseRate + operatorRate;
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: primaryOrange,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickCustomTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 30),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: primaryOrange,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      final formatted = picked.format(context);
      setState(() => _selectedShift = 'Custom Start: $formatted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = NumberFormat('#,##,###');

    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final dayAfter = now.add(const Duration(days: 2));
    final threeDays = now.add(const Duration(days: 3));

    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLang, _) {
        final dateOptions = [
          {
            'label': TranslationService.translate('tomorrow'),
            'date': tomorrow,
            'sub': TranslationService.translate('next_day'),
          },
          {
            'label': TranslationService.translate('in_2_days'),
            'date': dayAfter,
            'sub': TranslationService.translate('preferred'),
          },
          {
            'label': TranslationService.translate('in_3_days'),
            'date': threeDays,
            'sub': TranslationService.translate('weekend'),
          },
        ];

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.90,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle bar
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              // Step Breadcrumb & Subtitle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month, size: 14, color: Color(0xFF2563EB)),
                          const SizedBox(width: 4),
                          Text(
                            TranslationService.translate('step_1_of_2'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1D4ED8),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      TranslationService.translate('rental_schedule_duration'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Scrollable Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Vehicle Snapshot Card
                      _buildVehicleSummaryCard(isDark, currency),
                      const SizedBox(height: 20),

                      // 2. Date Selection (Visual Calendar Cards)
                      _buildSectionHeader(
                        icon: Icons.event_available,
                        title: TranslationService.translate('work_start_date'),
                        actionLabel: TranslationService.translate('custom_date'),
                        onAction: _pickCustomDate,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ...dateOptions.map((opt) {
                            final date = opt['date'] as DateTime;
                            final isSelected = _selectedDate.year == date.year &&
                                _selectedDate.month == date.month &&
                                _selectedDate.day == date.day;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedDate = date),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? primaryOrange.withValues(alpha: 0.12)
                                        : (isDark ? const Color(0xFF1E293B) : Colors.grey.shade50),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? primaryOrange
                                          : (isDark ? Colors.white10 : Colors.grey.shade200),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        opt['label'] as String,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? const Color(0xFFB45309)
                                              : (isDark ? Colors.white70 : Colors.black87),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat('dd MMM').format(date),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: isSelected
                                              ? primaryOrange
                                              : (isDark ? Colors.white : Colors.black),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? primaryOrange.withValues(alpha: 0.2)
                                              : Colors.grey.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            opt['sub'] as String,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? const Color(0xFFB45309)
                                                  : Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF16A34A)),
                            const SizedBox(width: 5),
                            Text(
                              '${TranslationService.translate('selected_date_prefix')} ${DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 3. Operational Shift / Work Window
                      _buildSectionHeader(
                        icon: Icons.access_time_filled,
                        title: TranslationService.translate('operational_work_shift'),
                        actionLabel: TranslationService.translate('custom_time'),
                        onAction: _pickCustomTime,
                      ),
                      const SizedBox(height: 10),
                      _buildShiftOption(
                        title: TranslationService.translate('full_day_shift_title'),
                        subtitle: TranslationService.translate('full_day_shift_desc'),
                        icon: Icons.wb_sunny,
                        isPopular: true,
                        shiftValue: 'Full Day (07:00 AM - 06:00 PM)',
                        isDark: isDark,
                      ),
                      _buildShiftOption(
                        title: TranslationService.translate('morning_shift_title'),
                        subtitle: TranslationService.translate('morning_shift_desc'),
                        icon: Icons.wb_twilight,
                        isPopular: false,
                        shiftValue: 'Morning (07:00 AM - 12:00 PM)',
                        isDark: isDark,
                      ),
                      _buildShiftOption(
                        title: TranslationService.translate('afternoon_shift_title'),
                        subtitle: TranslationService.translate('afternoon_shift_desc'),
                        icon: Icons.wb_sunny_outlined,
                        isPopular: false,
                        shiftValue: 'Afternoon (01:00 PM - 06:00 PM)',
                        isDark: isDark,
                      ),
                      if (_selectedShift.startsWith('Custom Start:')) ...[
                        _buildShiftOption(
                          title: _selectedShift,
                          subtitle: TranslationService.translate('driver_dispatch_custom_desc'),
                          icon: Icons.schedule,
                          isPopular: false,
                          shiftValue: _selectedShift,
                          isDark: isDark,
                        ),
                      ],
                      const SizedBox(height: 20),

                      // 4. Duration Counter & Long-term Discount Tiers
                      _buildSectionHeader(
                        icon: Icons.timelapse,
                        title: TranslationService.translate('rental_duration_days'),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? Colors.white10 : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$_durationDays ${_durationDays == 1 ? TranslationService.translate('day_singular') : TranslationService.translate('days_plural')} ${TranslationService.translate('days_required_suffix')}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _durationDays >= 30
                                            ? TranslationService.translate('monthly_discount_msg')
                                            : (_durationDays >= 7
                                                ? TranslationService.translate('weekly_discount_msg')
                                                : TranslationService.translate('standard_rate_msg')),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: _durationDays >= 7
                                              ? const Color(0xFF16A34A)
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  children: [
                                    _buildCounterButton(
                                      icon: Icons.remove,
                                      onTap: _durationDays > 1
                                          ? () => setState(() => _durationDays--)
                                          : null,
                                      isDark: isDark,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: Text(
                                        '$_durationDays',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    _buildCounterButton(
                                      icon: Icons.add,
                                      onTap: _durationDays < 90
                                          ? () => setState(() => _durationDays++)
                                          : null,
                                      isDark: isDark,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Quick Day Chips
                            Row(
                              children: [
                                _buildQuickDurationPill(1, '1 ${TranslationService.translate('day_singular')}'),
                                const SizedBox(width: 8),
                                _buildQuickDurationPill(2, '2 ${TranslationService.translate('days_plural')}'),
                                const SizedBox(width: 8),
                                _buildQuickDurationPill(3, '3 ${TranslationService.translate('days_plural')}'),
                                const SizedBox(width: 8),
                                _buildQuickDurationPill(7, '1 ${TranslationService.translate('week_unit')}'),
                                const SizedBox(width: 8),
                                _buildQuickDurationPill(30, '1 ${TranslationService.translate('month_unit')}'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 5. Driver / Certified Operator Option
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _includeOperator
                              ? const Color(0xFFECFDF5)
                              : (isDark ? const Color(0xFF1E293B) : Colors.grey.shade50),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _includeOperator
                                ? const Color(0xFF10B981)
                                : (isDark ? Colors.white10 : Colors.grey.shade200),
                            width: _includeOperator ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _includeOperator
                                    ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                    : Colors.grey.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.engineering,
                                color: _includeOperator
                                    ? darkForestGreen
                                    : Colors.grey.shade600,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        TranslationService.translate('include_certified_driver'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF5A623).withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          TranslationService.translate('driver_rate_chip'),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFB45309),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    TranslationService.translate('driver_explanation'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _includeOperator,
                              activeTrackColor: darkForestGreen,
                              onChanged: (val) => setState(() => _includeOperator = val),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),

              // 6. Sticky Pinned Action Bar
              Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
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
                child: Row(
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            TranslationService.translate('estimated_rental'),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.grey,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '₹${currency.format(_calculatedTotal.toInt())}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                          Text(
                            '$_durationDays ${_durationDays == 1 ? TranslationService.translate('day_singular') : TranslationService.translate('days_plural')} • ${_includeOperator ? TranslationService.translate('with_operator') : TranslationService.translate('machine_only')}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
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
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryOrange,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(context); // Close sheet
                            Navigator.push(
                              context,
                              FastPageRoute(
                                page: MachineryBookingDetailsScreen(
                                  variant: widget.variant,
                                  category: widget.category,
                                  selectedDate: _selectedDate,
                                  timeSlot: _selectedShift,
                                  durationDays: _durationDays,
                                  includeOperator: _includeOperator,
                                  totalAmount: _calculatedTotal,
                                ),
                              ),
                            );
                          },
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  TranslationService.translate('farmer_details_action'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVehicleSummaryCard(bool isDark, NumberFormat currency) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          MachineryImage(
            imageUrl: widget.variant.imageUrl,
            width: 76,
            height: 76,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(14),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.variant.localizedLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.variant.brand != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    widget.variant.brand!,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${TranslationService.translate('yard_label')} ${widget.currentLocation}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '₹${currency.format(widget.variant.pricePerDay.toInt())}${TranslationService.translate('per_day_unit')}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: primaryOrange),
            const SizedBox(width: 7),
            Text(
              title,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        if (actionLabel != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                children: [
                  Text(
                    actionLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: primaryOrange,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right, size: 16, color: primaryOrange),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildShiftOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isPopular,
    required String shiftValue,
    required bool isDark,
  }) {
    final isSelected = _selectedShift == shiftValue;
    return GestureDetector(
      onTap: () => setState(() => _selectedShift = shiftValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryOrange.withValues(alpha: 0.08)
              : (isDark ? const Color(0xFF1E293B) : Colors.grey.shade50),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? primaryOrange
                : (isDark ? Colors.white10 : Colors.grey.shade200),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? primaryOrange : Colors.grey.shade500,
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
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? const Color(0xFFB45309)
                                : (isDark ? Colors.white : Colors.black87),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isPopular) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'POPULAR',
                            style: TextStyle(
                              fontSize: 9,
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

  Widget _buildCounterButton({
    required IconData icon,
    required VoidCallback? onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: onTap != null
              ? (isDark ? Colors.white12 : Colors.white)
              : (isDark ? Colors.white10 : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.grey.shade300,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap != null
              ? (isDark ? Colors.white : Colors.black87)
              : Colors.grey.shade400,
        ),
      ),
    );
  }

  Widget _buildQuickDurationPill(int days, String label) {
    final isSelected = _durationDays == days;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _durationDays = days),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? primaryOrange
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? primaryOrange : Colors.grey.shade300,
            ),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

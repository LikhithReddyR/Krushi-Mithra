import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MachineryBooking {
  final String bookingId;
  final String machineId;
  final String machineName;
  final String categoryId;
  final String? brand;
  final String imageUrl;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String farmAddress;
  final String workPurpose;
  final DateTime bookingDate;
  final String timeSlot;
  final int durationDays;
  final bool includeOperator;
  final double totalAmount;
  final String paymentMethod;
  final DateTime createdAt;

  MachineryBooking({
    required this.bookingId,
    required this.machineId,
    required this.machineName,
    required this.categoryId,
    this.brand,
    required this.imageUrl,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.farmAddress,
    required this.workPurpose,
    required this.bookingDate,
    required this.timeSlot,
    required this.durationDays,
    required this.includeOperator,
    required this.totalAmount,
    required this.paymentMethod,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'bookingId': bookingId,
      'machineId': machineId,
      'machineName': machineName,
      'categoryId': categoryId,
      'brand': brand,
      'imageUrl': imageUrl,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'farmAddress': farmAddress,
      'workPurpose': workPurpose,
      'bookingDate': bookingDate.toIso8601String(),
      'timeSlot': timeSlot,
      'durationDays': durationDays,
      'includeOperator': includeOperator,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MachineryBooking.fromMap(Map<String, dynamic> map) {
    return MachineryBooking(
      bookingId: map['bookingId'] ?? '',
      machineId: map['machineId'] ?? '',
      machineName: map['machineName'] ?? '',
      categoryId: map['categoryId'] ?? '',
      brand: map['brand'],
      imageUrl: map['imageUrl'] ?? '',
      customerName: map['customerName'] ?? '',
      customerPhone: map['customerPhone'] ?? '',
      customerEmail: map['customerEmail'] ?? '',
      farmAddress: map['farmAddress'] ?? '',
      workPurpose: map['workPurpose'] ?? '',
      bookingDate: DateTime.tryParse(map['bookingDate'] ?? '') ?? DateTime.now(),
      timeSlot: map['timeSlot'] ?? '',
      durationDays: (map['durationDays'] as num?)?.toInt() ?? 1,
      includeOperator: map['includeOperator'] ?? false,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['paymentMethod'] ?? 'Cash on Delivery',
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class MachineryBookingService {
  static const String _storageKey = 'krushi_machinery_bookings';

  // EmailJS Credentials
  static const String _serviceId = 'service_b38339x';
  static const String _templateId = 'template_s8h0tgk';
  static const String _userId = 'esDIKQjQ5K05XKr5t';

  static final MachineryBookingService instance = MachineryBookingService._();
  MachineryBookingService._();

  /// Send booking confirmation email via EmailJS
  Future<bool> sendBookingEmail(MachineryBooking booking) async {
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

    final dateFormatted = '${booking.bookingDate.day}/${booking.bookingDate.month}/${booking.bookingDate.year}';
    final operatorText = booking.includeOperator ? 'Included (Certified Driver)' : 'Self-operated';

    final messageBody = '''
Hello ${booking.customerName},

Your machinery booking ${booking.bookingId} has been confirmed successfully!

🚜 Vehicle: ${booking.machineName} (${booking.brand ?? "Krushi Yard Verified"})
📅 Date: $dateFormatted
⏰ Shift / Time: ${booking.timeSlot}
⏳ Duration: ${booking.durationDays} Day(s)
👨‍🌾 Operator: $operatorText
💰 Total Rental: ₹${booking.totalAmount.toInt()}
💳 Payment: ${booking.paymentMethod}
📍 Farm Delivery Location: ${booking.farmAddress}
🌱 Purpose: ${booking.workPurpose}

Our Krushi Yard dispatch team will deliver the vehicle to your farm at the scheduled time.
For assistance, contact Krushi Mithra Yard Support: 1800-425-1555.

Thank you for choosing Krushi Mithra!
''';

    try {
      final response = await http.post(
        url,
        headers: {
          'origin': 'http://localhost',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _userId,
          'template_params': {
            'to_email': booking.customerEmail,
            'email': booking.customerEmail,
            'user_email': booking.customerEmail,
            'recipient': booking.customerEmail,
            'to': booking.customerEmail,
            'user_name': booking.customerName,
            'order_id': booking.bookingId,
            'product_name': '${booking.machineName} (${booking.durationDays}d, ${booking.timeSlot})',
            'quantity': '1 Vehicle ($operatorText)',
            'price': '₹${booking.totalAmount.toInt()}',
            'address': booking.farmAddress,
            'otp_code': 'Booking Confirmed',
            'message': messageBody,
          }
        }),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Machinery Booking Email sent successfully to ${booking.customerEmail}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('⚠️ EmailJS response error: ${response.statusCode} - ${response.body}');
        }
        // Still return true if local booking succeeded so the user is not blocked
        return true;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to send booking email: $e');
      }
      return false;
    }
  }

  /// Save booking to local SharedPreferences
  Future<void> saveBooking(MachineryBooking booking) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingJson = prefs.getStringList(_storageKey) ?? [];
      final updatedList = [json.encode(booking.toMap()), ...existingJson];
      await prefs.setStringList(_storageKey, updatedList);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving machinery booking: $e');
      }
    }
  }

  /// Retrieve all user machinery bookings
  Future<List<MachineryBooking>> getBookings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_storageKey) ?? [];
      return list.map((item) {
        final map = json.decode(item) as Map<String, dynamic>;
        return MachineryBooking.fromMap(map);
      }).toList();
    } catch (_) {
      return [];
    }
  }
}

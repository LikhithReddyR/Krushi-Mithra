import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TranslationService {
  static const String _prefLanguageKey = 'selected_app_language';
  static final ValueNotifier<String> currentLanguage = ValueNotifier<String>('English');

  static List<String> get supportedLanguages => const ['English', 'हिंदी', 'ಕನ್ನಡ'];

  static const Map<String, Map<String, String>> _translations = {
    'English': {
      // Nav & Common
      'home': 'Home', 'weather': 'Weather', 'scan': 'Scan', 'shop': 'Shop', 'profile': 'Profile',
      'language_changed': 'Language changed to', 'search': 'Search app features...', 'loading': 'Loading...',
      'error': 'Error', 'no_results': 'No results found', 'retry': 'Retry', 'cancel': 'Cancel',
      'market_prices': 'Market Prices',
      'marketplace': 'Market Place',
      'markets': 'Markets',
      'seeds': 'Seeds',
      'my_crops': 'My Crops',
      'add_crop': 'Add Planted Crop',
      'crop_name': 'Crop Name',
      'acreage': 'Acreage (Acres)',
      'planting_date': 'Planting Date',
      'no_crops_planted': 'You haven’t added any crops yet.',
      'harvested': 'Harvested',
      'growing': 'Growing',
      'save_crop': 'Save Crop',
      'father_name': 'Father\'s Name',
      
      // AI Prompt Instruction
      'ai_language_instruction': 'Please respond in English.',

      // Soil Moisture Predictor
      'soil_moisture_predictor': 'Soil Moisture Predictor', 'check_soil_condition': 'Check your soil condition instantly',
      'enter_data_moisture': 'Enter data and get quick moisture status with recommendations.',
      'input_data': 'Input Data', 'upload_capture_soil': 'Upload / Capture Soil Image',
      'no_image_selected': 'No image selected yet. Use Upload to add a soil sample image.',
      'enter_location': 'Enter location (e.g., Bengaluru)', 'auto_detect': 'Auto-detect',
      'temperature_c': 'Temperature (°C)', 'humidity_pct': 'Humidity (%)', 'rainfall_mm': 'Rainfall (mm)', 'soil_type': 'Soil Type',
      'checking': 'Checking...', 'check_moisture': 'Check Moisture', 'result': 'Result', 'soil_moisture_level': 'Soil Moisture Level',
      'unknown': 'Unknown', 'no_prediction_yet': 'No prediction yet', 'estimated_moisture': 'Estimated Moisture', 'recommendation': 'Recommendation',
      'use_button_advice': 'Use the button above to compute soil moisture and get simple advice.',
      'tip_accurate_results': 'Tip: For more accurate results, enter current field values and use the soil image preview as reference.',
      'ai_insight': 'AI Visual Analysis',

      // Shop
      'shop_title': 'Pesticide', 'tab_fungicide': 'FUNGICIDE', 'tab_insecticides': 'INSECTICIDES', 'tab_herbicide': 'HERBICIDE', 'tab_bio': 'BIO PESTICIDES', 'you_save': 'You save', 'added_to_cart': 'added to cart', 'likes': 'Likes',

      // Home
      'current_weather': 'Current Weather', 'sunny_clear': 'Sunny, Clear Skies', 'no_rain_alert': 'No rain alert for today', 'moisture': 'MOISTURE', 'healthy_level': 'Healthy Level', 'scan_crop': 'Scan Crop', 'ai_analysis_desc': 'AI analysis for health\nand pests', 'sell_crops': 'Sell Crops', 'hire_machinery': 'Hire Machinery', 'check_prices': 'Check Market Prices', 'govt_schemes': 'Govt Schemes', 'quick_actions': 'Quick Actions',
      
      // Weather
      'weather_title': 'Weather Forecast', 'current_location': 'CURRENT LOCATION', 'humidity': 'HUMIDITY', 'wind': 'WIND', 'rainfall': 'RAINFALL', 'rainfall_warning': 'Rainfall Warning', 'soil_moisture_label': 'SOIL MOISTURE', 'uv_index': 'UV INDEX', 'air_quality': 'AIR QUALITY', 'next_5_days': 'Next 5 Days', 'see_full_report': 'See full report',
      'wind_speed': 'WIND SPEED', 'feels_like': 'Feels like', 'forecast_not_available': 'Forecast not available', 'smart_farming_suggestions': 'SMART FARMING SUGGESTIONS',
      'safe_spraying': 'Safe for Spraying', 'avoid_spraying': 'Avoid Spraying', 'good_planting': 'Good for Planting', 'delay_planting': 'Delay Planting',
      'low': 'LOW', 'moderate': 'MODERATE', 'high': 'HIGH', 'very_high': 'VERY HIGH', 'calm': 'CALM', 'fresh': 'FRESH', 'strong': 'STRONG', 'optimal': 'OPTIMAL',
      
      // Scanner & History
      'point_at_leaf': 'POINT AT THE LEAF TO SCAN', 'ai_scanner': 'AI Scanner', 'analyzing_leaf': 'Analyzing leaf with AI...', 'click_to_scan': 'Click to Scan', 'import_from_gallery': 'Import from Gallery', 'analysis_result': 'Analysis Result', 'close': 'Close',
      'scan_history': 'Scan History', 'no_scans_yet': 'No scans yet. Start scanning your plants!', 'login_to_see_history': 'Please log in to see history.',
      'diagnosis': 'Diagnosis',
      'healthy': 'Healthy',
      'attention_needed': 'Attention Needed',
      'identified_condition': 'IDENTIFIED CONDITION',
      'top_predicted_candidates': 'TOP PREDICTED CANDIDATES',
      'symptoms_and_cause': 'Symptoms & Cause',
      'cause_label': 'Cause:',
      'organic_treatment': '🌱 Organic Treatment',
      'chemical_treatment': '🧪 Chemical Treatment',
      'prevention_management': '🛡️ Prevention & Management',
      'scan_another_crop': 'Scan Another Crop',
      'scan_with_camera': 'Scan Leaf with Camera',
      'upload_from_gallery': 'Upload from Gallery',
      'good_lighting': 'Good lighting',
      'clear_focus': 'Clear focus',
      'crop_to_diagnose': 'Crop to Diagnose',
      'mode_offline_active': 'Mode: 100% Offline (PlantAi ResNet-18)',
      'mode_cloud_tap': 'Mode: Auto Cloud (Tap for Offline Mode)',
      'engine_offline_badge': 'PlantAi ResNet-18 (100% On-Device Offline)',
      'engine_cloud_badge': 'PlantAi Cloud Vision Engine',
      'align_leaf_hint': 'Align plant leaf within frame to detect conditions',

      // Notifications
      'notifications': 'Notifications', 'no_notifications': 'No notifications yet', 'login_to_see_notifications': 'Please log in to view notifications', 'just_now': 'Just now', 'days_ago': 'days ago', 'hours_ago': 'hours ago', 'mins_ago': 'mins ago',

      // Profile
      'total_sales': 'Total Sales', 'major_crops': 'Major Crops', 'save_profile': 'Save Profile', 'edit_profile': 'Edit Profile', 'recent_sales': 'Recent Sales', 'view_all': 'View All', 'completed': 'COMPLETED', 'rental_history': 'Rental History', 'log_out': 'Log Out',
      'select_profile_picture': 'Select Profile Picture', 'full_name': 'Full Name', 'location': 'Location', 'e.g._wheat_rice': 'e.g. Wheat, Rice', 'profile_updated_successfully': 'Profile updated successfully!',
      'change_language': 'Change Language',

      // Shop
      'browse_categories': 'Browse Categories', 'machinery_booking': 'Machinery Booking', 'tools_booking': 'Tools Booking', 'seeds_booking': 'Seeds Booking', 'pesticides_booking': 'Pesticides Booking',

      // Rent / Sell
      'available_now': 'AVAILABLE NOW', 'professional_machinery': 'Professional Grade Machinery', 'all_equipment': 'All Equipment', 'tillage': 'Tillage', 'per_hour': '/HOUR', 'book_now': 'Book Now', 'call_owner': 'Call Owner', 'booking_coming_soon': 'Booking flow coming soon!',
      'mandi_prices_title': 'Mandi Prices &\nMarketplace', 'mandi_prices_subtitle': 'Find the best rates for your harvest across\nregional markets.', 'nearby': 'Nearby', 'best_price': 'Best Price', 'verified': 'VERIFIED', 'per_quintal': 'PER QUINTAL', 'sell': 'Sell', 'market_analysis': 'Market Analysis', 'more_filters': 'More',
      'search_crops_hint': 'Search crops (e.g., Wheat, Rice)...', 'post_your_crop': 'Post Your Crop', 'market_analysis_desc': 'Wheat prices have increased by 4% in the last 7 days. This might be the best time to list your stock.',
      'post_crop_coming_soon': 'Post crop flow coming soon!', 'sell_flow_coming_soon': 'Sell flow coming soon!', 'call_feature_coming_soon': 'Call feature coming soon!',

      // Booking Specific
      'book': 'Book', 'booking': 'Booking', 'your_details': 'Your Details', 'mobile_number': 'Mobile Number', 'farm_address': 'Farm Address',
      'hours_required': 'Number of Hours Required', 'booking_date': 'Booking Date', 'tap_select_date': 'Tap to select date',
      'submit_booking': 'Submit Booking', 'booking_confirmed': 'Booking Confirmed!', 'machine_booked_success': 'Machinery booked successfully.\nIt will reach your farm soon.',
      'machine': 'Machine', 'name': 'Name', 'date': 'Date', 'sms_sent': 'SMS Sent: "Your machinery booking is confirmed and is on the way."', 'back_to_shop': 'Back to Shop',
      'enter_name': 'Enter your name', 'enter_valid_mobile': 'Enter valid mobile number', 'enter_address': 'Enter your address', 'enter_hours': 'Enter hours needed',

      // Cart, Checkout & Orders
      'my_cart': 'My Cart', 'cart_empty': 'Your cart is empty', 'total': 'Total', 'checkout': 'Checkout',
      'delivery_information': 'Delivery Information', 'email_address': 'Email Address', 'full_delivery_address': 'Full Delivery Address',
      'payment_method': 'Payment Method', 'cash_on_delivery': 'Cash on Delivery', 'credit_debit_card': 'Credit/Debit Card',
      'total_amount': 'Total Amount:', 'place_order': 'Place Order', 'order_successful': 'Order Successful!',
      'order_success_msg': 'Your order has been placed successfully and will be delivered soon.', 'cart_is_empty': 'Your cart is empty.',
      'error_placing_order': 'Error placing order:', 'my_orders': 'My Orders', 'login_to_view_orders': 'Please log in to view your orders.',

      // Machinery Categories
      'tractors': 'Tractors',
      'telescopic-boom-lift': 'Telescopic Boom Lift',
      'road-rollers': 'Road Rollers',
      'backhoe-loaders': 'Backhoe Loaders',
      'excavators': 'Excavators',
      'mini-excavators': 'Mini Excavators',
      'concrete-transit-mixers': 'Concrete Transit Mixers',
      'tipper': 'Tipper',

      // Machinery Rentals Common & Browsing
      'rental_machinery': 'Rental Machinery',
      'machinery_for_rent': 'Machinery for Rent',
      'in_location': 'in',
      'all_categories': 'All Categories',
      'machinery_categories': 'Machinery Categories',
      'available_for_rent': 'Available for Rent',
      'available_count': 'Available',
      'models_available': 'Models Available',
      'from_price': 'From ',
      'per_day_unit': ' / day',
      'per_wk_unit': '/wk',
      'per_mo_unit': '/mo',
      'view_action': 'View',
      'search_machinery_hint': 'Search tractors, rollers, boom lifts...',
      'no_machinery_found': 'No machinery found matching your search',
      'no_machinery_in_category': 'No machinery available in this category',
      'select_rental_location': 'Select Rental Location',
      'select_machinery_location': 'Select Machinery Location',
      'select_location_desc': 'Browse equipment available for immediate dispatch near you',
      'use_current_location': 'Use Current Location',
      'gps_auto_detection': 'GPS auto-detection',
      'location_updated_to': 'Location updated to',
      'for_rent_in': 'for rent in',

      // Machinery Scheduling Sheet
      'step_1_of_2': 'STEP 1 OF 2',
      'rental_schedule_duration': 'Rental Schedule & Duration',
      'work_start_date': 'Work Start Date',
      'custom_date': 'Custom Date',
      'tomorrow': 'Tomorrow',
      'next_day': 'Next Day',
      'in_2_days': 'In 2 Days',
      'preferred': 'Preferred',
      'in_3_days': 'In 3 Days',
      'weekend': 'Weekend',
      'selected_date_prefix': 'Selected:',
      'operational_work_shift': 'Operational Work Shift',
      'custom_time': 'Custom Time',
      'full_day_shift_title': 'Full Day Shift (7:00 AM – 6:00 PM)',
      'full_day_shift_desc': 'Full 11-hour working window • Recommended for field ploughing',
      'morning_shift_title': 'Morning Shift (7:00 AM – 12:00 PM)',
      'morning_shift_desc': '5-hour early window • Best for hot summer season & spraying',
      'afternoon_shift_title': 'Afternoon Shift (1:00 PM – 6:00 PM)',
      'afternoon_shift_desc': '5-hour afternoon window • Best for post-harvest loading',
      'driver_dispatch_custom_desc': 'Driver will dispatch to farm at your specified time',
      'rental_duration_days': 'Rental Duration (Days)',
      'day_singular': 'Day',
      'days_plural': 'Days',
      'days_required_suffix': 'Required',
      'monthly_discount_msg': 'Monthly package applied (Save 35%)',
      'weekly_discount_msg': 'Weekly discount applied (Save 20%)',
      'standard_rate_msg': 'Standard daily rate',
      'include_certified_driver': 'Include Certified Driver',
      'driver_rate_chip': '+₹500/day',
      'driver_explanation': 'Experienced tractor operator handles field work and machine maintenance',
      'estimated_rental': 'ESTIMATED RENTAL',
      'with_operator': 'With Operator',
      'machine_only': 'Machine Only',
      'farmer_details_action': 'Farmer Details',
      'yard_label': 'Yard:',

      // Machinery Booking Details Screen
      'farm_dispatch_booking': 'Farm Dispatch & Booking',
      'step_2_of_2': 'Step 2 of 2 • Email Confirmation',
      'yard_verified': 'Yard Verified',
      'farmer_identity_contact': 'Farmer Identity & Contact',
      'farmer_contact_desc': 'Machine will be dispatched and handed over to this contact',
      'farmer_full_name': 'Farmer Full Name',
      'farmer_name_hint': 'e.g. Ramesh Gowda',
      'enter_full_name_error': 'Please enter your full name',
      'mobile_phone_number': 'Mobile Phone Number',
      'enter_10_digit_phone': 'Enter 10-digit mobile number',
      'phone_helper': 'Driver will call this number before entering your village.',
      'email_for_receipt': 'Email Address (For Booking Receipt)',
      'email_helper': 'A detailed confirmation receipt will be emailed immediately.',
      'enter_email_error': 'Please enter an email address for receipt',
      'enter_valid_email_error': 'Please enter a valid email address',
      'farm_location_approach': 'Farm Land Location & Approach Road',
      'farm_location_desc': 'Driver will transport the equipment to this exact location',
      'farm_delivery_address': 'Farm Delivery Address / Survey No.',
      'farm_address_hint': 'e.g. Survey No. 42, Bidadi Hobli, Ramanagara',
      'enter_farm_address_error': 'Please enter your farm delivery address',
      'nearest_landmark': 'Nearest Rural Landmark / Checkpost',
      'landmark_hint': 'e.g. Near Milk Dairy / Borewell / Gram Panchayat',
      'approach_road_accessibility': 'Approach Road Accessibility',
      'wide_paved_road': 'Wide Paved Road',
      'narrow_mud_path': 'Narrow Mud Path',
      'nature_of_field_work': 'Nature of Field Work',
      'work_ploughing': 'Ploughing & Tilling',
      'work_rotavator': 'Rotavator Work',
      'work_canal': 'Canal & Pond Digging',
      'work_levelling': 'Land Levelling',
      'work_haulage': 'Crop Haulage',
      'transparent_fare_breakdown': 'Transparent Fare Breakdown',
      'zero_hidden_fees_desc': 'Official Krishi Yard rates with zero hidden broker fees',
      'base_machinery_rental': 'Base Machinery Rental',
      'yard_certified_operator': 'Yard Certified Operator',
      'self_operated': 'Self-Operated (₹0)',
      'fuel_policy': 'Fuel Policy',
      'full_tank_return': 'Full Tank (Return Same)',
      'security_deposit': 'Security Deposit',
      'no_advance_lock': '₹0 (No Advance Lock)',
      'total_payable_amount': 'Total Payable Amount',
      'includes_gst': 'Includes GST & Yard Maintenance',
      'payment_method_title': 'Payment Method',
      'payment_method_desc': 'Choose how you prefer to settle the rental charge',
      'pay_after_work': 'Pay After Work Done (Cash on Delivery)',
      'pay_after_work_desc': 'Inspect vehicle on your farm before handing cash/UPI to driver',
      'online_upi': 'Online Advance / UPI',
      'online_upi_desc': 'Driver will display yard QR code upon machine arrival',
      'total_payable': 'TOTAL PAYABLE',
      'pay_after_work_short': 'Pay After Work',
      'upi_on_delivery': 'UPI on Delivery',
      'confirm_send_email': 'Confirm & Send Email',
      'sending_email': 'Sending Email...',
      'booking_confirmed_title': 'Booking Confirmed!',
      'receipt_dispatched_to': 'A confirmation receipt was dispatched to',
      'equipment_label': 'Equipment',
      'dispatch_date': 'Dispatch Date',
      'work_shift': 'Work Shift',
      'operator_label': 'Operator',
      'certified_driver_included': 'Certified Driver Included',
      'self_operated_included': 'Self-Operated',
      'back_to_yard': 'Back to Machinery Yard',
      'token_label': 'TOKEN:',

      // General UI & Features
      'reminders': 'Reminders',
      'locate_farm': 'Locate Farm',
      'watch_videos': 'Watch Videos',
      'swipe_to_explore': 'Swipe to explore',
      'farm_tip': 'Farm Tip: ',
      'farm_tip_desc': 'Early morning spraying minimizes pesticide drift and avoids crop heat stress.',
      'ask_raitha_bandhu': 'Ask Raitha Bandhu AI',
      'predict': 'Predict',
      'saved_rates': 'Saved Rates',
      'livestock': 'Livestock',
      'karnataka_hub': 'Karnataka Hub',
      'sell_crop': 'Sell Crop',
      'today': 'Today',
      'my_farm': 'My Farm',
      'namaste': 'Namaste',
      'my_profile': 'My Profile',
      'farmer_quote': 'Farmer today, for a better tomorrow 🌱',
      'farm_size': 'Farm Size',
      'dark_mode': 'Dark Mode',
      'settings_and_activity': 'Settings & Activity',
      'locate_my_farm': 'Locate My Farm',
      'select_language': 'Select Language',
      'choose_language_title': 'Choose Your Language',
      'choose_language_desc': 'Select a language to use throughout the app.',
      'continue_btn': 'Continue',
      'voice_input': 'Voice Input',
      'listening': 'Listening',
      'tap_to_speak': 'Tap to speak',
      'ask_farm_questions': 'Ask farm-related questions...',
      'fertilizers': 'Fertilizers',
      'pesticides': 'Pesticides',
      'machinery_rental': 'Machinery Rental',
      'krushi_angadi': 'Krushi Angadi',
      'product_title': 'Product Details',
      'add_to_cart': 'Add to Cart',
      'brand_label': 'Brand',
      'category_label': 'Category',
      'suitable_for_label': 'Suitable For',
      'quantity_label': 'Quantity',
      'all_crops': 'All crops',
      'off_tag': 'OFF',
    },
    'हिंदी': {
      'home': 'होम', 'weather': 'मौसम', 'scan': 'स्कैन', 'shop': 'दुकान', 'profile': 'प्रोफ़ाइल',
      'language_changed': 'भाषा बदल कर हो गई है', 'search': 'ऐप सुविधाएं खोजें...', 'loading': 'लोड हो रहा है...',
      'error': 'त्रुटि', 'no_results': 'कोई परिणाम नहीं मिला', 'retry': 'पुनः प्रयास करें', 'cancel': 'रद्द करें',
      'seeds': 'बीज',

      'ai_language_instruction': 'कृपया हिंदी में उत्तर दें।',

      'soil_moisture_predictor': 'मिट्टी की नमी भविष्यवक्ता', 'check_soil_condition': 'अपनी मिट्टी की स्थिति तुरंत जांचें',
      'enter_data_moisture': 'डेटा दर्ज करें और सुझावों के साथ त्वरित नमी स्थिति प्राप्त करें।',
      'input_data': 'इनपुट डेटा', 'upload_capture_soil': 'मिट्टी की छवि अपलोड/कैप्चर करें',
      'no_image_selected': 'अभी तक कोई छवि नहीं चुनी गई है। अपलोड का उपयोग करें।',
      'enter_location': 'स्थान दर्ज करें (उदा. बेंगलुरु)', 'auto_detect': 'स्वतः-पता लगाएं',
      'temperature_c': 'तापमान (°C)', 'humidity_pct': 'नमी (%)', 'rainfall_mm': 'वर्षा (मिमी)', 'soil_type': 'मिट्टी का प्रकार',
      'checking': 'जांच कर रहा है...', 'check_moisture': 'नमी जांचें', 'result': 'परिणाम', 'soil_moisture_level': 'मिट्टी की नमी का स्तर',
      'unknown': 'अज्ञात', 'no_prediction_yet': 'अभी कोई भविष्यवाणी नहीं', 'estimated_moisture': 'अनुमानित नमी', 'recommendation': 'सिफारिश',
      'use_button_advice': 'मिट्टी की नमी की गणना और सरल सलाह के लिए ऊपर दिए गए बटन का उपयोग करें।',
      'tip_accurate_results': 'सुझाव: अधिक सटीक परिणामों के लिए, वर्तमान फ़ील्ड मान दर्ज करें।',
      'ai_insight': 'एआई दृश्य विश्लेषण',

      'shop_title': 'कीटनाशक', 'tab_fungicide': 'कवकनाशी', 'tab_insecticides': 'कीटनाशकों', 'tab_herbicide': 'शाकनाशी', 'tab_bio': 'जैव कीटनाशक', 'you_save': 'आपकी बचत', 'added_to_cart': 'कार्ट में जोड़ा गया', 'likes': 'पसंद',
      
      'current_weather': 'वर्तमान मौसम', 'sunny_clear': 'साफ और धूप', 'no_rain_alert': 'आज बारिश की कोई चेतावनी नहीं', 'moisture': 'नमी', 'healthy_level': 'स्वस्थ स्तर', 'scan_crop': 'फसल स्कैन करें', 'ai_analysis_desc': 'स्वास्थ्य और कीटों का एआई विश्लेषण', 'sell_crops': 'फसलें बेचें', 'hire_machinery': 'मशीनरी किराए पर लें', 'check_prices': 'बाजार भाव जांचें', 'govt_schemes': 'सरकारी योजनाएं', 'quick_actions': 'त्वरित कार्रवाई',
      
      'weather_title': 'मौसम पूर्वानुमान', 'current_location': 'वर्तमान स्थान', 'humidity': 'नमी', 'wind': 'हवा', 'rainfall': 'वर्षा', 'rainfall_warning': 'वर्षा की चेतावनी', 'soil_moisture_label': 'मिट्टी की नमी', 'uv_index': 'यूवी सूचकांक', 'air_quality': 'वायु गुणवत्ता', 'next_5_days': 'अगले 5 दिन', 'see_full_report': 'पूरी रिपोर्ट देखें',
      'wind_speed': 'हवा की गति', 'feels_like': 'महसूस होता है', 'forecast_not_available': 'पूर्वानुमान उपलब्ध नहीं है', 'smart_farming_suggestions': 'स्मार्ट खेती सुझाव',
      'safe_spraying': 'छिड़काव के लिए सुरक्षित', 'avoid_spraying': 'छिड़काव से बचें', 'good_planting': 'बुवाई के लिए अच्छा', 'delay_planting': 'बुवाई में देरी करें',
      'low': 'कम', 'moderate': 'मध्यम', 'high': 'उच्च', 'very_high': 'बहुत उच्च', 'calm': 'शांत', 'fresh': 'ताज़ा', 'strong': 'तेज़', 'optimal': 'इष्टतम',
      
      'point_at_leaf': 'स्कैन करने के लिए पत्ती की ओर इशारा करें', 'ai_scanner': 'एआई स्कैनर', 'analyzing_leaf': 'एआई पत्ती का विश्लेषण कर रहा है...', 'click_to_scan': 'स्कैन करने के लिए क्लिक करें', 'import_from_gallery': 'गैलरी से आयात करें', 'analysis_result': 'विश्लेषण परिणाम', 'close': 'बंद करें',
      'scan_history': 'स्कैन इतिहास', 'no_scans_yet': 'अभी कोई स्कैन नहीं है। अपने पौधों को स्कैन करना शुरू करें!', 'login_to_see_history': 'इतिहास देखने के लिए कृपया लॉग इन करें।',
      'diagnosis': 'निदान',
      'healthy': 'स्वस्थ',
      'attention_needed': 'ध्यान देने की आवश्यकता',
      'identified_condition': 'पहचानी गई स्थिति',
      'top_predicted_candidates': 'शीर्ष संभावित उम्मीदवार',
      'symptoms_and_cause': 'लक्षण एवं कारण',
      'cause_label': 'कारण:',
      'organic_treatment': '🌱 जैविक उपचार',
      'chemical_treatment': '🧪 रासायनिक उपचार',
      'prevention_management': '🛡️ रोकथाम एवं प्रबंधन',
      'scan_another_crop': 'अन्य फसल स्कैन करें',
      'scan_with_camera': 'कैमरे से पत्ती स्कैन करें',
      'upload_from_gallery': 'गैलरी से अपलोड करें',
      'good_lighting': 'अच्छा प्रकाश',
      'clear_focus': 'स्पष्ट फोकस',
      'crop_to_diagnose': 'निदान हेतु फसल',
      'mode_offline_active': 'मोड: 100% ऑफ़लाइन (PlantAi ResNet-18)',
      'mode_cloud_tap': 'मोड: ऑटो क्लाउड (ऑफ़लाइन के लिए टैप करें)',
      'engine_offline_badge': 'PlantAi ResNet-18 (100% डिवाइस पर ऑफ़लाइन)',
      'engine_cloud_badge': 'PlantAi क्लाउड विज़न इंजन',
      'align_leaf_hint': 'रोग की पहचान के लिए पत्ती को फ्रेम में रखें',

      'notifications': 'सूचनाएं', 'no_notifications': 'अभी कोई सूचना नहीं है', 'login_to_see_notifications': 'सूचनाएं देखने के लिए कृपया लॉग इन करें', 'just_now': 'अभी-अभी', 'days_ago': 'दिन पहले', 'hours_ago': 'घंटे पहले', 'mins_ago': 'मिनट पहले',

      'total_sales': 'कुल बिक्री', 'major_crops': 'प्रमुख फसलें', 'save_profile': 'प्रोफ़ाइल सहेजें', 'edit_profile': 'प्रोफ़ाइल संपादित करें', 'recent_sales': 'हाल की बिक्री', 'view_all': 'सभी देखें', 'completed': 'पूर्ण', 'rental_history': 'किराये का इतिहास', 'log_out': 'लॉग आउट',
      'select_profile_picture': 'प्रोफ़ाइल चित्र चुनें', 'full_name': 'पूरा नाम', 'location': 'स्थान', 'e.g._wheat_rice': 'उदा. गेहूं, चावल', 'profile_updated_successfully': 'प्रोफ़ाइल सफलतापूर्वक अद्यतन की गई!',
      'change_language': 'भाषा बदलें',

      'browse_categories': 'श्रेणियाँ ब्राउज़ करें', 'machinery_booking': 'मशीनरी बुकिंग', 'tools_booking': 'उपकरण बुकिंग', 'seeds_booking': 'बीज बुकिंग', 'pesticides_booking': 'कीटनाशक बुकिंग',

      'available_now': 'अब उपलब्ध', 'professional_machinery': 'पेशेवर मशीनरी', 'all_equipment': 'सभी उपकरण', 'tillage': 'जुताई', 'per_hour': '/घंटा', 'book_now': 'अभी बुक करें', 'call_owner': 'मालिक को कॉल करें', 'booking_coming_soon': 'बुकिंग प्रवाह जल्द ही आ रहा है!',
      'mandi_prices_title': 'मंडी भाव और बाज़ार', 'mandi_prices_subtitle': 'क्षेत्रीय बाजारों में अपनी फसल के लिए सर्वोत्तम दरें खोजें।', 'nearby': 'आस-पास', 'best_price': 'सर्वोत्तम मूल्य', 'verified': 'सत्यापित', 'per_quintal': 'प्रति क्विंटल', 'sell': 'बेचें', 'market_analysis': 'बाज़ार विश्लेषण', 'more_filters': 'अधिक',
      'search_crops_hint': 'फसलें खोजें (उदा., गेहूं, चावल)...', 'post_your_crop': 'अपनी फसल पोस्ट करें', 'market_analysis_desc': 'गेहूं की कीमतों में पिछले 7 दिनों में 4% की वृद्धि हुई है। अपना स्टॉक सूचीबद्ध करने का यह सबसे अच्छा समय हो सकता है।',
      'post_crop_coming_soon': 'फसल पोस्ट करने का विकल्प जल्द ही आ रहा है!', 'sell_flow_coming_soon': 'बिक्री प्रक्रिया जल्द ही आ रही है!', 'call_feature_coming_soon': 'कॉल सुविधा जल्द ही आ रही है!',

      'book': 'बुक करें', 'booking': 'बुकिंग', 'your_details': 'आपका विवरण', 'mobile_number': 'मोबाइल नंबर', 'farm_address': 'खेत का पता',
      'hours_required': 'आवश्यक घंटों की संख्या', 'booking_date': 'बुकिंग की तिथि', 'tap_select_date': 'तिथि चुनने के लिए टैप करें',
      'submit_booking': 'बुकिंग जमा करें', 'booking_confirmed': 'बुकिंग की पुष्टि!', 'machine_booked_success': 'मशीनरी सफलतापूर्वक बुक की गई।\nयह जल्द ही आपके खेत तक पहुंच जाएगी।',
      'machine': 'मशीन', 'name': 'नाम', 'date': 'तारीख', 'sms_sent': 'एसएमएस भेजा गया: "आपकी मशीनरी बुकिंग की पुष्टि हो गई है।"', 'back_to_shop': 'वापस दुकान पर जाएं',
      'enter_name': 'अपना नाम दर्ज करें', 'enter_valid_mobile': 'वैध मोबाइल नंबर दर्ज करें', 'enter_address': 'अपना पता दर्ज करें', 'enter_hours': 'आवश्यक घंटे दर्ज करें',

      'my_cart': 'मेरा कार्ट', 'cart_empty': 'आपका कार्ट खाली है', 'total': 'कुल', 'checkout': 'चेकआउट',
      'delivery_information': 'वितरण जानकारी', 'email_address': 'ईमेल पता', 'full_delivery_address': 'पूरा वितरण पता',
      'payment_method': 'भुगतान विधि', 'cash_on_delivery': 'कैश ऑन डिलीवरी', 'credit_debit_card': 'क्रेडिट/डेबिट कार्ड',
      'total_amount': 'कुल राशि:', 'place_order': 'ऑर्डर दें', 'order_successful': 'ऑर्डर सफल!',
      'order_success_msg': 'आपका ऑर्डर सफलतापूर्वक दे दिया गया है और जल्द ही वितरित किया जाएगा।', 'cart_is_empty': 'आपका कार्ट खाली है।',
      'error_placing_order': 'ऑर्डर देने में त्रुटि:', 'my_orders': 'मेरे ऑर्डर', 'login_to_view_orders': 'अपने ऑर्डर देखने के लिए कृपया लॉग इन करें।',
      'my_crops': 'मेरी फसलें',
      'add_crop': 'लगाई गई फसल जोड़ें',
      'crop_name': 'फसल का नाम',
      'acreage': 'रकबा (एकड़)',
      'planting_date': 'बुवाई की तारीख',
      'no_crops_planted': 'आपने अभी तक कोई फसल नहीं जोड़ी है।',
      'harvested': 'काट ली गई',
      'growing': 'बढ़ रही है',
      'save_crop': 'फसल सहेजें',
      'father_name': 'पिता का नाम',
      'no_orders_found': 'कोई ऑर्डर नहीं मिला।', 'order_hash': 'ऑर्डर #', 'status': 'स्थिति:', 'items': 'आइटम:',

      // Machinery Categories
      'tractors': 'ट्रैक्टर',
      'telescopic-boom-lift': 'टेलीस्कोपिक बूम लिफ्ट',
      'road-rollers': 'रोड रोलर्स',
      'backhoe-loaders': 'बैकहो लोडर (JCB)',
      'excavators': 'उत्खनक (एक्सावेटर)',
      'mini-excavators': 'मिनी एक्सावेटर',
      'concrete-transit-mixers': 'कंक्रीट ट्रांजिट मिक्सर',
      'tipper': 'टिप्पर',

      // Machinery Rentals Common & Browsing
      'rental_machinery': 'किराये की मशीनरी',
      'machinery_for_rent': 'किराये की मशीनरी',
      'in_location': 'में',
      'all_categories': 'सभी श्रेणियां',
      'machinery_categories': 'मशीनरी श्रेणियां',
      'available_for_rent': 'किराये के लिए उपलब्ध',
      'available_count': 'उपलब्ध',
      'models_available': 'मॉडल उपलब्ध',
      'from_price': 'से ',
      'per_day_unit': ' / दिन',
      'per_wk_unit': '/सप्ताह',
      'per_mo_unit': '/महीना',
      'view_action': 'देखें',
      'search_machinery_hint': 'ट्रैक्टर, रोलर्स, बूम लिफ्ट खोजें...',
      'no_machinery_found': 'आपकी खोज से मेल खाने वाली कोई मशीनरी नहीं मिली',
      'no_machinery_in_category': 'इस श्रेणी में कोई मशीनरी उपलब्ध नहीं है',
      'select_rental_location': 'किराये का स्थान चुनें',
      'select_machinery_location': 'मशीनरी स्थान चुनें',
      'select_location_desc': 'अपने नजदीकी तत्काल प्रेषण के लिए उपलब्ध उपकरण देखें',
      'use_current_location': 'वर्तमान स्थान का उपयोग करें',
      'gps_auto_detection': 'जीपीएस स्वतः-पता',
      'location_updated_to': 'स्थान अपडेट किया गया:',
      'for_rent_in': 'किराये पर',

      // Machinery Scheduling Sheet
      'step_1_of_2': 'चरण 1 / 2',
      'rental_schedule_duration': 'किराया अनुसूची और अवधि',
      'work_start_date': 'काम शुरू करने की तारीख',
      'custom_date': 'कस्टम तारीख',
      'tomorrow': 'कल',
      'next_day': 'अगले दिन',
      'in_2_days': '2 दिनों में',
      'preferred': 'पसंदीदा',
      'in_3_days': '3 दिनों में',
      'weekend': 'सप्ताहांत',
      'selected_date_prefix': 'चयनित:',
      'operational_work_shift': 'कार्य पाली (शिफ्ट)',
      'custom_time': 'कस्टम समय',
      'full_day_shift_title': 'पूरा दिन (सुबह 7:00 – शाम 6:00)',
      'full_day_shift_desc': 'पूरे 11 घंटे की कार्य अवधि • खेत की जुताई के लिए अनुशंसित',
      'morning_shift_title': 'सुबह की पाली (सुबह 7:00 – दोपहर 12:00)',
      'morning_shift_desc': '5 घंटे की सुबह की अवधि • गर्मियों और छिड़काव के लिए सर्वोत्तम',
      'afternoon_shift_title': 'दोपहर की पाली (दोपहर 1:00 – शाम 6:00)',
      'afternoon_shift_desc': '5 घंटे की दोपहर की अवधि • कटाई के बाद लोडिंग के लिए सर्वोत्तम',
      'driver_dispatch_custom_desc': 'ड्राइवर आपके निर्दिष्ट समय पर खेत पर पहुंचेगा',
      'rental_duration_days': 'किराये की अवधि (दिन)',
      'day_singular': 'दिन',
      'days_plural': 'दिन',
      'days_required_suffix': 'आवश्यक',
      'monthly_discount_msg': 'मासिक पैकेज लागू (35% की बचत)',
      'weekly_discount_msg': 'साप्ताहिक छूट लागू (20% की बचत)',
      'standard_rate_msg': 'मानक दैनिक दर',
      'include_certified_driver': 'प्रमाणित ड्राइवर शामिल करें',
      'driver_rate_chip': '+₹500/दिन',
      'driver_explanation': 'अनुभवी ऑपरेटर खेत का काम और मशीन रखरखाव संभालता है',
      'estimated_rental': 'अनुमानित किराया',
      'with_operator': 'ऑपरेटर के साथ',
      'machine_only': 'केवल मशीन',
      'farmer_details_action': 'किसान का विवरण',
      'yard_label': 'यार्ड:',

      // Machinery Booking Details Screen
      'farm_dispatch_booking': 'खेत प्रेषण और बुकिंग',
      'step_2_of_2': 'चरण 2 / 2 • ईमेल पुष्टि',
      'yard_verified': 'यार्ड सत्यापित',
      'farmer_identity_contact': 'किसान की पहचान और संपर्क',
      'farmer_contact_desc': 'मशीन इस संपर्क को भेजी और सौंपी जाएगी',
      'farmer_full_name': 'किसान का पूरा नाम',
      'farmer_name_hint': 'उदा. रमेश गौड़ा',
      'enter_full_name_error': 'कृपया अपना पूरा नाम दर्ज करें',
      'mobile_phone_number': 'मोबाइल फोन नंबर',
      'enter_10_digit_phone': '10 अंकों का मोबाइल नंबर दर्ज करें',
      'phone_helper': 'ड्राइवर आपके गांव में प्रवेश करने से पहले इस नंबर पर कॉल करेगा।',
      'email_for_receipt': 'ईमेल पता (बुकिंग रसीद के लिए)',
      'email_helper': 'एक विस्तृत पुष्टि रसीद तुरंत ईमेल की जाएगी।',
      'enter_email_error': 'कृपया रसीद के लिए एक ईमेल पता दर्ज करें',
      'enter_valid_email_error': 'कृपया एक मान्य ईमेल पता दर्ज करें',
      'farm_location_approach': 'खेत का स्थान और पहुंच मार्ग',
      'farm_location_desc': 'ड्राइवर उपकरण को इसी सटीक स्थान पर पहुंचाएगा',
      'farm_delivery_address': 'खेत का पता / सर्वे नंबर',
      'farm_address_hint': 'उदा. सर्वे नं. 42, बिदादी होबली, रामनगर',
      'enter_farm_address_error': 'कृपया अपने खेत का पता दर्ज करें',
      'nearest_landmark': 'निकटतम ग्रामीण लैंडमार्क / चेकपोस्ट',
      'landmark_hint': 'उदा. दुग्ध डेयरी / बोरवेल / ग्राम पंचायत के पास',
      'approach_road_accessibility': 'पहुंच मार्ग की सुगमता',
      'wide_paved_road': 'चौड़ी पक्की सड़क',
      'narrow_mud_path': 'सकरा कच्चा रास्ता',
      'nature_of_field_work': 'खेत के काम का प्रकार',
      'work_ploughing': 'जुताई और मिट्टी की तैयारी',
      'work_rotavator': 'रोटावेटर का काम',
      'work_canal': 'नहर और तालाब की खुदाई',
      'work_levelling': 'भूमि समतलीकरण',
      'work_haulage': 'फसल ढुलाई',
      'transparent_fare_breakdown': 'पारदर्शी किराया विवरण',
      'zero_hidden_fees_desc': 'बिना किसी छुपे दलाल शुल्क के आधिकारिक कृषि यार्ड दरें',
      'base_machinery_rental': 'मूल मशीनरी किराया',
      'yard_certified_operator': 'यार्ड प्रमाणित ऑपरेटर',
      'self_operated': 'स्वयं संचालित (₹0)',
      'fuel_policy': 'ईंधन नीति',
      'full_tank_return': 'फुल टैंक (समान लौटाएं)',
      'security_deposit': 'सुरक्षा जमा',
      'no_advance_lock': '₹0 (कोई अग्रिम नहीं)',
      'total_payable_amount': 'कुल देय राशि',
      'includes_gst': 'जीएसटी और यार्ड रखरखाव शामिल है',
      'payment_method_title': 'भुगतान का तरीका',
      'payment_method_desc': 'चुनें कि आप किराया शुल्क कैसे देना चाहते हैं',
      'pay_after_work': 'काम पूरा होने के बाद भुगतान करें (कैश ऑन डिलीवरी)',
      'pay_after_work_desc': 'ड्राइवर को नकद/यूपीआई देने से पहले अपने खेत पर वाहन का निरीक्षण करें',
      'online_upi': 'ऑनलाइन अग्रिम / यूपीआई',
      'online_upi_desc': 'मशीन आने पर ड्राइवर यार्ड क्यूआर कोड दिखाएगा',
      'total_payable': 'कुल देय',
      'pay_after_work_short': 'काम के बाद भुगतान',
      'upi_on_delivery': 'डिलीवरी पर यूपीआई',
      'confirm_send_email': 'पुष्टि करें और ईमेल भेजें',
      'sending_email': 'ईमेल भेजा जा रहा है...',
      'booking_confirmed_title': 'बुकिंग की पुष्टि हो गई!',
      'receipt_dispatched_to': 'पुष्टि रसीद भेजी गई:',
      'equipment_label': 'उपकरण',
      'dispatch_date': 'प्रेषण तिथि',
      'work_shift': 'कार्य पाली',
      'operator_label': 'ऑपरेटर',
      'certified_driver_included': 'प्रमाणित ड्राइवर शामिल',
      'self_operated_included': 'स्वयं संचालित',
      'back_to_yard': 'वापस मशीनरी यार्ड',
      'token_label': 'टोकन:',

      // General UI & Features
      'reminders': 'अनुस्मारक',
      'locate_farm': 'खेत खोजें',
      'watch_videos': 'वीडियो देखें',
      'swipe_to_explore': 'देखने के लिए स्वाइप करें',
      'farm_tip': 'कृषि सलाह: ',
      'farm_tip_desc': 'सुबह जल्दी छिड़काव करने से कीटनाशक का बहाव कम होता है और फसल को तनाव से बचाया जा सकता है।',
      'ask_raitha_bandhu': 'रायथ बंधु AI से पूछें',
      'predict': 'अनुमान',
      'saved_rates': 'सहेजे गए भाव',
      'livestock': 'पशुधन',
      'karnataka_hub': 'कर्नाटक हब',
      'sell_crop': 'फसल बेचें',
      'today': 'आज',
      'my_farm': 'मेरा खेत',
      'namaste': 'नमस्ते',
      'my_profile': 'मेरी प्रोफ़ाइल',
      'farmer_quote': 'आज का किसान, बेहतर कल के लिए 🌱',
      'farm_size': 'खेत का आकार',
      'dark_mode': 'डार्क मोड',
      'settings_and_activity': 'सेटिंग्स और गतिविधियाँ',
      'locate_my_farm': 'मेरा खेत खोजें',
      'select_language': 'भाषा चुनें',
      'choose_language_title': 'अपनी भाषा चुनें',
      'choose_language_desc': 'ऐप में उपयोग करने के लिए एक भाषा चुनें।',
      'continue_btn': 'जारी रखें',
      'voice_input': 'वॉयस इनपुट',
      'listening': 'सुन रहे हैं',
      'tap_to_speak': 'बोलने के लिए टैप करें',
      'ask_farm_questions': 'खेती से जुड़े प्रश्न पूछें...',
      'ask_question': 'खेती से जुड़े प्रश्न पूछें...',
      'market_prices': 'मंडी भाव',
      'marketplace': 'मंडी बाज़ार',
      'markets': 'बाज़ार',
      'fertilizers': 'उर्वरक एवं खाद',
      'pesticides': 'कीटनाशक',
      'machinery_rental': 'मशीनरी किराया',
      'krushi_angadi': 'कृषि दुकान',
      'product_title': 'उत्पाद विवरण',
      'add_to_cart': 'कार्ट में जोड़ें',
      'brand_label': 'ब्रांड',
      'category_label': 'श्रेणी',
      'suitable_for_label': 'उपयुक्त फसलें',
      'quantity_label': 'मात्रा',
      'all_crops': 'सभी फसलें',
      'off_tag': 'छूट',
    },
    'ಕನ್ನಡ': {
      'home': 'ಮುಖಪುಟ', 'weather': 'ಹವಾಮಾನ', 'scan': 'ಸ್ಕ್ಯಾನ್', 'shop': 'ಅಂಗಡಿ', 'profile': 'ಪ್ರೊಫೈಲ್',
      'language_changed': 'ಭಾಷೆ ಬದಲಾಯಿಸಲಾಗಿದೆ', 'search': 'ಅಪ್ಲಿಕೇಶನ್ ವೈಶಿಷ್ಟ್ಯಗಳನ್ನು ಹುಡುಕಿ...', 'loading': 'ಲೋಡ್ ಆಗುತ್ತಿದೆ...',
      'error': 'ದೋಷ', 'no_results': 'ಯಾವುದೇ ಫಲಿತಾಂಶಗಳಿಲ್ಲ', 'retry': 'ಮರುಪ್ರಯತ್ನಿಸಿ', 'cancel': 'ರದ್ದುಗೊಳಿಸಿ',
      'seeds': 'ಬೀಜಗಳು',

      'ai_language_instruction': 'ದಯವಿಟ್ಟು ಕನ್ನಡದಲ್ಲಿ ಪ್ರತಿಕ್ರಿಯಿಸಿ.',

      'soil_moisture_predictor': 'ಮಣ್ಣಿನ ತೇವಾಂಶ ಭವಿಷ್ಯಸೂಚಕ', 'check_soil_condition': 'ನಿಮ್ಮ ಮಣ್ಣಿನ ಸ್ಥಿತಿಯನ್ನು ತಕ್ಷಣ ಪರಿಶೀಲಿಸಿ',
      'enter_data_moisture': 'ಡೇಟಾವನ್ನು ನಮೂದಿಸಿ ಮತ್ತು ಶಿಫಾರಸುಗಳೊಂದಿಗೆ ತ್ವರಿತ ತೇವಾಂಶ ಸ್ಥಿತಿಯನ್ನು ಪಡೆಯಿರಿ.',
      'input_data': 'ಇನ್ಪುಟ್ ಡೇಟಾ', 'upload_capture_soil': 'ಮಣ್ಣಿನ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ/ಸೆರೆಹಿಡಿಯಿರಿ',
      'no_image_selected': 'ಇನ್ನೂ कुनै ಚಿತ್ರವನ್ನು ಆಯ್ಕೆ ಮಾಡಿಲ್ಲ. ಅಪ್‌ಲೋಡ್ ಬಳಸಿ.',
      'enter_location': 'ಸ್ಥಳವನ್ನು ನಮೂದಿಸಿ (ಉದಾ. ಬೆಂಗಳೂರು)', 'auto_detect': 'ಸ್ವಯಂ ಪತ್ತೆಹಚ್ಚಿ',
      'temperature_c': 'ತಾಪಮಾನ (°C)', 'humidity_pct': 'ಆರ್ದ್ರತೆ (%)', 'rainfall_mm': 'ಮಳೆ (ಮಿಮೀ)', 'soil_type': 'ಮಣ್ಣಿನ ಪ್ರಕಾರ',
      'checking': 'ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ...', 'check_moisture': 'ತೇವಾಂಶವನ್ನು ಪರಿಶೀಲಿಸಿ', 'result': 'ಫಲಿತಾಂಶ', 'soil_moisture_level': 'ಮಣ್ಣಿನ ತೇವಾಂಶ ಮಟ್ಟ',
      'unknown': 'ಗೊತ್ತಿಲ್ಲ', 'no_prediction_yet': 'ಇನ್ನೂ कुनै ಮುನ್ಸೂಚನೆ ಇಲ್ಲ', 'estimated_moisture': 'ಅಂದಾಜು ತೇವಾಂಶ', 'recommendation': 'ಶಿಫಾರಸು',
      'use_button_advice': 'ಮಣ್ಣಿನ ತೇವಾಂಶವನ್ನು ಪಡೆಯಲು ಮೇಲಿನ ಬಟನ್ ಬಳಸಿ.',
      'tip_accurate_results': 'ಸಲಹೆ: ಹೆಚ್ಚು ನಿಖರವಾದ ಫಲಿತಾಂಶಗಳಿಗಾಗಿ, ಪ್ರಸ್ತುತ ಮೌಲ್ಯಗಳನ್ನು ನಮೂದಿಸಿ.',
      'ai_insight': 'AI ದೃಶ್ಯ ವಿಶ್ಲೇಷಣೆ',

      'shop_title': 'ಕೀಟನಾಶಕ', 'tab_fungicide': 'ಶಿಲೀಂಧ್ರನಾಶಕ', 'tab_insecticides': 'ಕೀಟನಾಶಕಗಳು', 'tab_herbicide': 'ಕಳೆನಾಶಕ', 'tab_bio': 'ಜೈವಿಕ ಕೀಟನಾಶಕಗಳು', 'you_save': 'ನೀವು ಉಳಿಸುತ್ತೀರಿ', 'added_to_cart': 'ಕಾರ್ಟ್‌ಗೆ ಸೇರಿಸಲಾಗಿದೆ', 'likes': 'ಇಷ್ಟಗಳು',
      
      'current_weather': 'ಪ್ರಸ್ತುತ ಹವಾಮಾನ', 'sunny_clear': 'ಬಿಸಿಲು ಮತ್ತು ಸ್ಪಷ್ಟ', 'no_rain_alert': 'ಇಂದು ಮಳೆಯ ಎಚ್ಚರಿಕೆ ಇಲ್ಲ', 'moisture': 'ತೇವಾಂಶ', 'healthy_level': 'ಆರೋಗ್ಯಕರ ಮಟ್ಟ', 'scan_crop': 'ಬೆಳೆಯನ್ನು ಸ್ಕ್ಯಾನ್ ಮಾಡಿ', 'ai_analysis_desc': 'ಆರೋಗ್ಯ ಮತ್ತು ಕೀಟಗಳ AI ವಿಶ್ಲೇಷಣೆ', 'sell_crops': 'ಬೆಳೆಗಳನ್ನು ಮಾರಿ', 'hire_machinery': 'ಯಂತ್ರೋಪಕರಣಗಳನ್ನು ಬಾಡಿಗೆಗೆ ಪಡೆಯಿರಿ', 'check_prices': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳನ್ನು ಹತ್ತಿರ', 'govt_schemes': 'ಸರ್ಕಾರಿ ಯೋಜನೆಗಳು', 'quick_actions': 'ತ್ವರಿತ ಕ್ರಿಯೆಗಳು',
      
      'weather_title': 'ಹವಾಮಾನ ಮುನ್ಸೂಚನೆ', 'current_location': 'ಪ್ರಸ್ತುತ ಸ್ಥಳ', 'humidity': 'ಆರ್ದ್ರತೆ', 'wind': 'ಗಾಳಿ', 'rainfall': 'ಮಳೆ', 'rainfall_warning': 'ಮಳೆಯ ಎಚ್ಚರಿಕೆ', 'soil_moisture_label': 'ಮಣ್ಣಿನ ತೇವಾಂಶ', 'uv_index': 'ಯುವಿ ಸೂಚಿ', 'air_quality': 'ವಾಯು ಗುಣಮಟ್ಟ', 'next_5_days': 'ಮುಂದಿನ 5 ದಿನಗಳು', 'see_full_report': 'ಸಂಪೂರ್ಣ ವರದಿ ನೋಡಿ',
      'wind_speed': 'ಗಾಳಿಯ ವೇಗ', 'feels_like': 'ಅನಿಸುತ್ತದೆ', 'forecast_not_available': 'ಮುನ್ಸೂಚನೆ ಲಭ್ಯವಿಲ್ಲ', 'smart_farming_suggestions': 'ಸ್ಮಾರ್ಟ್ ಕೃಷಿ ಸಲಹೆಗಳು',
      'safe_spraying': 'ಸಿಂಪಡಣೆಗೆ ಸುರಕ್ಷಿತ', 'avoid_spraying': 'ಸಿಂಪಡಣೆ ತಪ್ಪಿಸಿ', 'good_planting': 'ನಾಟಿಗೆ ಒಳ್ಳೆಯದು', 'delay_planting': 'ನಾಟಿಯನ್ನು ವಿಳಂಬಗೊಳಿಸಿ',
      'low': 'ಕಡಿಮೆ', 'moderate': 'ಮಧ್ಯಮ', 'high': 'ಹೆಚ್ಚು', 'very_high': 'ತುಂಬಾ ಹೆಚ್ಚು', 'calm': 'ಶಾಂತ', 'fresh': 'ತಾಜಾ', 'strong': 'ಪ್ರಬಲ', 'optimal': 'ಸೂಕ್ತ',
      
      'point_at_leaf': 'ಸ್ಕ್ಯಾನ್ ಮಾಡಲು ಎಲೆಯ ಕಡೆಗೆ ಪಾಯಿಂಟ್ ಮಾಡಿ', 'ai_scanner': 'AI ಸ್ಕ್ಯಾನರ್', 'analyzing_leaf': 'AI ನಿಂದ ಎಲೆ ವಿಶ್ಲೇಷಿಸಲಾಗುತ್ತಿದೆ...', 'click_to_scan': 'ಸ್ಕ್ಯಾನ್ ಮಾಡಲು ಕ್ಲಿಕ್ ಮಾಡಿ', 'import_from_gallery': 'ಗ್ಯಾಲರಿಯಿಂದ ಆಮದು ಮಾಡಿ', 'analysis_result': 'ವಿಶ್ಲೇಷಣೆ ಫಲಿತಾಂಶ', 'close': 'ಮುಚ್ಚಿ',
      'scan_history': 'ಸ್ಕ್ಯಾನ್ ಇತಿಹಾಸ', 'no_scans_yet': 'ಇನ್ನೂ ಯಾವುದೇ ಸ್ಕ್ಯಾನ್‌ಗಳಿಲ್ಲ. ನಿಮ್ಮ ಸಸ್ಯಗಳನ್ನು ಸ್ಕ್ಯಾನ್ ಮಾಡಲು ಪ್ರಾರಂಭಿಸಿ!', 'login_to_see_history': 'ಇತಿಹಾಸವನ್ನು ನೋಡಲು ದಯವಿಟ್ಟು ಲಾಗ್ ಇನ್ ಮಾಡಿ.',
      'diagnosis': 'ರೋಗನಿರ್ಣಯ',
      'healthy': 'ಆರೋಗ್ಯಕರ',
      'attention_needed': 'ಗಮನ ಅಗತ್ಯವಿದೆ',
      'identified_condition': 'ಗುರುತಿಸಲಾದ ಸ್ಥಿತಿ',
      'top_predicted_candidates': 'ಪ್ರಮುಖ ಸಂಭಾವ್ಯ ರೋಗನಿರ್ಣಯಗಳು',
      'symptoms_and_cause': 'ಲಕ್ಷಣಗಳು ಮತ್ತು ಕಾರಣ',
      'cause_label': 'ಕಾರಣ:',
      'organic_treatment': '🌱 ಸಾವಯವ ಚಿಕಿತ್ಸೆ',
      'chemical_treatment': '🧪 ರಾಸಾಯನಿಕ ಚಿಕಿತ್ಸೆ',
      'prevention_management': '🛡️ ತಡೆಗಟ್ಟುವಿಕೆ ಮತ್ತು ನಿರ್ವಹಣೆ',
      'scan_another_crop': 'ಇನ್ನೊಂದು ಬೆಳೆಯನ್ನು ಸ್ಕ್ಯಾನ್ ಮಾಡಿ',
      'scan_with_camera': 'ಕ್ಯಾಮೆರಾದಿಂದ ಎಲೆ ಸ್ಕ್ಯಾನ್ ಮಾಡಿ',
      'upload_from_gallery': 'ಗ್ಯಾಲರಿಯಿಂದ ಆಮದು ಮಾಡಿ',
      'good_lighting': 'ಉತ್ತಮ ಬೆಳಕು',
      'clear_focus': 'ಸ್ಪಷ್ಟ ಫೋಕಸ್',
      'crop_to_diagnose': 'ಪರೀಕ್ಷಿಸಬೇಕಾದ ಬೆಳೆ',
      'mode_offline_active': 'ಮೋಡ್: 100% ಆಫ್‌ಲೈನ್ (PlantAi ResNet-18)',
      'mode_cloud_tap': 'ಮೋಡ್: ಆಟೋ ಕ್ಲೌಡ್ (ಆಫ್‌ಲೈನ್‌ಗಾಗಿ ಟ್ಯಾಪ್ ಮಾಡಿ)',
      'engine_offline_badge': 'PlantAi ResNet-18 (100% ಆನ್‌-ಡಿವೈಸ್ ಆಫ್‌ಲೈನ್)',
      'engine_cloud_badge': 'PlantAi ಕ್ಲೌಡ್ ವಿಷನ್ ಎಂಜಿನ್',
      'align_leaf_hint': 'ರೋಗ ಪತ್ತೆಹಚ್ಚಲು ಎಲೆಯನ್ನು ಫ್ರೇಮ್ ಒಳಗೆ ಇರಿಸಿ',

      'notifications': 'ಅಧಿಸೂಚನೆಗಳು', 'no_notifications': 'ಯಾವುದೇ ಅಧಿಸೂಚನೆಗಳಿಲ್ಲ', 'login_to_see_notifications': 'ಅಧಿಸೂಚನೆಗಳನ್ನು ವೀಕ್ಷಿಸಲು ದಯವಿಟ್ಟು ಲಾಗ್ ಇನ್ ಮಾಡಿ', 'just_now': 'ಈಗಷ್ಟೇ', 'days_ago': 'ದಿನಗಳ ಹಿಂದೆ', 'hours_ago': 'ಗಂಟೆಗಳ ಹಿಂದೆ', 'mins_ago': 'ನಿಮಿಷಗಳ ಹಿಂದೆ',

      'total_sales': 'ಒಟ್ಟು ಮಾರಾಟ', 'major_crops': 'ಪ್ರಮುಖ ಬೆಳೆಗಳು', 'save_profile': 'ಪ್ರೊಫೈಲ್ ಉಳಿಸಿ', 'edit_profile': 'ಪ್ರೊಫೈಲ್ ಸಂಪಾದಿಸಿ', 'recent_sales': 'ಇತ್ತೀಚಿನ ಮಾರಾಟಗಳು', 'view_all': 'ಎಲ್ಲವನ್ನೂ ವೀಕ್ಷಿಸಿ', 'completed': 'ಪೂರ್ಣಗೊಂಡಿದೆ', 'rental_history': 'ಬಾಡಿಗೆ ಇತಿಹಾಸ', 'log_out': 'ಲಾಗ್ ಔಟ್',
      'select_profile_picture': 'ಪ್ರೊಫೈಲ್ ಚಿತ್ರವನ್ನು ಆಯ್ಕೆಮಾಡಿ', 'full_name': 'ಪೂರ್ಣ ಹೆಸರು', 'location': 'ಸ್ಥಳ', 'e.g._wheat_rice': 'ಉದಾ. ಗೋಧಿ, ಅಕ್ಕಿ', 'profile_updated_successfully': 'ಪ್ರೊಫೈಲ್ ಅನ್ನು ಯಶಸ್ವಿಯಾಗಿ ನವೀಕರಿಸಲಾಗಿದೆ!',
      'change_language': 'ಭಾಷೆ ಬದಲಾಯಿಸಿ',

      'browse_categories': 'ವರ್ಗಗಳನ್ನು ಬ್ರೌಸ್ ಮಾಡಿ', 'machinery_booking': 'ಯಂತ್ರೋಪಕರಣಗಳ ಬುಕಿಂಗ್', 'tools_booking': 'ಪರಿಕರಗಳ ಬುಕಿಂಗ್', 'seeds_booking': 'ಬೀಜಗಳ ಬುಕಿಂಗ್', 'pesticides_booking': 'ಕೀಟನಾಶಕಗಳ ಬುಕಿಂಗ್',

      'available_now': 'ಈಗ ಲಭ್ಯವಿದೆ', 'professional_machinery': 'ವೃತ್ತಿಪರ ಯಂತ್ರೋಪಕರಣಗಳು', 'all_equipment': 'ಎಲ್ಲಾ ಉಪಕರಣಗಳು', 'tillage': 'ಉಳುಮೆ', 'per_hour': '/ಗಂಟೆ', 'book_now': 'ಈಗ ಬುಕ್ ಮಾಡಿ', 'call_owner': 'ಮಾಲೀಕರಿಗೆ ಕರೆ ಮಾಡಿ', 'booking_coming_soon': 'ಬುಕಿಂಗ್ ಹರಿವು ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ!',
      'mandi_prices_title': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು ಮತ್ತು ಮಾರುಕಟ್ಟೆ', 'mandi_prices_subtitle': 'ನಿಮ್ಮ ಫಸಲಿಗೆ ಉತ್ತಮ ದರಗಳನ್ನು ಹುಡುಕಿ.', 'nearby': 'ಹತ್ತಿರದ', 'best_price': 'ಉತ್ತಮ ಬೆಲೆ', 'verified': 'ಪರಿಶೀಲಿಸಲಾಗಿದೆ', 'per_quintal': 'ಪ್ರತಿ ಕ್ವಿಂಟಾಲ್\u200cಗೆ', 'sell': 'ಮಾರು', 'market_analysis': 'ಮಾರುಕಟ್ಟೆ ವಿಶ್ಲೇಷಣೆ', 'more_filters': 'ಇನ್ನಷ್ಟು',
      'search_crops_hint': 'ಬೆಳೆಗಳನ್ನು ಹುಡುಕಿ (ಉದಾ., ಗೋಧಿ, ಅಕ್ಕಿ)...', 'post_your_crop': 'ನಿಮ್ಮ ಬೆಳೆಯನ್ನು ಪೋಸ್ಟ್ ಮಾಡಿ', 'market_analysis_desc': 'ಕಳೆದ 7 ದಿನಗಳಲ್ಲಿ ಗೋಧಿ ಬೆಲೆ 4% ರಷ್ಟು ಹೆಚ್ಚಾಗಿದೆ. ಇದು ನಿಮ್ಮ ಸ್ಟಾಕ್ ಪಟ್ಟಿ ಮಾಡಲು ಉತ್ತಮ ಸಮಯ.',
      'post_crop_coming_soon': 'ಬೆಳೆ ಪೋಸ್ಟ್ ಮಾಡುವ ಆಯ್ಕೆ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ!', 'sell_flow_coming_soon': 'ಮಾರಾಟ ಪ್ರಕ್ರಿಯೆ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ!', 'call_feature_coming_soon': 'ಕರೆ ವೈಶಿಷ್ಟ್ಯವು ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ!',

      'book': 'ಬುಕ್ ಮಾಡಿ', 'booking': 'ಬುಕಿಂಗ್', 'your_details': 'ನಿಮ್ಮ ವಿವರಗಳು', 'mobile_number': 'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ', 'farm_address': 'ಕೃಷಿ ವಿಳಾಸ',
      'hours_required': 'ಅಗತ್ಯವಿರುವ ಗಂಟೆಗಳು', 'booking_date': 'ಬುಕಿಂಗ್ ದಿನಾಂಕ', 'tap_select_date': 'ದಿನಾಂಕ ಆಯ್ಕೆ ಮಾಡಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
      'submit_booking': 'ಬುಕಿಂಗ್ ಸಲ್ಲಿಸಿ', 'booking_confirmed': 'ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ!', 'machine_booked_success': 'ಯಂತ್ರೋಪಕರಣಗಳನ್ನು ಯಶಸ್ವಿಯಾಗಿ ಬುಕ್ ಮಾಡಲಾಗಿದೆ.\nಅದು ಶೀಘ್ರದಲ್ಲೇ ನಿಮ್ಮ ಜಮೀನನ್ನು ತಲುಪುತ್ತದೆ.',
      'machine': 'ಯಂತ್ರ', 'name': 'ಹೆಸರು', 'date': 'ದಿನಾಂಕ', 'sms_sent': 'SMS ಕಳುಹಿಸಲಾಗಿದೆ: "ನಿಮ್ಮ ಯಂತ್ರೋಪಕರಣಗಳ ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ."', 'back_to_shop': 'ಅಂಗಡಿಗೆ ಹಿಂತಿರುಗಿ',
      'enter_name': 'ನಿಮ್ಮ ಹೆಸರನ್ನು ನಮೂದಿಸಿ', 'enter_valid_mobile': 'ಮಾನ್ಯ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ', 'enter_address': 'ನಿಮ್ಮ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ', 'enter_hours': 'ಅಗತ್ಯವಿರುವ ಗಂಟೆಗಳನ್ನು ನಮೂದಿಸಿ',

      'my_cart': 'ನನ್ನ ಕಾರ್ಟ್', 'cart_empty': 'ನಿಮ್ಮ ಕಾರ್ಟ್ ಖಾಲಿಯಾಗಿದೆ', 'total': 'ಒಟ್ಟು', 'checkout': 'ಚೆಕ್ಔಟ್',
      'delivery_information': 'ವಿತರಣಾ ಮಾಹಿತಿ', 'email_address': 'ಇಮೇಲ್ ವಿಳಾಸ', 'full_delivery_address': 'ಪೂರ್ಣ ವಿತರಣಾ ವಿಳಾಸ',
      'payment_method': 'ಪಾವತಿ ವಿಧಾನ', 'cash_on_delivery': 'ವಿತರಣೆಯ ಸಮಯದಲ್ಲಿ ನಗದು', 'credit_debit_card': 'ಕ್ರೆಡಿಟ್/ಡೆಬಿಟ್ ಕಾರ್ಡ್',
      'total_amount': 'ಒಟ್ಟು ಮೊತ್ತ:', 'place_order': 'ಆರ್ಡರ್ ಮಾಡಿ', 'order_successful': 'ಆರ್ಡರ್ ಯಶಸ್ವಿಯಾಗಿದೆ!',
      'order_success_msg': 'ನಿಮ್ಮ ಆರ್ಡರ್ ಯಶಸ್ವಿಯಾಗಿದೆ ಮತ್ತು ಶೀಘ್ರದಲ್ಲೇ ವಿತರಿಸಲಾಗುವುದು.', 'cart_is_empty': 'ನಿಮ್ಮ ಕಾರ್ಟ್ ಖಾಲಿಯಾಗಿದೆ.',
      'error_placing_order': 'ಆರ್ಡರ್ ಮಾಡುವುದರಲ್ಲಿ ದೋಷ:', 'my_orders': 'ನನ್ನ ಆರ್ಡರ್\u200cಗಳು', 'login_to_view_orders': 'ನಿಮ್ಮ ಆರ್ಡರ್\u200cಗಳನ್ನು ವೀಕ್ಷಿಸಲು ದಯವಿಟ್ಟು ಲಾಗ್ ಇನ್ ಮಾಡಿ.',
      'my_crops': 'ನನ್ನ ಬೆಳೆಗಳು',
      'add_crop': 'ಬೆಳೆಯನ್ನು ಸೇರಿಸಿ',
      'crop_name': 'ಬೆಳೆಯ ಹೆಸರು',
      'acreage': 'ಎಕರೆ',
      'planting_date': 'ನಾಟಿ ಮಾಡಿದ ದಿನಾಂಕ',
      'no_crops_planted': 'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ಬೆಳೆಗಳನ್ನು ಸೇರಿಸಿಲ್ಲ.',
      'harvested': 'ಕೊಯ್ಲು ಮಾಡಲಾಗಿದೆ',
      'growing': 'ಬೆಳೆಯುತ್ತಿದೆ',
      'save_crop': 'ಬೆಳೆಯನ್ನು ಉಳಿಸಿ',
      'father_name': 'ತಂದೆಯ ಹೆಸರು',
      'no_orders_found': 'ಯಾವುದೇ ಆರ್ಡರ್\u200cಗಳಿಲ್ಲ.', 'order_hash': 'ಆರ್ಡರ್ #', 'status': 'ಸ್ಥಿತಿ:', 'items': 'ವಸ್ತುಗಳು:',

      // Machinery Categories
      'tractors': 'ಟ್ರಾಕ್ಟರುಗಳು',
      'telescopic-boom-lift': 'ಟೆಲಿಸ್ಕೋಪಿಕ್ ಬೂಮ್ ಲಿಫ್ಟ್',
      'road-rollers': 'ರೋಡ್ ರೋಲರ್‌ಗಳು',
      'backhoe-loaders': 'ಬ್ಯಾಕ್‌ಹೋ ಲೋಡರ್‌ಗಳು (JCB)',
      'excavators': 'ಎಕ್ಸ್‌ಕವೇಟರ್‌ಗಳು (ಹಿಟಾಚಿ)',
      'mini-excavators': 'ಮಿನಿ ಎಕ್ಸ್‌ಕವೇಟರ್‌ಗಳು',
      'concrete-transit-mixers': 'ಕಾಂಕ್ರೀಟ್ ಟ್ರಾನ್ಸಿಟ್ ಮಿಕ್ಸರ್',
      'tipper': 'ಟಿಪ್ಪರ್ ಲಾರಿ',

      // Machinery Rentals Common & Browsing
      'rental_machinery': 'ಬಾಡಿಗೆ ಯಂತ್ರೋಪಕರಣಗಳು',
      'machinery_for_rent': 'ಬಾಡಿಗೆ ಯಂತ್ರೋಪಕರಣಗಳು',
      'in_location': 'ನಲ್ಲಿ',
      'all_categories': 'ಎಲ್ಲಾ ವರ್ಗಗಳು',
      'machinery_categories': 'ಯಂತ್ರೋಪಕರಣಗಳ ವರ್ಗಗಳು',
      'available_for_rent': 'ಬಾಡಿಗೆಗೆ ಲಭ್ಯವಿದೆ',
      'available_count': 'ಲಭ್ಯವಿದೆ',
      'models_available': 'ಮಾದರಿಗಳು ಲಭ್ಯವಿದೆ',
      'from_price': 'ಪ್ರಾರಂಭಿಕ ',
      'per_day_unit': ' / ದಿನ',
      'per_wk_unit': '/ವಾರ',
      'per_mo_unit': '/ತಿಂಗಳು',
      'view_action': 'ವೀಕ್ಷಿಸಿ',
      'search_machinery_hint': 'ಟ್ರಾಕ್ಟರ್, ರೋಲರ್, ಬೂಮ್ ಲಿಫ್ಟ್ ಹುಡುಕಿ...',
      'no_machinery_found': 'ನಿಮ್ಮ ಹುಡುಕಾಟಕ್ಕೆ ಯಾವುದೇ ಯಂತ್ರೋಪಕರಣಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'no_machinery_in_category': 'ಈ ವರ್ಗದಲ್ಲಿ ಯಾವುದೇ ಯಂತ್ರೋಪಕರಣಗಳು ಲಭ್ಯವಿಲ್ಲ',
      'select_rental_location': 'ಬಾಡಿಗೆ ಸ್ಥಳವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'select_machinery_location': 'ಯಂತ್ರೋಪಕರಣಗಳ ಸ್ಥಳವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'select_location_desc': 'ನಿಮ್ಮ ಸಮೀಪದಲ್ಲಿ ತಕ್ಷಣದ ರವಾನೆಗೆ ಲಭ್ಯವಿರುವ ಉಪಕರಣಗಳನ್ನು ಬ್ರೌಸ್ ಮಾಡಿ',
      'use_current_location': 'ಪ್ರಸ್ತುತ ಸ್ಥಳವನ್ನು ಬಳಸಿ',
      'gps_auto_detection': 'GPS ಸ್ವಯಂ ಪತ್ತೆಹಚ್ಚುವಿಕೆ',
      'location_updated_to': 'ಸ್ಥಳವನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ:',
      'for_rent_in': 'ಬಾಡಿಗೆಗೆ',

      // Machinery Scheduling Sheet
      'step_1_of_2': 'ಹಂತ 1 / 2',
      'rental_schedule_duration': 'ಬಾಡಿಗೆ ವೇಳಾಪಟ್ಟಿ ಮತ್ತು ಅವಧಿ',
      'work_start_date': 'ಕೆಲಸ ಪ್ರಾರಂಭ ದಿನಾಂಕ',
      'custom_date': 'ಕಸ್ಟಮ್ ದಿನಾಂಕ',
      'tomorrow': 'ನಾಳೆ',
      'next_day': 'ಮುಂದಿನ ದಿನ',
      'in_2_days': '2 ದಿನಗಳಲ್ಲಿ',
      'preferred': 'ಆದ್ಯತೆ',
      'in_3_days': '3 ದಿನಗಳಲ್ಲಿ',
      'weekend': 'ವಾರಾಂತ್ಯ',
      'selected_date_prefix': 'ಆಯ್ಕೆಮಾಡಲಾಗಿದೆ:',
      'operational_work_shift': 'ಕಾರ್ಯಾಚರಣೆಯ ಪಾಳಿ (ಶಿಫ್ಟ್)',
      'custom_time': 'ಕಸ್ಟಮ್ ಸಮಯ',
      'full_day_shift_title': 'ಪೂರ್ಣ ದಿನದ ಪಾಳಿ (ಬೆಳಿಗ್ಗೆ 7:00 – ಸಂಜೆ 6:00)',
      'full_day_shift_desc': 'ಸಂಪೂರ್ಣ 11 ಗಂಟೆಗಳ ಕೆಲಸ • ಜಮೀನು ಉಳುಮೆಗೆ ಸೂಕ್ತ',
      'morning_shift_title': 'ಬೆಳಗಿನ ಪಾಳಿ (ಬೆಳಿಗ್ಗೆ 7:00 – ಮಧ್ಯಾಹ್ನ 12:00)',
      'morning_shift_desc': '5 ಗಂಟೆಗಳ ಆರಂಭಿಕ ಪಾಳಿ • ಬಿಸಿಲಿನ ಋತು ಮತ್ತು ಸಿಂಪಡಣೆಗೆ ಉತ್ತಮ',
      'afternoon_shift_title': 'ಮಧ್ಯಾಹ್ನದ ಪಾಳಿ (ಮಧ್ಯಾಹ್ನ 1:00 – ಸಂಜೆ 6:00)',
      'afternoon_shift_desc': '5 ಗಂಟೆಗಳ ಮಧ್ಯಾಹ್ನದ ಪಾಳಿ • ಕೊಯ್ಲಿನ ನಂತರದ ಲೋಡಿಂಗ್‌ಗೆ ಉತ್ತಮ',
      'driver_dispatch_custom_desc': 'ಚಾಲಕರು ನೀವು ಸೂಚಿಸಿದ ಸಮಯಕ್ಕೆ ಜಮೀನಿಗೆ ಬರುತ್ತಾರೆ',
      'rental_duration_days': 'ಬಾಡಿಗೆ ಅವಧಿ (ದಿನಗಳು)',
      'day_singular': 'ದಿನ',
      'days_plural': 'ದಿನಗಳು',
      'days_required_suffix': 'ಅಗತ್ಯವಿದೆ',
      'monthly_discount_msg': 'ಮಾಸಿಕ ಪ್ಯಾಕೇಜ್ ಅನ್ವಯಿಸಲಾಗಿದೆ (35% ಉಳಿತಾಯ)',
      'weekly_discount_msg': 'ಸಾಪ್ತಾಹಿಕ ರಿಯಾಯಿತಿ ಅನ್ವಯಿಸಲಾಗಿದೆ (20% ಉಳಿತಾಯ)',
      'standard_rate_msg': 'ಪ್ರಮಾಣಿತ ದೈನಂದಿನ ದರ',
      'include_certified_driver': 'ಪರಿಣಿತ ಚಾಲಕರನ್ನು ಸೇರಿಸಿ',
      'driver_rate_chip': '+₹500/ದಿನ',
      'driver_explanation': 'ಅನುಭವಿ ಚಾಲಕರು ಹೊಲದ ಕೆಲಸ ಮತ್ತು ಯಂತ್ರದ ನಿರ್ವಹಣೆಯನ್ನು ನೋಡಿಕೊಳ್ಳುತ್ತಾರೆ',
      'estimated_rental': 'ಅಂದಾಜು ಬಾಡಿಗೆ',
      'with_operator': 'ಚಾಲಕರೊಂದಿಗೆ',
      'machine_only': 'ಕೇವಲ ಯಂತ್ರ',
      'farmer_details_action': 'ರೈತರ ವಿವರಗಳು',
      'yard_label': 'ಯಾರ್ಡ್:',

      // Machinery Booking Details Screen
      'farm_dispatch_booking': 'ಕೃಷಿ ಜಮೀನು ರವಾನೆ ಮತ್ತು ಬುಕಿಂಗ್',
      'step_2_of_2': 'ಹಂತ 2 / 2 • ಇಮೇಲ್ ದೃಢೀಕರಣ',
      'yard_verified': 'ಯಾರ್ಡ್ ಪರಿಶೀಲಿಸಲಾಗಿದೆ',
      'farmer_identity_contact': 'ರೈತರ ಗುರುತು ಮತ್ತು ಸಂಪರ್ಕ',
      'farmer_contact_desc': 'ಯಂತ್ರವನ್ನು ರವಾನಿಸಿ ಈ ವ್ಯಕ್ತಿಗೆ ಹಸ್ತಾಂತರಿಸಲಾಗುತ್ತದೆ',
      'farmer_full_name': 'ರೈತರ ಪೂರ್ಣ ಹೆಸರು',
      'farmer_name_hint': 'ಉದಾ. ರಮೇಶ್ ಗೌಡ',
      'enter_full_name_error': 'ದಯವಿಟ್ಟು ನಿಮ್ಮ ಪೂರ್ಣ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'mobile_phone_number': 'ಮೊಬೈಲ್ ದೂರವಾಣಿ ಸಂಖ್ಯೆ',
      'enter_10_digit_phone': '10 ಅಂಕಿಯ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ',
      'phone_helper': 'ಚಾಲಕರು ನಿಮ್ಮ ಹಳ್ಳಿಗೆ ತಲುಪುವ ಮೊದಲು ಈ ಸಂಖ್ಯೆಗೆ ಕರೆ ಮಾಡುತ್ತಾರೆ.',
      'email_for_receipt': 'ಇಮೇಲ್ ವಿಳಾಸ (ಬುಕಿಂಗ್ ರಶೀದಿಗಾಗಿ)',
      'email_helper': 'ವಿವರವಾದ ದೃಢೀಕರಣ ರಶೀದಿಯನ್ನು ತಕ್ಷಣವೇ ಇಮೇಲ್ ಮಾಡಲಾಗುತ್ತದೆ.',
      'enter_email_error': 'ದಯವಿಟ್ಟು ರಶೀದಿಗಾಗಿ ಇಮೇಲ್ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ',
      'enter_valid_email_error': 'ದಯವಿಟ್ಟು ಮಾನ್ಯವಾದ ಇಮೇಲ್ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ',
      'farm_location_approach': 'ಕೃಷಿ ಜಮೀನಿನ ಸ್ಥಳ ಮತ್ತು ಪ್ರವೇಶ ರಸ್ತೆ',
      'farm_location_desc': 'ಚಾಲಕರು ಉಪಕರಣವನ್ನು ನಿಖರವಾಗಿ ಈ ಸ್ಥಳಕ್ಕೆ ತಲುಪಿಸುತ್ತಾರೆ',
      'farm_delivery_address': 'ಕೃಷಿ ವಿತರಣಾ ವಿಳಾಸ / ಸರ್ವೆ ನಂ.',
      'farm_address_hint': 'ಉದಾ. ಸರ್ವೆ ನಂ. 42, ಬಿದದಿ ಹೋಬಳಿ, ರಾಮನಗರ',
      'enter_farm_address_error': 'ದಯವಿಟ್ಟು ನಿಮ್ಮ ಜಮೀನಿನ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ',
      'nearest_landmark': 'ಹತ್ತಿರದ ಹೆಗ್ಗುರುತು / ಚೆಕ್‌ಪೋಸ್ಟ್',
      'landmark_hint': 'ಉದಾ. ಹಾಲಿನ ಡೈರಿ / ಕೊಳವೆಬಾವಿ / ಗ್ರಾಮ ಪಂಚಾಯಿತಿ ಹತ್ತಿರ',
      'approach_road_accessibility': 'ಪ್ರವೇಶ ರಸ್ತೆಯ ಸಂಪರ್ಕ',
      'wide_paved_road': 'ಅಗಲವಾದ ಡಾಂಬರು/ಕಾಂಕ್ರೀಟ್ ರಸ್ತೆ',
      'narrow_mud_path': 'ಕಿರಿದಾದ ಮಣ್ಣಿನ ರಸ್ತೆ',
      'nature_of_field_work': 'ಹೊಲದ ಕೆಲಸದ ವಿವರ',
      'work_ploughing': 'ಉಳುಮೆ ಮತ್ತು ಹಸನು ಮಾಡುವಿಕೆ',
      'work_rotavator': 'ರೋಟಾವೇಟರ್ ಕೆಲಸ',
      'work_canal': 'ಕಾಲುವೆ ಮತ್ತು ಕೃಷಿ ಹೊಂಡ ತೋಡುವಿಕೆ',
      'work_levelling': 'ಭೂಮಿ ಮಟ್ಟ ಮಾಡುವಿಕೆ',
      'work_haulage': 'ಬೆಳೆ ಸಾಗಣೆ',
      'transparent_fare_breakdown': 'ಸ್ಪಷ್ಟ ದರ ವಿವರಣೆ',
      'zero_hidden_fees_desc': 'ಯಾವುದೇ ದಲ್ಲಾಳಿ ಶುಲ್ಕವಿಲ್ಲದ ಅಧಿಕೃತ ಕೃಷಿ ಯಾರ್ಡ್ ದರಗಳು',
      'base_machinery_rental': 'ಮೂಲ ಯಂತ್ರೋಪಕರಣ ಬಾಡಿಗೆ',
      'yard_certified_operator': 'ಯಾರ್ಡ್ ಪ್ರಮಾಣೀಕೃತ ಚಾಲಕ',
      'self_operated': 'ಸ್ವಯಂ ಚಾಲಿತ (₹0)',
      'fuel_policy': 'ಇಂಧನ ನೀತಿ',
      'full_tank_return': 'ಪೂರ್ಣ ಟ್ಯಾಂಕ್ (ಅಷ್ಟೇ ಇಂಧನ ಮರಳಿಸಿ)',
      'security_deposit': 'ಭದ್ರತಾ ಠೇವಣಿ',
      'no_advance_lock': '₹0 (ಮುಂಗಡ ಹಣವಿಲ್ಲ)',
      'total_payable_amount': 'ಒಟ್ಟು ಪಾವತಿಸಬೇಕಾದ ಮೊತ್ತ',
      'includes_gst': 'ಜಿಎಸ್‌ಟಿ ಮತ್ತು ನಿರ್ವಹಣೆ ಒಳಗೊಂಡಿದೆ',
      'payment_method_title': 'ಪಾವತಿ ವಿಧಾನ',
      'payment_method_desc': 'ಬಾಡಿಗೆ ಶುಲ್ಕವನ್ನು ಹೇಗೆ ಪಾವತಿಸಲು ಬಯಸುತ್ತೀರಿ ಎಂಬುದನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'pay_after_work': 'ಕೆಲಸ ಮುಗಿದ ನಂತರ ಹಣ ಪಾವತಿಸಿ (ಕ್ಯಾಶ್ ಆನ್ ಡೆಲಿವರಿ)',
      'pay_after_work_desc': 'ಹಣ ಅಥವಾ ಯುಪಿಐ ನೀಡುವ ಮುನ್ನ ನಿಮ್ಮ ಜಮೀನಿನಲ್ಲಿ ಯಂತ್ರವನ್ನು ಪರಿಶೀಲಿಸಿ',
      'online_upi': 'ಆನ್‌ಲೈನ್ ಮುಂಗಡ / ಯುಪಿಐ',
      'online_upi_desc': 'ಯಂತ್ರ ತಲುಪಿದಾಗ ಚಾಲಕರು ಯಾರ್ಡ್ ಕ್ಯೂಆರ್ ಕೋಡ್ ತೋರಿಸುತ್ತಾರೆ',
      'total_payable': 'ಒಟ್ಟು ಪಾವತಿ',
      'pay_after_work_short': 'ಕೆಲಸದ ನಂತರ ಪಾವತಿ',
      'upi_on_delivery': 'ಡೆಲಿವರಿ ಸಮಯದಲ್ಲಿ ಯುಪಿಐ',
      'confirm_send_email': 'ದೃಢೀಕರಿಸಿ ಮತ್ತು ಇಮೇಲ್ ಕಳುಹಿಸಿ',
      'sending_email': 'ಇಮೇಲ್ ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ...',
      'booking_confirmed_title': 'ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ!',
      'receipt_dispatched_to': 'ದೃಢೀಕರಣ ರಶೀದಿಯನ್ನು ಕಳುಹಿಸಲಾಗಿದೆ:',
      'equipment_label': 'ಉಪಕರಣ',
      'dispatch_date': 'ರವಾನೆ ದಿನಾಂಕ',
      'work_shift': 'ಕೆಲಸದ ಪಾಳಿ',
      'operator_label': 'ಚಾಲಕರು',
      'certified_driver_included': 'ಪರಿಣಿತ ಚಾಲಕರು ಸೇರಿದ್ದಾರೆ',
      'self_operated_included': 'ಸ್ವಯಂ ಚಾಲಿತ',
      'back_to_yard': 'ಯಂತ್ರೋಪಕರಣ ಯಾರ್ಡ್‌ಗೆ ಹಿಂತಿರುಗಿ',
      'token_label': 'ಟೋಕನ್:',

      // General UI & Features
      'reminders': 'ಜ್ಞಾಪನೆಗಳು',
      'locate_farm': 'ಜಮೀನು ಪತ್ತೆ',
      'watch_videos': 'ವೀಡಿಯೊಗಳು',
      'swipe_to_explore': 'ನೋಡಲು ಸ್ವೈಪ್ ಮಾಡಿ',
      'farm_tip': 'ಕೃಷಿ ಸಲಹೆ: ',
      'farm_tip_desc': 'ಮುಂಜಾನೆ ಸಿಂಪಡಣೆ ಮಾಡುವುದರಿಂದ ಕೀಟನಾಶಕ ವ್ಯರ್ಥವಾಗುವುದು ತಪ್ಪುತ್ತದೆ ಮತ್ತು ಬೆಳೆಗಳನ್ನು ಬಿಸಿಲಿನ ಒತ್ತಡದಿಂದ ರಕ್ಷಿಸುತ್ತದೆ.',
      'ask_raitha_bandhu': 'ರೈತ ಬಂಧು AI ಅನ್ನು ಕೇಳಿ',
      'predict': 'ಮುನ್ಸೂಚನೆ',
      'saved_rates': 'ಉಳಿಸಿದ ದರಗಳು',
      'livestock': 'ಜಾನುವಾರು',
      'karnataka_hub': 'ಕರ್ನಾಟಕ ಮಂಡಿ ಹಬ್',
      'sell_crop': 'ಬೆಳೆ ಮಾರಿ',
      'today': 'ಇಂದು',
      'my_farm': 'ನನ್ನ ಜಮೀನು',
      'namaste': 'ನಮಸ್ಕಾರ',
      'my_profile': 'ನನ್ನ ಪ್ರೊಫೈಲ್',
      'farmer_quote': 'ಇಂದಿನ ರೈತ, ನಾಳಿನ ಭವಿಷ್ಯ 🌱',
      'farm_size': 'ಜಮೀನಿನ ವಿಸ್ತೀರ್ಣ',
      'dark_mode': 'ಡಾರ್ಕ್ ಮೋಡ್',
      'settings_and_activity': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು ಮತ್ತು ಚಟುವಟಿಕೆಗಳು',
      'locate_my_farm': 'ನನ್ನ ಜಮೀನು ಪತ್ತೆ',
      'select_language': 'ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'choose_language_title': 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'choose_language_desc': 'ಅಪ್ಲಿಕೇಶನ್‌ನಾದ್ಯಂತ ಬಳಸಲು ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ.',
      'continue_btn': 'ಮುಂದುವರಿಸಿ',
      'voice_input': 'ಧ್ವನಿ ಇನ್ಪುಟ್',
      'listening': 'ಕೇಳಲಾಗುತ್ತಿದೆ',
      'tap_to_speak': 'ಮಾತನಾಡಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
      'ask_farm_questions': 'ಕೃಷಿ ಸಂಬಂಧಿತ ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ...',
      'ask_question': 'ಕೃಷಿ ಸಂಬಂಧಿತ ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ...',
      'market_prices': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು',
      'marketplace': 'ಮಾರುಕಟ್ಟೆ ಸ್ಥಳ',
      'markets': 'ಮಾರುಕಟ್ಟೆಗಳು',
      'fertilizers': 'ರಸಗೊಬ್ಬರಗಳು',
      'pesticides': 'ಕೀಟನಾಶಕಗಳು',
      'machinery_rental': 'ಯಂತ್ರೋಪಕರಣಗಳ ಬಾಡಿಗೆ',
      'krushi_angadi': 'ಕೃಷಿ ಅಂಗಡಿ',
      'product_title': 'ಉತ್ಪನ್ನ ವಿವರಗಳು',
      'add_to_cart': 'ಕಾರ್ಟ್‌ಗೆ ಸೇರಿಸಿ',
      'brand_label': 'ಬ್ರಾಂಡ್',
      'category_label': 'ವರ್ಗ',
      'suitable_for_label': 'ಸೂಕ್ತ ಬೆಳೆಗಳು',
      'quantity_label': 'ಪ್ರಮಾಣ',
      'all_crops': 'ಎಲ್ಲಾ ಬೆಳೆಗಳು',
      'off_tag': 'ರಿಯಾಯಿತಿ',
    },
  };

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_prefLanguageKey);
      if (savedLang != null && savedLang.isNotEmpty) {
        currentLanguage.value = normalizeLanguage(savedLang);
      }
    } catch (e) {
      debugPrint('TranslationService: Error loading language from prefs ($e)');
    }
  }

  static Future<void> changeLanguage(String newLanguage) async {
    final normalized = normalizeLanguage(newLanguage);
    currentLanguage.value = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLanguageKey, normalized);
    } catch (e) {
      debugPrint('TranslationService: Error saving language to prefs ($e)');
    }
  }

  static String normalizeLanguage(String lang) {
    final l = lang.trim().toLowerCase();
    if (l.contains('kannada') || l.contains('ಕನ್ನಡ') || l == 'kn') return 'ಕನ್ನಡ';
    if (l.contains('hindi') || l.contains('हिंदी') || l == 'hi') return 'हिंदी';
    return 'English';
  }

  static String translate(String key) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (_translations.containsKey(lang) && _translations[lang]!.containsKey(key)) {
      return _translations[lang]![key]!;
    }
    // Fallback to English if language or key not found
    return _translations['English']?[key] ?? key;
  }

  static bool isKannada() {
    return normalizeLanguage(currentLanguage.value) == 'ಕನ್ನಡ';
  }

  static bool isHindi() {
    return normalizeLanguage(currentLanguage.value) == 'हिंदी';
  }

  /// Translates fertilizer, pesticide, or seed product name into active language (Kannada / Hindi)
  static String translateProductName(String rawName, [String? targetLanguage]) {
    final lang = targetLanguage != null ? normalizeLanguage(targetLanguage) : normalizeLanguage(currentLanguage.value);
    if (lang == 'English') return rawName;

    final trimmed = rawName.trim();
    final lower = trimmed.toLowerCase();

    if (lang == 'ಕನ್ನಡ') {
      // Direct matches for Fertilizers
      if (lower == 'urea fertilizer (prills 46% n)' || lower == 'urea fertilizer' || lower == 'urea') {
        return 'ಯೂರಿಯಾ ಗೊಬ್ಬರ (೪೬% ಸಾರಜನಕ)';
      }
      if (lower == 'dap (di-ammonium phosphate 18-46-0)' || lower == 'dap fertilizer' || lower == 'dap') {
        return 'ಡಿಎಪಿ ರಸಗೊಬ್ಬರ (೧೮-೪೬-೦)';
      }
      if (lower == 'npk 19-19-19 water soluble fertilizer') {
        return 'ಎನ್‌ಪಿಕೆ ೧೯-೧೯-೧೯ ನೀರಿನಲ್ಲಿ ಕರಗುವ ಗೊಬ್ಬರ';
      }
      if (lower == 'npk balanced soluble fertilizer' || lower == 'npk fertilizer') {
        return 'ಎನ್‌ಪಿಕೆ ಸಮತೋಲಿತ ರಸಗೊಬ್ಬರ';
      }
      if (lower == 'mop potash (muriate of potash 60% k2o)' || lower == 'potash fertilizer' || lower == 'mop potash') {
        return 'ಎಂಒಪಿ ಪೊಟ್ಯಾಷ್ ಗೊಬ್ಬರ (೬೦% ಕೆ೨ಒ)';
      }
      if (lower == 'kribhco zinc sulphate (21%)' || lower == 'kribhco zinc sulphate') {
        return 'ಕ್ರಿಭ್ಕೋ ಜಿಂಕ್ ಸಲ್ಫೇಟ್ (೨೧%)';
      }
      if (lower == 'zinc sulphate') {
        return 'ಜಿಂಕ್ ಸಲ್ಫೇಟ್ (ಸತು)';
      }
      if (lower == 'enriched bio vermicompost') {
        return 'ಸಮೃದ್ಧ ಜೈವಿಕ ಎರೆಹುಳು ಗೊಬ್ಬರ';
      }
      if (lower == 'bio compost skv' || lower == 'bio compost' || lower == 'vermicompost') {
        return 'ಬಯೋ ಕಾಂಪೋಸ್ಟ್ ಎರೆಹುಳು ಗೊಬ್ಬರ';
      }
      if (lower == 'decomposed farmyard compost' || lower == 'organic farmyard compost' || lower == 'organic compost') {
        return 'ಕೊಳೆತ ಸಾವಯವ ಕೊಟ್ಟಿಗೆ ಗೊಬ್ಬರ';
      }
      if (lower == 'azospirillum bio-fertilizer') {
        return 'ಅಜೋಸ್ಪೈರಿಲಮ್ ಜೈವಿಕ ಗೊಬ್ಬರ';
      }
      if (lower == 'azospirillum natural fertilizer' || lower == 'azospirillum') {
        return 'ಅಜೋಸ್ಪೈರಿಲಮ್ ನೈಸರ್ಗಿಕ ಗೊಬ್ಬರ';
      }
      if (lower == 'steamed bone meal powder' || lower == 'bone meal') {
        return 'ಸ್ಟೀಮ್ಡ್ ಬೋನ್ ಮೀಲ್ (ಮೂಳೆ ಪುಡಿ)';
      }
      if (lower == 'agricultural epsom salt (magnesium sulphate)' || lower == 'epsom salt') {
        return 'ಕೃಷಿ ಎಪ್ಸಮ್ ಸಾಲ್ಟ್ (ಮೆಗ್ನೀಸಿಯಮ್ ಸಲ್ಫೇಟ್)';
      }
      if (lower == 'trichoderma viride bio-fungicide') {
        return 'ಟ್ರೈಕೋಡರ್ಮಾ ವಿರಿಡೆ ಜೈವಿಕ ಶಿಲೀಂಧ್ರನಾಶಕ';
      }
      if (lower == 'trichoderma agrilife' || lower == 'trichoderma') {
        return 'ಟ್ರೈಕೋಡರ್ಮಾ ಅಗ್ರಿಲೈಫ್ ಶಿಲೀಂಧ್ರನಾಶಕ';
      }
      if (lower == 'saaf contact & systemic fungicide' || lower == 'saaf fertilizer' || lower == 'saaf fungicide' || lower == 'saaf') {
        return 'ಸಾಫ್ ದ್ವಿಮುಖ ಶಿಲೀಂಧ್ರನಾಶಕ';
      }
      if (lower == 'zevictra tc insecticide' || lower == 'zevictra tc') {
        return 'ಝೆವಿಕ್ಟ್ರಾ ಟಿಸಿ ಕೀಟನಾಶಕ';
      }

      // Keyword & fuzzy matching for fertilizers
      if (lower.contains('urea')) return 'ಯೂರಿಯಾ ಗೊಬ್ಬರ';
      if (lower.contains('dap') || lower.contains('diammonium') || lower.contains('phosphate')) return 'ಡಿಎಪಿ ರಸಗೊಬ್ಬರ';
      if (lower.contains('npk') || lower.contains('19-19-19')) return 'ಎನ್‌ಪಿಕೆ ೧೯-೧೯-೧೯ ಗೊಬ್ಬರ';
      if (lower.contains('potash') || lower.contains('mop')) return 'ಪೊಟ್ಯಾಷ್ ಗೊಬ್ಬರ';
      if (lower.contains('zinc')) return 'ಜಿಂಕ್ ಸಲ್ಫೇಟ್ (ಸತು)';
      if (lower.contains('vermicompost')) return 'ಎರೆಹುಳು ಗೊಬ್ಬರ (ವರ್ಮಿಕಾಂಪೋಸ್ಟ್)';
      if (lower.contains('compost') || lower.contains('manure')) return 'ಕೊಟ್ಟಿಗೆ ಸಾವಯವ ಗೊಬ್ಬರ';
      if (lower.contains('azospirillum')) return 'ಅಜೋಸ್ಪೈರಿಲಮ್ ಜೈವಿಕ ಗೊಬ್ಬರ';
      if (lower.contains('bone')) return 'ಬೋನ್ ಮೀಲ್ (ಮೂಳೆ ಗೊಬ್ಬರ)';
      if (lower.contains('epsom') || lower.contains('magnesium')) return 'ಎಪ್ಸಮ್ ಸಾಲ್ಟ್ (ಮೆಗ್ನೀಸಿಯಮ್)';
      if (lower.contains('trichoderma')) return 'ಟ್ರೈಕೋಡರ್ಮಾ ಜೈವಿಕ ಶಿಲೀಂಧ್ರನಾಶಕ';
      if (lower.contains('saaf')) return 'ಸಾಫ್ ಶಿಲೀಂಧ್ರನಾಶಕ';
      if (lower.contains('zevictra')) return 'ಝೆವಿಕ್ಟ್ರಾ ಟಿಸಿ ಕೀಟನಾಶಕ';

      // Seed variety direct matches & fallbacks
      if (lower.contains('arka rakshak') || (lower.contains('tomato') && lower.contains('f1'))) return 'ಅರ್ಕಾ ರಕ್ಷಕ್ ಟೊಮೆಟೊ F1 ಬೀಜಗಳು';
      if (lower.contains('pusa ruby')) return 'ಪೂಸಾ ರೂಬಿ ಟೊಮೆಟೊ ಬೀಜಗಳು';
      if (lower.contains('arka anamika')) return 'ಅರ್ಕಾ ಅನಾಮಿಕಾ ಬೆಂಡೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('bhima super')) return 'ಭೀಮಾ ಸೂಪರ್ ಕೆಂಪು ಈರುಳ್ಳಿ ಬೀಜಗಳು';
      if (lower.contains('nantes')) return 'ನಾಂಟೆಸ್ ಕ್ಯಾರೆಟ್ ಬೀಜಗಳು';
      if (lower.contains('pusa chetki')) return 'ಪೂಸಾ ಚೇತ್ಕಿ ಮೂಲಂಗಿ ಬೀಜಗಳು';
      if (lower.contains('pusa katki')) return 'ಪೂಸಾ ಕಟ್ಕಿ ಹೂಕೋಸು ಬೀಜಗಳು';
      if (lower.contains('golden acre')) return 'ಗೋಲ್ಡನ್ ಎಕರ್ ಎಲೆಕೋಸು ಬೀಜಗಳು';
      if (lower.contains('poinsette')) return 'ಪಾಯಿನ್‌ಸೆಟ್ಟೆ ಸೌತೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('kashi anupam')) return 'ಕಾಶಿ ಅನುಪಮ್ ಮೆಣಸಿನಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('bpt 5204') || lower.contains('sona masoori')) return 'ಬಿಪಿಟಿ ೫೨೦೪ ಸೋನಾ ಮಸೂರಿ ಭತ್ತದ ಬೀಜಗಳು';
      if (lower.contains('hd 2967')) return 'ಎಚ್‌ಡಿ ೨೯೬೭ ಗೋಧಿ ಬೀಜಗಳು';
      if (lower.contains('dekalb') || lower.contains('9108')) return 'ಡಿಕಾಲ್ಬ್ ೯೧೦೮ ಹೈಬ್ರಿಡ್ ಮೆಕ್ಕೆಜೋಳ ಬೀಜಗಳು';
      if (lower.contains('pant haritima')) return 'ಪಂತ್ ಹರಿತಿಮಾ ಕೊತ್ತಂಬರಿ ಬೀಜಗಳು';

      // Seed name fallbacks
      if (lower.contains('tomato')) return 'ಟೊಮೆಟೊ ಬೀಜಗಳು';
      if (lower.contains('chilli') || lower.contains('chili')) return 'ಮೆಣಸಿನಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('paddy') || lower.contains('rice')) return 'ಭತ್ತದ ಬೀಜಗಳು';
      if (lower.contains('wheat')) return 'ಗೋಧಿ ಬೀಜಗಳು';
      if (lower.contains('maize') || lower.contains('corn')) return 'ಮೆಕ್ಕೆಜೋಳ ಬೀಜಗಳು';
      if (lower.contains('brinjal') || lower.contains('eggplant')) return 'ಬದನೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('okra') || lower.contains('bhindi') || lower.contains('ladyfinger')) return 'ಬೆಂಡೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('onion')) return 'ಈರುಳ್ಳಿ ಬೀಜಗಳು';
      if (lower.contains('carrot')) return 'ಕ್ಯಾರೆಟ್ ಬೀಜಗಳು';
      if (lower.contains('radish')) return 'ಮೂಲಂಗಿ ಬೀಜಗಳು';
      if (lower.contains('cauliflower')) return 'ಹೂಕೋಸು ಬೀಜಗಳು';
      if (lower.contains('cabbage')) return 'ಎಲೆಕೋಸು ಬೀಜಗಳು';
      if (lower.contains('cucumber')) return 'ಸೌತೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('bitter')) return 'ಹಾಗಲಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('bottle')) return 'ಸೋರೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('pumpkin')) return 'ಕುಂಬಳಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('watermelon')) return 'ಕಲ್ಲಂಗಡಿ ಬೀಜಗಳು';
      if (lower.contains('muskmelon')) return 'ಕರಬೂಜ ಬೀಜಗಳು';
      if (lower.contains('spinach') || lower.contains('palak')) return 'ಪಾಲಕ್ ಸೊಪ್ಪಿನ ಬೀಜಗಳು';
      if (lower.contains('coriander')) return 'ಕೊತ್ತಂಬರಿ ಬೀಜಗಳು';
      if (lower.contains('mustard')) return 'ಸಾಸಿವೆ ಬೀಜಗಳು';
      if (lower.contains('sunflower')) return 'ಸೂರ್ಯಕಾಂತಿ ಬೀಜಗಳು';
      if (lower.contains('cotton')) return 'ಹತ್ತಿ ಬೀಜಗಳು';
      if (lower.contains('groundnut') || lower.contains('peanut')) return 'ಕಡಲೆಕಾಯಿ ಬೀಜಗಳು';
      if (lower.contains('soybean') || lower.contains('soya')) return 'ಸೋಯಾಬೀನ್ ಬೀಜಗಳು';
    } else if (lang == 'हिंदी') {
      if (lower.contains('urea')) return 'यूरिया उर्वरक (46% N)';
      if (lower.contains('dap') || lower.contains('phosphate')) return 'डीएपी उर्वरक (18-46-0)';
      if (lower.contains('npk') || lower.contains('19-19-19')) return 'एनपीके 19-19-19 घुलनशील उर्वरक';
      if (lower.contains('potash') || lower.contains('mop')) return 'एमओपी पोटाश उर्वरक';
      if (lower.contains('zinc')) return 'जिंक सल्फेट (21%)';
      if (lower.contains('vermicompost')) return 'समृद्ध केंचुआ खाद (वर्मीकंपोस्ट)';
      if (lower.contains('compost') || lower.contains('manure')) return 'जैविक गोबर खाद';
      if (lower.contains('azospirillum')) return 'एज़ोस्पिरिलम जैव उर्वरक';
      if (lower.contains('bone')) return 'बोन मील पाउडर खाद';
      if (lower.contains('epsom') || lower.contains('magnesium')) return 'एप्सम साल्ट (मैग्नीशियम सल्फेट)';
      if (lower.contains('trichoderma')) return 'ट्राइकोडर्मा जैव कवकनाशी';
      if (lower.contains('saaf')) return 'साफ कवकनाशी';
      if (lower.contains('zevictra')) return 'ज़ेविक्ट्रा टीसी कीटनाशक';

      // Seed variety direct matches in Hindi
      if (lower.contains('arka rakshak') || (lower.contains('tomato') && lower.contains('f1'))) return 'अर्का रक्षक टमाटर F1 बीज';
      if (lower.contains('pusa ruby')) return 'पूसा रूबी टमाटर बीज';
      if (lower.contains('arka anamika')) return 'अर्का अनामिका भिंडी बीज';
      if (lower.contains('bhima super')) return 'भीमा सुपर लाल प्याज बीज';
      if (lower.contains('nantes')) return 'नान्टेस गाजर बीज';
      if (lower.contains('pusa chetki')) return 'पूसा चेतकी मूली बीज';
      if (lower.contains('pusa katki')) return 'पूसा कतकी फूलगोभी बीज';
      if (lower.contains('golden acre')) return 'गोल्डन एकर पत्तागोभी बीज';
      if (lower.contains('poinsette')) return 'पॉइन्सेट खीरा बीज';
      if (lower.contains('kashi anupam')) return 'काशी अनुपम मिर्च बीज';
      if (lower.contains('bpt 5204') || lower.contains('sona masoori')) return 'बीपीटी 5204 सोना मसूरी धान बीज';
      if (lower.contains('hd 2967')) return 'एचडी 2967 गेहूं बीज';
      if (lower.contains('dekalb') || lower.contains('9108')) return 'डीकाल्ब 9108 संकर मक्का बीज';
      if (lower.contains('pant haritima')) return 'पंत हरितमा धनिया बीज';

      if (lower.contains('tomato')) return 'टमाटर के बीज';
      if (lower.contains('chilli') || lower.contains('chili')) return 'मिर्च के बीज';
      if (lower.contains('paddy') || lower.contains('rice')) return 'धान के बीज';
      if (lower.contains('wheat')) return 'गेहूं के बीज';
      if (lower.contains('maize') || lower.contains('corn')) return 'मक्का के बीज';
      if (lower.contains('onion')) return 'प्याज के बीज';
      if (lower.contains('cotton')) return 'कपास के बीज';
      if (lower.contains('carrot')) return 'गाजर के बीज';
      if (lower.contains('radish')) return 'मूली के बीज';
      if (lower.contains('cauliflower')) return 'फूलगोभी के बीज';
      if (lower.contains('cabbage')) return 'पत्तागोभी के बीज';
      if (lower.contains('cucumber')) return 'खीरा के बीज';
      if (lower.contains('coriander')) return 'धनिया के बीज';
    }

    return rawName;
  }

  /// Translates product category into active language
  static String translateCategory(String category) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (lang == 'English') return category;
    final lower = category.trim().toLowerCase();

    if (lang == 'ಕನ್ನಡ') {
      if (lower.contains('nitrogen')) return 'ಸಾರಜನಕ ಗೊಬ್ಬರ';
      if (lower.contains('phosphatic') || lower.contains('phosphate')) return 'ರಂಜಕ ಗೊಬ್ಬರ';
      if (lower.contains('complex')) return 'ಸಂಕೀರ್ಣ ಗೊಬ್ಬರ';
      if (lower.contains('potassic') || lower.contains('potash')) return 'ಪೊಟ್ಯಾಷ್ ಗೊಬ್ಬರ';
      if (lower.contains('micronutrient')) return 'ಸೂಕ್ಷ್ಮ ಪೋಷಕಾಂಶ';
      if (lower.contains('organic')) return 'ಸಾವಯವ ಗೊಬ್ಬರ';
      if (lower.contains('bio')) return 'ಜೈವಿಕ ಗೊಬ್ಬರ';
      if (lower.contains('secondary')) return 'ದ್ವಿತೀಯ ಪೋಷಕಾಂಶ';
      if (lower.contains('biocontrol')) return 'ಜೈವಿಕ ನಿಯಂತ್ರಣ';
      if (lower.contains('fungicide')) return 'ಶಿಲೀಂಧ್ರನಾಶಕ';
      if (lower.contains('insecticide')) return 'ಕೀಟನಾಶಕ';
      if (lower.contains('herbicide')) return 'ಕಳೆನಾಶಕ';
      if (lower.contains('vegetable')) return 'ತರಕಾರಿ ಬೀಜಗಳು';
      if (lower.contains('cereal')) return 'ಧಾನ್ಯ ಬೀಜಗಳು';
      if (lower.contains('pulse')) return 'ಕಾಳು ಬೀಜಗಳು';
      if (lower.contains('oilseed')) return 'ಎಣ್ಣೆಕಾಳು ಬೀಜಗಳು';
      return category;
    } else if (lang == 'हिंदी') {
      if (lower.contains('nitrogen')) return 'नाइट्रोजन उर्वरक';
      if (lower.contains('phosphatic') || lower.contains('phosphate')) return 'फॉस्फेटिक उर्वरक';
      if (lower.contains('complex')) return 'मिश्रित उर्वरक';
      if (lower.contains('potassic') || lower.contains('potash')) return 'पोटाश उर्वरक';
      if (lower.contains('micronutrient')) return 'सूक्ष्म पोषक तत्व';
      if (lower.contains('organic')) return 'जैविक खाद';
      if (lower.contains('bio')) return 'जैव उर्वरक';
      if (lower.contains('secondary')) return 'द्वितीयक पोषक तत्व';
      if (lower.contains('biocontrol')) return 'जैव नियंत्रण';
      if (lower.contains('fungicide')) return 'फफूंदनाशक';
      if (lower.contains('insecticide')) return 'कीटनाशक';
      return category;
    }
    return category;
  }

  /// Translates product brand into active language
  static String translateBrand(String brand) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (lang == 'English') return brand;
    final lower = brand.trim().toLowerCase();

    if (lang == 'ಕನ್ನಡ') {
      if (lower.contains('iffco')) return 'ಇಫ್ಕೋ (IFFCO)';
      if (lower.contains('kribhco')) return 'ಕ್ರಿಭ್ಕೋ (KRIBHCO)';
      if (lower.contains('mahadhan')) return 'ಮಹಾಧನ್';
      if (lower.contains('ipl')) return 'ಐಪಿಎಲ್ (IPL)';
      if (lower.contains('skv')) return 'ಎಸ್‌ಕೆವಿ (SKV)';
      if (lower.contains('krishi vikas')) return 'ಕೃಷಿ ವಿಕಾಸ್';
      if (lower.contains('bioagri')) return 'ಬಯೋ ಅಗ್ರಿ';
      if (lower.contains('organibloom')) return 'ಆರ್ಗ್ಯಾನಿ ಬ್ಲೂಮ್';
      if (lower.contains('agripure')) return 'ಅಗ್ರಿ ಪ್ಯೂರ್';
      if (lower.contains('agrilife')) return 'ಅಗ್ರಿಲೈಫ್';
      if (lower.contains('upl')) return 'ಯುಪಿಎಲ್ (UPL)';
      if (lower.contains('iihr')) return 'ಐಐಎಚ್‌ಆರ್ (IIHR)';
      if (lower.contains('iari')) return 'ಐಎಆರ್‌ಐ (IARI)';
      if (lower.contains('dogr')) return 'ಡಿಒಜಿಆರ್ (DOGR)';
      if (lower.contains('sakata')) return 'ಸಕಾಟಾ (Sakata)';
      if (lower.contains('namdhari')) return 'ನಾಮಧಾರಿ (Namdhari)';
      if (lower.contains('gbpuat') || lower.contains('pantnagar')) return 'ಪಂತನಗರ (GBPUAT)';
      if (lower.contains('syngenta')) return 'ಸಿಂಜೆಂಟಾ (Syngenta)';
      if (lower.contains('bayer')) return 'ಬೇಯರ್ (Bayer)';
      if (lower.contains('mahyco')) return 'ಮಹಿಕೋ (Mahyco)';
      if (lower.contains('smart farm')) return 'ಸ್ಮಾರ್ಟ್ ಫಾರ್ಮ್';
      if (lower.contains('fieldmaster')) return 'ಫೀಲ್ಡ್ ಮಾಸ್ಟರ್';
      if (lower.contains('govt')) return 'ಸರ್ಕಾರ ಅನುಮೋದಿತ';
      return brand;
    } else if (lang == 'हिंदी') {
      if (lower.contains('iffco')) return 'इफको (IFFCO)';
      if (lower.contains('kribhco')) return 'कृभको (KRIBHCO)';
      if (lower.contains('mahadhan')) return 'महाधन';
      if (lower.contains('ipl')) return 'आईपीएल';
      if (lower.contains('upl')) return 'यूपीएल';
      if (lower.contains('iihr')) return 'आईआईएचआर (IIHR)';
      if (lower.contains('iari')) return 'आईएआरआई (IARI)';
      if (lower.contains('dogr')) return 'डीओजीआर (DOGR)';
      if (lower.contains('sakata')) return 'सकाटा (Sakata)';
      if (lower.contains('namdhari')) return 'नामधारी (Namdhari)';
      if (lower.contains('gbpuat') || lower.contains('pantnagar')) return 'पंतनगर (GBPUAT)';
      if (lower.contains('smart farm')) return 'स्मार्ट फार्म';
      return brand;
    }
    return brand;
  }

  /// Translates quantity units into Kannada (e.g. "45 Kg" -> "೪೫ ಕೆಜಿ")
  static String translateQuantity(String qty) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (lang != 'ಕನ್ನಡ') return qty;
    return qty
        .replaceAll('Kg', 'ಕೆಜಿ')
        .replaceAll('kg', 'ಕೆಜಿ')
        .replaceAll('KG', 'ಕೆಜಿ')
        .replaceAll('L', 'ಲೀಟರ್')
        .replaceAll('l', 'ಲೀಟರ್')
        .replaceAll('ml', 'ಮಿ.ಲೀ')
        .replaceAll('ML', 'ಮಿ.ಲೀ')
        .replaceAll('g', 'ಗ್ರಾಂ')
        .replaceAll('G', 'ಗ್ರಾಂ');
  }

  /// Translates product description into active language
  static String translateDescription(String name, String desc) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (lang == 'English') return desc;
    final lower = name.toLowerCase();

    if (lang == 'ಕನ್ನಡ') {
      if (lower.contains('urea')) {
        return 'ಸಸ್ಯದ ಸೊಂಪಾದ ಬೆಳವಣಿಗೆ ಮತ್ತು ಕವಲೊಡೆಯುವಿಕೆಗೆ ಹೆಚ್ಚಿನ ಸಾರಜನಕ ಹೊಂದಿರುವ ರಸಗೊಬ್ಬರ.';
      }
      if (lower.contains('dap') || lower.contains('phosphate')) {
        return 'ಬೇರುಗಳ ಆಳವಾದ ಬೆಳವಣಿಗೆ ಮತ್ತು ಗಿಡದ ಆರಂಭಿಕ ಶಕ್ತಿಗೆ ಅಗತ್ಯವಾದ ರಂಜಕಯುಕ್ತ ಮೂಲ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('npk') || lower.contains('19-19-19')) {
        return 'ಹನಿ ನೀರಾವರಿ ಮತ್ತು ಎಲೆ ಸಿಂಪಡಣೆಗೆ ಶೇಕಡಾ ೧೦೦ ರಷ್ಟು ನೀರಿನಲ್ಲಿ ಕರಗುವ ಸಮತೋಲಿತ ಎನ್‌ಪಿಕೆ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('potash') || lower.contains('mop')) {
        return 'ಬರ ಸಹಿಷ್ಣುತೆ, ಕಾಳು ಕಟ್ಟುವಿಕೆ, ರೋಗನಿರೋಧಕ ಶಕ್ತಿ ಮತ್ತು ಹಣ್ಣಿನ ತೂಕವನ್ನು ಸುಧಾರಿಸುತ್ತದೆ.';
      }
      if (lower.contains('zinc')) {
        return 'ಭತ್ತದಲ್ಲಿ ಖೈರಾ ರೋಗವನ್ನು ನಿವಾರಿಸುತ್ತದೆ ಮತ್ತು ಮೆಕ್ಕೆಜೋಳ ಹಾಗೂ ಗೋಧಿಯಲ್ಲಿ ಹಳದಿ ರೋಗ ತಡೆಯುತ್ತದೆ.';
      }
      if (lower.contains('vermicompost')) {
        return 'ಉಪಯುಕ್ತ ಸೂಕ್ಷ್ಮಾಣುಜೀವಿಗಳು, ಹ್ಯೂಮಿಕ್ ಆಮ್ಲ ಮತ್ತು ಮಣ್ಣಿನ ಇಂಗಾಲದಿಂದ ಸಮೃದ್ಧವಾದ ಶುದ್ಧ ಎರೆಹುಳು ಗೊಬ್ಬರ.';
      }
      if (lower.contains('farmyard') || lower.contains('compost') || lower.contains('manure')) {
        return 'ಮಣ್ಣಿನ ತೇವಾಂಶ ಮತ್ತು ಫಲವತ್ತತೆಯನ್ನು ಪುನರುಜ್ಜೀವನಗೊಳಿಸುವ ಉತ್ತಮ ಕೊಳೆತ ಸಾವಯವ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('azospirillum')) {
        return 'ವಾತಾವರಣದ ಸಾರಜನಕವನ್ನು ಹೀರಿ ಗಿಡಗಳಿಗೆ ಒದಗಿಸುವ ನೈಸರ್ಗಿಕ ಜೈವಿಕ ಬ್ಯಾಕ್ಟೀರಿಯಾ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('bone')) {
        return 'ಉತ್ತಮ ಹೂಬಿಡುವಿಕೆ ಮತ್ತು ಕಾಯಿ ಕಟ್ಟಲು ನೈಸರ್ಗಿಕ ರಂಜಕ ಮತ್ತು ಕ್ಯಾಲ್ಸಿಯಂ ಒದಗಿಸುವ ಮೂಳೆ ಪುಡಿ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('epsom') || lower.contains('magnesium')) {
        return 'ಎಲೆಗಳ ಹಳದಿ ರೋಗವನ್ನು ಗುಣಪಡಿಸಿ, ಹಸಿರು ಕ್ಲೋರೋಫಿಲ್ ಅಂಶವನ್ನು ಹೆಚ್ಚಿಸುವ ಮೆಗ್ನೀಸಿಯಮ್ ಗೊಬ್ಬರ.';
      }
      if (lower.contains('trichoderma')) {
        return 'ಬೇರು ಕೊಳೆತ ಮತ್ತು ಸೊರಗು ರೋಗಗಳಿಂದ ಬೆಳೆಗಳನ್ನು ರಕ್ಷಿಸುವ ಉಪಯುಕ್ತ ಜೈವಿಕ ಶಿಲೀಂಧ್ರನಾಶಕ.';
      }
      if (lower.contains('saaf')) {
        return 'ಕಾರ್ಬೆಂಡಾಜಿಮ್ ಮತ್ತು ಮ್ಯಾಂಕೋಜೆಬ್ ಸಂಯುಕ್ತದ ಎಲೆ ಮತ್ತು ಬೀಜ ರಕ್ಷಕ ದ್ವಿಮುಖ ಶಿಲೀಂಧ್ರನಾಶಕ.';
      }

      // Seed descriptions in Kannada
      if (lower.contains('tomato')) {
        return 'ಹೆಚ್ಚು ಇಳುವರಿ ನೀಡುವ, ಬ್ಯಾಕ್ಟೀರಿಯಲ್ ಸೊರಗು ರೋಗ ನಿರೋಧಕ ಗುಣವುಳ್ಳ ಉತ್ತಮ ಗುಣಮಟ್ಟದ ಹೈಬ್ರಿಡ್ ಟೊಮೆಟೊ ಬೀಜಗಳು.';
      }
      if (lower.contains('okra') || lower.contains('bhindi')) {
        return 'ಹಳದಿ ಎಲೆ ನಂಜು ವೈರಸ್ (YVMV) ರೋಗ ನಿರೋಧಕ ಶಕ್ತಿಯುಳ್ಳ ಅಧಿಕ ಇಳುವರಿಯ ಬೆಂಡೆಕಾಯಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('onion')) {
        return 'ಖಾರಿಫ್ ಮತ್ತು ತಡ ಖಾರಿಫ್‌ಗೆ ಸೂಕ್ತವಾದ ಉತ್ತಮ ಆಕರ್ಷಕ ಕೆಂಪು ಬಣ್ಣದ ದೀರ್ಘಕಾಲಿಕ ಶೇಖರಣಾ ಈರುಳ್ಳಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('carrot')) {
        return 'ಸಿಹಿಯಾದ ರುಚಿ ಮತ್ತು ನಯವಾದ ಕಿತ್ತಳೆ ಬಣ್ಣದ ನೇರವಾದ ಬೇರುಗಳನ್ನು ನೀಡುವ ಸಿಲಿಂಡರಾಕಾರದ ಕ್ಯಾರೆಟ್ ಬೀಜಗಳು.';
      }
      if (lower.contains('radish')) {
        return 'ಬೇಸಿಗೆ ಮತ್ತು ಮಳೆಗಾಲಕ್ಕೆ ಸೂಕ್ತವಾದ, ಬಿಳಿ ಬಣ್ಣದ ಮಧ್ಯಮ ಖಾರವುಳ್ಳ ರಸಭರಿತ ಮೂಲಂಗಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('cauliflower')) {
        return 'ಸೆಪ್ಟೆಂಬರ್ ಕೊಯ್ಲಿಗೆ ಸೂಕ್ತವಾದ, ಬಿಳಿಯಾದ ದಟ್ಟ ಗಡ್ಡೆಗಳನ್ನು ರೂಪಿಸುವ ಆರಂಭಿಕ ಹೂಕೋಸು ಬೀಜಗಳು.';
      }
      if (lower.contains('cabbage')) {
        return 'ಬೇಗನೆ ಪಕ್ವವಾಗುವ, ಗಟ್ಟಿಯಾದ ದುಂಡಗಿನ ಹೆಡ್‌ಗಳನ್ನು ನೀಡುವ ಅಧಿಕ ಇಳುವರಿಯ ಎಲೆಕೋಸು ಬೀಜಗಳು.';
      }
      if (lower.contains('cucumber')) {
        return 'ಕಡು ಹಸಿರು ಸಿಪ್ಪೆ ಮತ್ತು ಗರಿಗರಿಯಾದ ರಸಭರಿತ ಸೌತೆಕಾಯಿಗಳನ್ನು ನೀಡುವ ರೋಗನಿರೋಧಕ ತಳಿ.';
      }
      if (lower.contains('chilli')) {
        return 'ಉತ್ತಮ ಖಾರ ಮತ್ತು ಎಲೆ ಮುದುಡು ರೋಗ ಸಹಿಷ್ಣುತೆ ಹೊಂದಿರುವ ಸಮೃದ್ಧ ಇಳುವರಿಯ ಮೆಣಸಿನಕಾಯಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('paddy') || lower.contains('rice')) {
        return 'ಉತ್ತಮ ಅಡುಗೆ ಗುಣಮಟ್ಟ ಮತ್ತು ರೋಗನಿರೋಧಕ ಶಕ್ತಿ ಹೊಂದಿರುವ ಅತ್ಯುತ್ತಮ ಪ್ರೀಮಿಯಂ ಸೋನಾ ಮಸೂರಿ ಭತ್ತದ ಬೀಜಗಳು.';
      }
      if (lower.contains('wheat')) {
        return 'ತುಕ್ಕು ರೋಗ ನಿರೋಧಕ ಮತ್ತು ಅಧಿಕ ಪ್ರೋಟೀನ್ ಹೊಂದಿರುವ ಚಪಾತಿ ತಯಾರಿಕೆಗೆ ಅತ್ಯುತ್ತಮವಾದ ಗೋಧಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('maize') || lower.contains('corn')) {
        return 'ದೊಡ್ಡ ತೆನೆಗಳು ಮತ್ತು ಅಧಿಕ ಕಾಳು ತೂಕ ನೀಡುವ ಬರ ಸಹಿಷ್ಣು ಹೈಬ್ರಿಡ್ ಮೆಕ್ಕೆಜೋಳ ಬೀಜಗಳು.';
      }
      if (lower.contains('coriander')) {
        return 'ತಡವಾಗಿ ಹೂಬಿಡುವ, ಆಹ್ಲಾದಕರ ಸುಗಂಧ ಮತ್ತು ಅಗಲವಾದ ಕಡು ಹಸಿರು ಎಲೆಗಳನ್ನು ಕೊಡುವ ಕೊತ್ತಂಬರಿ ಬೀಜಗಳು.';
      }
      if (lower.contains('brinjal')) {
        return 'ಬ್ಯಾಕ್ಟೀರಿಯಲ್ ಸೊರಗು ರೋಗ ನಿರೋಧಕ ನೇರಳೆ ಬಣ್ಣದ ಉದ್ದನೆಯ ಹಣ್ಣುಗಳನ್ನು ಬಿಡುವ ಬದನೆ ಬೀಜಗಳು.';
      }
      return desc;
    }
    return desc;
  }

  /// Translates suitable crops into Kannada
  static String translateSuitableCrops(String crops) {
    final lang = normalizeLanguage(currentLanguage.value);
    if (lang != 'ಕನ್ನಡ') return crops;
    final lower = crops.toLowerCase();
    if (lower.contains('all agricultural') || lower.contains('field crops')) return 'ಎಲ್ಲಾ ಕೃಷಿ ಬೆಳೆಗಳು';
    if (lower.contains('all crops') && lower.contains('kitchen')) return 'ಎಲ್ಲಾ ಬೆಳೆಗಳು ಮತ್ತು ಮನೆತೋಟ';
    if (lower.contains('all crops')) return 'ಎಲ್ಲಾ ಬೆಳೆಗಳು';
    return crops
        .replaceAll('Paddy', 'ಭತ್ತ')
        .replaceAll('Wheat', 'ಗೋಧಿ')
        .replaceAll('Maize', 'ಮೆಕ್ಕೆಜೋಳ')
        .replaceAll('Sugarcane', 'ಕಬ್ಬು')
        .replaceAll('Vegetables', 'ತರಕಾರಿಗಳು')
        .replaceAll('Fruits', 'ಹಣ್ಣುಗಳು')
        .replaceAll('Flowers', 'ಹೂವುಗಳು')
        .replaceAll('Potato', 'ಆಲೂಗಡ್ಡೆ')
        .replaceAll('Banana', 'ಬಾಳೆ')
        .replaceAll('Cotton', 'ಹತ್ತಿ')
        .replaceAll('Citrus', 'ನಿಂಬೆ')
        .replaceAll('Millets', 'ಸಿರಿಧಾನ್ಯಗಳು')
        .replaceAll('Pulses', 'ಕಾಳುಗಳು')
        .replaceAll('Chilli', 'ಮೆಣಸಿನಕಾಯಿ')
        .replaceAll('Tomato', 'ಟೊಮೆಟೊ')
        .replaceAll('Capsicum', 'ದಪ್ಪಮೆಣಸಿನಕಾಯಿ')
        .replaceAll('Groundnut', 'ಕಡಲೆಕಾಯಿ')
        .replaceAll('Roses', 'ಗುಲಾಬಿ')
        .replaceAll('Fruit trees', 'ಹಣ್ಣಿನ ಮರಗಳು');
  }
}

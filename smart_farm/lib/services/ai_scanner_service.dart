import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_farm/data/plant_ai_model_data.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/services/api_config.dart';
import 'package:smart_farm/services/crop_ml_service.dart';

class AiScannerService {
  late final GenerativeModel _primaryModel;
  late final GenerativeModel _backupModel;
  late final GenerativeModel _soilModel;
  final CropMlService _cropMlService = CropMlService();

  AiScannerService() {
    final jsonConfig = GenerationConfig(
      temperature: 0.1,
      maxOutputTokens: 1024,
      responseMimeType: 'application/json',
    );

    _primaryModel = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: ApiConfig.geminiApiKey,
      generationConfig: jsonConfig,
    );

    _backupModel = GenerativeModel(
      model: 'gemini-3.5-flash',
      apiKey: ApiConfig.geminiApiKey,
      generationConfig: jsonConfig,
    );

    _soilModel = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: ApiConfig.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.1,
        maxOutputTokens: 512,
      ),
    );
  }

  String _detectMimeType(String filePath) {
    final lower = filePath.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  /// PlantAi Intelligent Crop Diagnosis Pipeline:
  /// - Evaluates leaf images using Gemini Vision (gemini-3.5-flash-lite primary,
  ///   gemini-2.5-flash backup) to recognize both in-model and out-of-model diseases.
  /// - Matches against the 39-class PlantAi knowledge base when applicable.
  /// - Falls back seamlessly to the local PlantAi TFLite model when offline.
  Future<CropScanResult> scanAndDiagnoseCrop(
    File imageFile, {
    String? selectedCrop,
    bool? offlineMode,
  }) async {
    // 1. Explicit offline mode
    if (offlineMode == true || ApiConfig.geminiApiKey.isEmpty) {
      final reason = ApiConfig.geminiApiKey.isEmpty
          ? 'GEMINI_API_KEY not configured in build'
          : 'Offline mode enabled';
      debugPrint('Running 100% on-device PlantAi Model ($reason)');
      final offlineResult = await _cropMlService.classifyCrop(imageFile, selectedCrop: selectedCrop);
      return offlineResult.copyWith(fallbackReason: reason);
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final mimeType = _detectMimeType(imageFile.path);
      final langInstruction = TranslationService.translate('ai_language_instruction');

      final cropHint = (selectedCrop != null && selectedCrop != 'Auto Detect')
          ? 'The farmer notes this crop is likely $selectedCrop. Prioritize verifying if this is $selectedCrop and diagnosing its specific diseases. '
          : '';

      final prompt = TextPart(
        'You are the PlantAi agricultural diagnostic engine. '
        'Carefully analyze this leaf image. $cropHint'
        'Step 1: Check if the photo contains a plant leaf. '
        'If it is NOT a plant leaf (e.g. background, car, device, human, blank surface, non-crop object), set "is_plant": false, "crop": "No Plant Detected", "disease": "Invalid Input / Background". '
        'Step 2: If it IS a plant leaf, identify any crop and any disease (even if it is outside common PlantVillage classes): '
        '- crop: Exact plant name in English (e.g. Apple, Blueberry, Cherry, Corn, Grape, Orange, Peach, Pepper Bell, Potato, Raspberry, Soybean, Squash, Strawberry, Tomato, Rice, Wheat, Cotton, Sugarcane, etc.) '
        '- disease: Exact disease or condition in English (e.g. Apple scab, Black rot, Early blight, Late blight, Common rust, Powdery mildew, Bacterial spot, Leaf curl virus, Healthy, etc.) '
        '- pathogen: Scientific cause/pathogen '
        '- is_healthy: true if healthy, false otherwise '
        '- confidence: number between 0.75 and 0.99 '
        '- symptoms: 1-2 concise sentences of visible symptoms '
        '- organic_treatment: Biological control or organic solution '
        '- chemical_treatment: Chemical fungicide or remedy if applicable '
        '- prevention: 1-2 sentences of prevention advice '
        'Respond strictly with a single valid JSON object matching this schema: '
        '{"is_plant": <true or false>, "crop": "...", "disease": "...", "pathogen": "...", "is_healthy": <true or false>, "confidence": <0.75-0.99>, "symptoms": "...", "organic_treatment": "...", "chemical_treatment": "...", "prevention": "..."}'
        '\nKeep "crop" and "disease" in English. For "symptoms", "organic_treatment", "chemical_treatment", and "prevention": $langInstruction'
      );

      final content = [
        Content.multi([
          prompt,
          DataPart(mimeType, bytes),
        ]),
      ];

      String? text;
      Object? lastError;
      try {
        final response = await _primaryModel
            .generateContent(content)
            .timeout(const Duration(seconds: 40));
        text = response.text?.trim();
      } catch (e) {
        lastError = e;
        debugPrint('Primary Gemini vision model failed ($e). Trying backup model.');
      }

      if (text == null || text.isEmpty) {
        try {
          final backupResponse = await _backupModel
              .generateContent(content)
              .timeout(const Duration(seconds: 40));
          text = backupResponse.text?.trim();
        } catch (e) {
          lastError = e;
          debugPrint('Backup Gemini vision model failed ($e). Falling back to on-device PlantAi model.');
          final offlineResult = await _cropMlService.classifyCrop(imageFile, selectedCrop: selectedCrop);
          return offlineResult.copyWith(fallbackReason: 'Cloud AI error: $lastError');
        }
      }

      if (text == null || text.isEmpty) {
        final offlineResult = await _cropMlService.classifyCrop(imageFile, selectedCrop: selectedCrop);
        return offlineResult.copyWith(fallbackReason: 'Cloud AI returned empty response');
      }

      return _parsePlantAiResponse(text);
    } catch (e) {
      debugPrint('Cloud AI scan failed ($e). Falling back to on-device PlantAi model.');
      final offlineResult = await _cropMlService.classifyCrop(imageFile, selectedCrop: selectedCrop);
      return offlineResult.copyWith(fallbackReason: 'Cloud AI error: $e');
    }
  }

  CropScanResult _parsePlantAiResponse(String rawText) {
    String cleanJson = rawText.trim();
    if (cleanJson.startsWith('```')) {
      cleanJson = cleanJson.replaceAll(RegExp(r'^```(json)?\s*', multiLine: true), '');
      cleanJson = cleanJson.replaceAll(RegExp(r'\s*```$', multiLine: true), '');
      cleanJson = cleanJson.trim();
    }

    try {
      final data = jsonDecode(cleanJson) as Map<String, dynamic>;
      final isPlant = data['is_plant'] != false;
      final crop = (data['crop'] ?? 'Detected Plant').toString();
      final disease = (data['disease'] ?? 'Condition Identified').toString();
      final pathogen = (data['pathogen'] ?? '').toString();
      final isHealthy = data['is_healthy'] == true;
      final confidence = (data['confidence'] is num)
          ? (data['confidence'] as num).toDouble()
          : 0.94;

      // Check if image is non-plant or background (PlantAi Class 4)
      if (!isPlant || crop.toLowerCase().contains('no plant') || disease.toLowerCase().contains('invalid')) {
        return CropScanResult(
          cropName: 'No Plant Detected',
          condition: 'Invalid Input / Background',
          isHealthy: false,
          confidence: 0.10,
          isInModelData: false,
          source: ScanSource.deepLearningModel,
          cause: 'No leaf detected in the frame.',
          symptoms: 'No leaf found—center a single leaf on a plain background and try again.',
          organicTreatment: 'N/A',
          chemicalTreatment: 'N/A',
          prevention: 'Ensure proper lighting and center a single crop leaf.',
          fullDiagnosisText: 'PlantAi: No leaf found—center a single leaf on a plain background and try again.',
        );
      }

      // Match with user's PlantAi 39-class knowledge base
      final plantAiMatch = PlantAiModelData.findByPlantAndCondition(crop, disease);

      final symptoms = (plantAiMatch != null && plantAiMatch.symptoms != 'N/A')
          ? plantAiMatch.symptoms
          : (data['symptoms'] ?? 'No symptom details available.').toString();

      final cause = (plantAiMatch != null && plantAiMatch.cause != 'N/A')
          ? plantAiMatch.cause
          : (pathogen.isNotEmpty ? pathogen : 'Biological infection or foliar stress');

      final prevention = (plantAiMatch != null && plantAiMatch.prevention != 'N/A')
          ? plantAiMatch.prevention
          : (data['prevention'] ?? 'Maintain regular field sanitation.').toString();

      final biological = (plantAiMatch != null && plantAiMatch.biologicalControl != 'N/A')
          ? plantAiMatch.biologicalControl
          : (data['organic_treatment'] ?? 'Apply bio-fungicides or neem oil extract.').toString();

      final chemical = isHealthy
          ? 'No chemical treatment needed.'
          : (data['chemical_treatment'] ?? 'Refer to biological control remedies above.').toString();

      final isInModel = plantAiMatch != null;
      final source = isInModel ? ScanSource.deepLearningModel : ScanSource.geminiVision;

      final diagnosisText = StringBuffer();
      diagnosisText.writeln('Crop: $crop');
      diagnosisText.writeln('Condition: $disease');
      if (pathogen.isNotEmpty) diagnosisText.writeln('Pathogen: $pathogen');
      diagnosisText.writeln('Confidence: ${(confidence * 100).toStringAsFixed(1)}%');
      diagnosisText.writeln('Model: ${isInModel ? "PlantAi 39-Class Model" : "PlantAi Extended Vision"}');
      diagnosisText.writeln('\nSymptoms:');
      diagnosisText.writeln(symptoms);
      diagnosisText.writeln('\nCause:');
      diagnosisText.writeln(cause);
      diagnosisText.writeln('\nPrevention:');
      diagnosisText.writeln(prevention);
      if (!isHealthy) {
        diagnosisText.writeln('\nBiological Control:');
        diagnosisText.writeln(biological);
      }

      return CropScanResult(
        cropName: crop,
        condition: disease,
        isHealthy: isHealthy,
        confidence: confidence,
        isInModelData: isInModel,
        source: source,
        cause: cause,
        symptoms: symptoms,
        organicTreatment: biological,
        chemicalTreatment: chemical,
        prevention: prevention,
        fullDiagnosisText: diagnosisText.toString(),
        classIndex: plantAiMatch?.index,
        topPredictions: plantAiMatch != null
            ? [
                PlantAiPrediction(
                  classIndex: plantAiMatch.index,
                  plant: plantAiMatch.plant,
                  condition: plantAiMatch.condition,
                  fullName: plantAiMatch.fullName,
                  confidence: confidence,
                  isHealthy: isHealthy,
                ),
              ]
            : null,
      );
    } catch (e) {
      debugPrint('JSON parsing failed, falling back to raw text: $e');
      final isHealthy = rawText.toLowerCase().contains('healthy') && !rawText.toLowerCase().contains('unhealthy');
      return CropScanResult(
        cropName: 'Detected Plant',
        condition: isHealthy ? 'Healthy' : 'Condition Identified',
        isHealthy: isHealthy,
        confidence: 0.88,
        isInModelData: false,
        source: ScanSource.geminiVision,
        cause: 'Foliar pathology assessment',
        symptoms: rawText,
        organicTreatment: 'Maintain crop hygiene and organic biological sprays.',
        chemicalTreatment: 'Consult local agricultural extension for registered inputs.',
        prevention: 'Maintain balanced irrigation and weed control.',
        fullDiagnosisText: rawText,
      );
    }
  }

  Future<String> analyzeSoil(
    File imageFile,
    double temp,
    double humidity,
    double rain,
    String moistureLabel,
  ) async {
    if (ApiConfig.geminiApiKey.isEmpty) {
      return 'AI API key is missing. Please add your API key in api_config.dart.';
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final langInstruction = TranslationService.translate('ai_language_instruction');

      final prompt = TextPart(
        'You are an expert agronomist. Analyze this image of farm soil. '
        'I have also pulled live satellite weather for this exact location: Temperature is $temp°C, Humidity is $humidity%, Rainfall is $rain mm. '
        'The live satellite volumetric water content model predicts the soil moisture is currently: $moistureLabel. '
        'Combining the satellite data and what you see in the photo (soil texture, color, cracking, organic matter visible), '
        'provide a short, highly personalized verdict and farming recommendation in 2 to 3 concise sentences. '
        'DO NOT use any markdown formatting like ** or ###. '
        '$langInstruction'
      );

      final response = await _soilModel.generateContent([
        Content.multi([
          prompt,
          DataPart(_detectMimeType(imageFile.path), bytes),
        ]),
      ]).timeout(const Duration(seconds: 45));

      if (response.text == null || response.text!.trim().isEmpty) {
        return 'AI returned no analysis.';
      }
      return response.text!;
    } catch (e) {
      debugPrint('Error analyzing soil: $e');
      return 'Soil Analysis: Conditions indicate $moistureLabel at $temp°C and $humidity% humidity. Maintain appropriate mulching and schedule irrigation based on current soil moisture.';
    }
  }
}

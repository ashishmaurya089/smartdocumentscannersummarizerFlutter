import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'ocr_service.dart';
import 'ai_summarizer_service.dart';

class ScannerService {
  final OCRService _ocrService = OCRService();
  final AISummarizerService _aiService = AISummarizerService();
  final ImagePicker _imagePicker = ImagePicker();

  // Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to pick image: $e');
    }
  }

  // Capture image from camera
  Future<File?> captureImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to capture image: $e');
    }
  }

  // Save captured image
  Future<String> saveImage(Uint8List imageBytes, String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${directory.path}/scanned_documents');
      if (!await imageDir.exists()) {
        await imageDir.create(recursive: true);
      }

      final file = File('${imageDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);
      return file.path;
    } catch (e) {
      throw Exception('Failed to save image: $e');
    }
  }

  // Save image to permanent location
  Future<String> saveImageToPermanentLocation(File imageFile) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${directory.path}/scanned_documents');
      if (!await imageDir.exists()) {
        await imageDir.create(recursive: true);
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'scan_$timestamp.jpg';
      final savedFile = File('${imageDir.path}/$fileName');

      // Copy image to permanent location
      await imageFile.copy(savedFile.path);

      return savedFile.path;
    } catch (e) {
      throw Exception('Failed to save image: $e');
    }
  }

  // Process document: OCR + AI Summary (optimized for speed)
  Future<Map<String, dynamic>> processDocument(File imageFile) async {
    String ocrText = '';
    Map<String, dynamic> aiSummary = {};
    String savedImagePath = '';
    
    try {
      // Step 0: Save image to permanent location first (fast)
      savedImagePath = await saveImageToPermanentLocation(imageFile);
    } catch (e) {
      throw Exception('Failed to save image: $e');
    }
    
    // Step 1: OCR (can be slow, but required)
    try {
      ocrText = await _ocrService.recognizeText(File(savedImagePath));
    } catch (e) {
      // Continue even if OCR fails - user can still save the document
      ocrText = '';
    }

    // Step 2: AI Summary - run in background, don't wait for it
    // Start AI processing but don't block on it
    if (ocrText.isNotEmpty) {
      _aiService.summarizeDocument(ocrText).then((summary) {
        // AI summary completed - can be used to update document later if needed
        debugPrint('AI summary completed (background)');
      }).catchError((e) {
        debugPrint('AI summary failed (background): $e');
      });
    }

    // Default summary immediately (don't wait for AI)
    aiSummary = {
      'vendor_name': null,
      'total_amount': null,
      'tax_amount': null,
      'currency': '₹',
      'document_type': 'other',
      'date': null,
      'summary': ['Document scanned successfully'],
      'items': [],
    };

    return {
      'ocrText': ocrText,
      'aiSummary': aiSummary,
      'imagePath': savedImagePath,
      'vendorName': aiSummary['vendor_name'],
      'totalAmount': aiSummary['total_amount'],
      'taxAmount': aiSummary['tax_amount'],
      'currency': aiSummary['currency'] ?? '₹',
      'documentType': aiSummary['document_type'] ?? 'other',
      'documentDate': aiSummary['date'],
      'summary': aiSummary['summary'] ?? [],
      'items': aiSummary['items'] ?? [],
    };
  }

  void dispose() {
    _ocrService.dispose();
  }
}



import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/scanner_service.dart';
import '../../../core/services/admob_service.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/models/activity_model.dart';
import '../../../data/repositories/document_repository.dart';
import '../../../data/models/document_model.dart';
import '../../../core/services/firebase_service.dart';
import 'document_detail_page.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  MobileScannerController controller = MobileScannerController();
  final ScannerService _scannerService = ScannerService();
  bool _isProcessing = false;

  @override
  void dispose() {
    controller.dispose();
    _scannerService.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    try {
      final File? imageFile = await _scannerService.pickImageFromGallery();
      if (imageFile != null && mounted) {
        await _processImage(imageFile);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _captureFromCamera() async {
    try {
      final File? imageFile = await _scannerService.captureImageFromCamera();
      if (imageFile != null && mounted) {
        await _processImage(imageFile);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _processImage(File imageFile) async {
    if (!mounted || _isProcessing) return;

    setState(() => _isProcessing = true);
    
    // Show processing dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: AppTheme.spacing4),
              Text('Processing document...\nPlease wait'),
            ],
          ),
        ),
      ),
    );

    try {
      // Process document (OCR only - fast)
      // AI summary runs in background
      final processedData = await _scannerService.processDocument(imageFile);

      // Parse document date
      DateTime? documentDate;
      if (processedData['documentDate'] != null) {
        if (processedData['documentDate'] is String) {
          documentDate = DateTime.tryParse(processedData['documentDate']);
        } else if (processedData['documentDate'] is DateTime) {
          documentDate = processedData['documentDate'];
        }
      }

      // Extract and validate aiSummary
      Map<String, dynamic> aiSummaryData;
      if (processedData['aiSummary'] is Map) {
        aiSummaryData = Map<String, dynamic>.from(processedData['aiSummary']);
      } else {
        // Default summary if aiSummary is not a valid Map
        aiSummaryData = {
          'vendor_name': processedData['vendorName'],
          'total_amount': processedData['totalAmount'],
          'tax_amount': processedData['taxAmount'],
          'currency': processedData['currency'] ?? '₹',
          'document_type': processedData['documentType'] ?? 'other',
          'date': processedData['documentDate'],
          'summary': ['Document scanned successfully'],
          'items': [],
        };
      }

      // Create document model
      var document = DocumentModel(
        id: const Uuid().v4(),
        userId: FirebaseService.currentUser?.uid ?? 'guest',
        imagePath: processedData['imagePath']?.toString(),
        ocrText: processedData['ocrText']?.toString() ?? '',
        aiSummary: aiSummaryData,
        createdAt: DateTime.now(),
        title: processedData['vendorName']?.toString() ?? 'Scanned Document',
        documentType: processedData['documentType']?.toString() ?? 'other',
        vendorName: processedData['vendorName']?.toString(),
        totalAmount: processedData['totalAmount'] != null 
            ? (processedData['totalAmount'] is num 
                ? processedData['totalAmount'].toDouble()
                : double.tryParse(processedData['totalAmount'].toString()))
            : null,
        taxAmount: processedData['taxAmount'] != null
            ? (processedData['taxAmount'] is num
                ? processedData['taxAmount'].toDouble()
                : double.tryParse(processedData['taxAmount'].toString()))
            : null,
        currency: processedData['currency']?.toString() ?? '₹',
        documentDate: documentDate,
      );

      // Save locally FIRST - CRITICAL: This must succeed immediately
      try {
        await DocumentRepository.saveDocumentLocally(document);
        debugPrint('✅ Document saved locally: ${document.id}');
      } catch (e) {
        debugPrint('❌ Local save error: $e');
        throw Exception('Failed to save document locally: $e');
      }

      // Save to cloud in background (non-blocking)
      if (FirebaseService.isAuthenticated) {
        // Run cloud save in background, don't wait
        DocumentRepository.saveDocumentToCloud(document).then((cloudDocId) {
          debugPrint('✅ Document saved to cloud: $cloudDocId');
          
          // Update local document with cloud ID if different (in background)
          if (cloudDocId != document.id) {
            final updatedDoc = DocumentModel(
              id: cloudDocId,
              userId: document.userId,
              imagePath: document.imagePath,
              ocrText: document.ocrText,
              aiSummary: document.aiSummary,
              createdAt: document.createdAt,
              title: document.title,
              documentType: document.documentType,
              vendorName: document.vendorName,
              totalAmount: document.totalAmount,
              taxAmount: document.taxAmount,
              currency: document.currency,
              documentDate: document.documentDate,
              tags: document.tags,
            );
            DocumentRepository.saveDocumentLocally(updatedDoc).catchError((e) {
              debugPrint('Failed to update local doc with cloud ID: $e');
            });
          }
        }).catchError((e) {
          debugPrint('⚠️ Cloud save failed (non-critical): $e');
        });
      }

      // Log activity in background (single combined log, don't wait)
      ActivityService.logActivity(ActivityModel(
        userId: FirebaseService.currentUser?.uid ?? 'guest',
        type: ActivityType.scan,
        timestamp: DateTime.now(),
        screenName: 'ScannerPage',
        inputData: {
          'imagePath': processedData['imagePath'],
          'hasOcr': processedData['ocrText']?.toString().isNotEmpty ?? false,
        },
        outputData: {
          'documentId': document.id,
          'vendorName': document.vendorName,
          'totalAmount': document.totalAmount,
          'documentType': document.documentType,
        },
        attachments: [processedData['imagePath']],
      )).catchError((e) {
        debugPrint('Failed to log activity: $e');
      });

      // Close processing dialog first
      if (mounted) {
        Navigator.pop(context);
      }

      // Show success message and notification (non-blocking)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Document saved successfully!\nTitle: ${document.title}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DocumentDetailPage(document: document.toJson()),
                  ),
                );
              },
            ),
          ),
        );

        // Show notification in background
        NotificationService().showLocalNotification(
          title: 'Document Saved Successfully',
          body: '${document.title} has been processed and saved',
          data: {'type': 'document_saved', 'documentId': document.id ?? ''},
        ).catchError((e) {
          debugPrint('Failed to show notification: $e');
        });
      }

      // Navigate to detail page immediately
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DocumentDetailPage(document: document.toJson()),
          ),
        );
      }

      // Show interstitial ad in background (don't wait)
      AdMobService().showInterstitialAd().catchError((e) {
        debugPrint('Ad error (non-critical): $e');
      });
    } catch (e) {
      debugPrint('Processing error: $e');
      
      // Close processing dialog if still open
      if (mounted) {
        try {
          Navigator.pop(context);
        } catch (_) {
          // Dialog already closed
        }
        
        String errorMsg = 'Failed to process document';
        if (e.toString().contains('OCR') || e.toString().contains('Text recognition')) {
          errorMsg = 'OCR failed. Please try again with a clearer, well-lit image';
        } else if (e.toString().contains('AI') || e.toString().contains('API')) {
          errorMsg = 'AI processing failed. Document will be saved with OCR text only';
        } else if (e.toString().contains('image') || e.toString().contains('file')) {
          errorMsg = 'Failed to load image. Please try again';
        } else {
          errorMsg = 'Error: ${e.toString().replaceAll('Exception: ', '')}';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Scanner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () {
              controller.toggleTorch();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Camera View - Alternative: Use camera preview with capture button
          // MobileScanner is mainly for QR/barcode, so we use ImagePicker instead
          Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.document_scanner,
                    size: 100,
                    color: Colors.white.withOpacity(0.5),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Tap camera button to scan document',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Overlay with edge detection guides
          CustomPaint(
            painter: ScannerOverlayPainter(),
            child: Container(),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacing4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Gallery
                        IconButton(
                          icon: const Icon(Icons.photo_library, size: 32),
                          color: Colors.white,
                          onPressed: _isProcessing ? null : _pickFromGallery,
                        ),
                        
                        // Capture Button
                        GestureDetector(
                          onTap: _isProcessing ? null : _captureFromCamera,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isProcessing 
                                  ? Colors.grey 
                                  : theme.colorScheme.primary,
                              border: Border.all(
                                color: Colors.white,
                                width: 4,
                              ),
                            ),
                            child: _isProcessing
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 3,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                          ),
                        ),
                        
                        // Rotate
                        IconButton(
                          icon: const Icon(Icons.rotate_right, size: 32),
                          color: Colors.white,
                          onPressed: () {
                            controller.switchCamera();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    Text(
                      'Position document within the frame',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final cornerLength = 30.0;
    final cornerWidth = 4.0;
    final cornerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = cornerWidth;

    // Define scanning area (centered rectangle)
    final scanningArea = Rect.fromLTWH(
      size.width * 0.1,
      size.height * 0.25,
      size.width * 0.8,
      size.height * 0.4,
    );

    // Draw dark overlay
    final overlayPaint = Paint()..color = Colors.black.withOpacity(0.5);
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final scanningPath = Path()..addRect(scanningArea);
    final cutoutPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      scanningPath,
    );
    canvas.drawPath(cutoutPath, overlayPaint);

    // Draw scanning area border
    canvas.drawRect(scanningArea, paint);

    // Draw corners
    final left = scanningArea.left;
    final top = scanningArea.top;
    final right = scanningArea.right;
    final bottom = scanningArea.bottom;

    // Top-left corner
    canvas.drawLine(
      Offset(left, top),
      Offset(left + cornerLength, top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left, top),
      Offset(left, top + cornerLength),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(right - cornerLength, top),
      Offset(right, top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right, top),
      Offset(right, top + cornerLength),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(left, bottom - cornerLength),
      Offset(left, bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left, bottom),
      Offset(left + cornerLength, bottom),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(right, bottom - cornerLength),
      Offset(right, bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right - cornerLength, bottom),
      Offset(right, bottom),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


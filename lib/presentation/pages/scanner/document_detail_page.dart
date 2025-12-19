import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/pdf_service.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/models/activity_model.dart';
import '../../../data/repositories/document_repository.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/admob_service.dart';

class DocumentDetailPage extends ConsumerStatefulWidget {
  final Map<String, dynamic> document;

  const DocumentDetailPage({
    super.key,
    required this.document,
  });

  @override
  ConsumerState<DocumentDetailPage> createState() => 
      _DocumentDetailPageState();
}

class _DocumentDetailPageState extends ConsumerState<DocumentDetailPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = widget.document;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () async {
              try {
                final pdfService = PDFService();
                final isPremium = false;
                final pdfFile = await pdfService.generateDocumentPDF(
                  document: widget.document,
                  isPremium: isPremium,
                );
                await pdfService.sharePDF(pdfFile);
                
                // Log PDF export activity
                await ActivityService.logActivity(ActivityModel(
                  userId: FirebaseService.currentUser?.uid ?? 'guest',
                  type: ActivityType.pdfExport,
                  timestamp: DateTime.now(),
                  screenName: 'DocumentDetailPage',
                  inputData: {
                    'documentId': widget.document['id'],
                    'documentTitle': widget.document['title'],
                  },
                  outputData: {
                    'pdfPath': pdfFile.path,
                  },
                  attachments: [pdfFile.path],
                ));
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to share: ${e.toString()}')),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Document?'),
                  content: const Text('Are you sure you want to delete this document?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );

              if (confirm == true && widget.document['id'] != null) {
                  try {
                    final docId = widget.document['id'];
                    await DocumentRepository.deleteDocument(docId);
                    
                    // Log delete activity
                    await ActivityService.logActivity(ActivityModel(
                      userId: FirebaseService.currentUser?.uid ?? 'guest',
                      type: ActivityType.other,
                      timestamp: DateTime.now(),
                      screenName: 'DocumentDetailPage',
                      inputData: {
                        'action': 'delete_document',
                        'documentId': docId,
                      },
                      outputData: {},
                    ));
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Document deleted'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to delete: ${e.toString()}')),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacing4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Document Image
            if (doc['imagePath'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(doc['imagePath']),
                  width: double.infinity,
                  height: 300,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 300,
                      color: Colors.grey[300],
                      child: const Icon(Icons.image_not_supported, size: 64),
                    );
                  },
                ),
              ),
            const SizedBox(height: AppTheme.spacing4),

            // Summary Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Summary',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    if (doc['summary'] != null)
                      ...(doc['summary'] as List).map((point) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTheme.spacing2,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• '),
                                Expanded(child: Text(point.toString())),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),

            // Details Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Details',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing4),
                    _buildDetailRow(
                      theme,
                      'Vendor',
                      doc['vendorName'] ?? 'N/A',
                    ),
                    _buildDetailRow(
                      theme,
                      'Date',
                      doc['date'] ?? 'N/A',
                    ),
                    _buildDetailRow(
                      theme,
                      'Total Amount',
                      doc['totalAmount'] != null
                          ? '${doc['currency'] ?? '₹'} ${doc['totalAmount']}'
                          : 'N/A',
                    ),
                    _buildDetailRow(
                      theme,
                      'Tax Amount',
                      doc['taxAmount'] != null
                          ? '${doc['currency'] ?? '₹'} ${doc['taxAmount']}'
                          : 'N/A',
                    ),
                    _buildDetailRow(
                      theme,
                      'Document Type',
                      doc['documentType'] ?? 'Other',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),

            // OCR Text Card
            if (doc['ocrText'] != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spacing4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Extracted Text',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacing2),
                      Text(
                        doc['ocrText'],
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: AppTheme.spacing4),

            // Action Buttons
              Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final pdfService = PDFService();
                        final isPremium = false;
                        final pdfFile = await pdfService.generateDocumentPDF(
                          document: widget.document,
                          isPremium: isPremium,
                        );
                        await pdfService.sharePDF(pdfFile);
                        
                        // Log PDF export activity
                        await ActivityService.logActivity(ActivityModel(
                          userId: FirebaseService.currentUser?.uid ?? 'guest',
                          type: ActivityType.pdfExport,
                          timestamp: DateTime.now(),
                          screenName: 'DocumentDetailPage',
                          inputData: {
                            'documentId': widget.document['id'],
                            'documentTitle': widget.document['title'],
                          },
                          outputData: {
                            'pdfPath': pdfFile.path,
                          },
                          attachments: [pdfFile.path],
                        ));
                        
                        await AdMobService().showInterstitialAd();
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed: ${e.toString()}')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Export PDF'),
                  ),
                ),
                const SizedBox(width: AppTheme.spacing2),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Navigate to expense form with pre-filled data
                      Navigator.pushNamed(
                        context,
                        '/expense-form',
                        arguments: {
                          'amount': widget.document['totalAmount'] ?? 0,
                          'category': 'Other',
                          'notes': 'From scanned document',
                        },
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add to Expenses'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacing2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


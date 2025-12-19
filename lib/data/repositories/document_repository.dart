import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/firebase_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/hive_helper.dart';
import '../models/document_model.dart';

class DocumentRepository {
  // Save document locally
  static Future<void> saveDocumentLocally(DocumentModel document) async {
    try {
      // Ensure Hive boxes are initialized and open
      try {
        await HiveHelper.init();
      } catch (e) {
        // Already initialized, continue
      }

      try {
        await HiveHelper.openBoxes();
      } catch (e) {
        throw Exception('Failed to open Hive boxes: $e');
      }

      // Validate document before saving
      if (document.imagePath == null || document.imagePath!.isEmpty) {
        throw Exception('Document image path is required');
      }

      final docData = document.toJson();

      // Ensure id is present
      if (docData['id'] == null || docData['id'].toString().isEmpty) {
        docData['id'] =
            document.id ?? DateTime.now().millisecondsSinceEpoch.toString();
      }

      // Ensure aiSummary is a valid Map
      if (docData['aiSummary'] == null || docData['aiSummary'] is! Map) {
        docData['aiSummary'] = {
          'summary': ['Document scanned'],
          'items': [],
          'document_type': 'other',
        };
      }

      // Ensure createdAt is a valid string
      if (docData['createdAt'] == null || docData['createdAt'] is! String) {
        docData['createdAt'] = DateTime.now().toIso8601String();
      }

      if (FirebaseService.isAuthenticated) {
        // Save to user box
        try {
          if (!Hive.isBoxOpen(HiveHelper.userBoxName)) {
            await HiveHelper.openBoxes();
          }

          final userBox = HiveHelper.userBox;
          final existingDocsRaw = userBox.get(
            'documents',
            defaultValue: <dynamic>[],
          );

          // Convert to proper type - handle Map<dynamic, dynamic>
          final List<Map<String, dynamic>> documents = existingDocsRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();

          // Check if document already exists
          final existingIndex = documents.indexWhere(
            (d) => d['id'] == docData['id'],
          );
          if (existingIndex >= 0) {
            documents[existingIndex] = docData;
          } else {
            documents.add(docData);
          }

          await userBox.put('documents', documents);
        } catch (e) {
          throw Exception('Failed to save to user box: $e');
        }
      } else {
        // Save to guest box
        try {
          if (!Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            await HiveHelper.openBoxes();
          }

          final guestBox = HiveHelper.guestBox;
          final existingDocsRaw = guestBox.get(
            'documents',
            defaultValue: <dynamic>[],
          );

          // Convert to proper type - handle Map<dynamic, dynamic>
          final List<Map<String, dynamic>> documents = existingDocsRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();

          // Check if document already exists
          final existingIndex = documents.indexWhere(
            (d) => d['id'] == docData['id'],
          );
          if (existingIndex >= 0) {
            documents[existingIndex] = docData;
          } else {
            documents.add(docData);
          }

          await guestBox.put('documents', documents);
        } catch (e) {
          throw Exception('Failed to save to guest box: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to save document locally: $e');
    }
  }

  // Save document to Firestore
  static Future<String> saveDocumentToCloud(DocumentModel document) async {
    try {
      if (!FirebaseService.isAuthenticated) {
        throw Exception('User not authenticated');
      }

      final userId = FirebaseService.currentUser!.uid;
      final docData = {
        ...document.toJson(),
        'userId': userId,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Use existing document ID if available, otherwise create new
      DocumentReference docRef;
      if (document.id != null && document.id!.isNotEmpty) {
        // Check if document already exists in Firestore
        final existingDoc = await FirebaseService.firestore
            .collection(AppConstants.documentsCollection)
            .doc(document.id!)
            .get();
        
        if (existingDoc.exists) {
          // Update existing document
          docRef = FirebaseService.firestore
              .collection(AppConstants.documentsCollection)
              .doc(document.id!);
          await docRef.update({
            ...docData,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          // Create with existing ID
          docRef = FirebaseService.firestore
              .collection(AppConstants.documentsCollection)
              .doc(document.id!);
          await docRef.set(docData);
        }
      } else {
        // Create new document with auto-generated ID
        docRef = await FirebaseService.firestore
            .collection(AppConstants.documentsCollection)
            .add(docData);
      }

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to save document to cloud: $e');
    }
  }

  // Get all documents (local + cloud)
  static Future<List<DocumentModel>> getAllDocuments() async {
    final List<DocumentModel> documents = [];
    final Set<String> seenIds = {}; // Track IDs to avoid duplicates
    final Map<String, DocumentModel> documentsByImagePath = {}; // Track by image path for better deduplication

    try {
      // Get from local storage first
      if (FirebaseService.isAuthenticated) {
        try {
          if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
            final userBox = HiveHelper.userBox;
            final existingDocsRaw = userBox.get(
              'documents',
              defaultValue: <dynamic>[],
            );

            // Convert to proper type - handle Map<dynamic, dynamic>
            final List<Map<String, dynamic>> localDocs = existingDocsRaw
                .map<Map<String, dynamic>>((item) {
                  if (item is Map) {
                    return Map<String, dynamic>.from(item);
                  }
                  return <String, dynamic>{};
                })
                .where((Map<String, dynamic> item) => item.isNotEmpty)
                .toList();

            for (var docData in localDocs) {
              try {
                final doc = DocumentModel.fromJson(docData);
                if (doc.id != null && !seenIds.contains(doc.id)) {
                  documents.add(doc);
                  seenIds.add(doc.id!);
                  
                  // Track by image path for deduplication
                  if (doc.imagePath != null && doc.imagePath!.isNotEmpty) {
                    documentsByImagePath[doc.imagePath!] = doc;
                  }
                }
              } catch (e) {
                // Skip invalid documents
                continue;
              }
            }
          }
        } catch (e) {
          // Continue with empty list if local read fails
        }
      } else {
        try {
          final guestDocs = HiveHelper.getGuestDocuments();
          for (var docData in guestDocs) {
            try {
              // getGuestDocuments already returns Map<String, dynamic>
              final doc = DocumentModel.fromJson(docData);
              if (doc.id != null && !seenIds.contains(doc.id)) {
                documents.add(doc);
                seenIds.add(doc.id!);
                
                // Track by image path for deduplication
                if (doc.imagePath != null && doc.imagePath!.isNotEmpty) {
                  documentsByImagePath[doc.imagePath!] = doc;
                }
              }
            } catch (e) {
              continue;
            }
          }
        } catch (e) {
          // Continue with empty list
        }
      }

      // Get from Firestore if authenticated
      if (FirebaseService.isAuthenticated) {
        try {
          final userId = FirebaseService.currentUser!.uid;
          final snapshot = await FirebaseService.firestore
              .collection(AppConstants.documentsCollection)
              .where('userId', isEqualTo: userId)
              .orderBy('createdAt', descending: true)
              .limit(100)
              .get();

          for (var docSnap in snapshot.docs) {
            try {
              final data = docSnap.data();
              final firestoreId = docSnap.id;
              data['id'] = firestoreId;
              final cloudDoc = DocumentModel.fromJson(data);

              // Check if we already have this document by ID
              if (cloudDoc.id != null && seenIds.contains(cloudDoc.id)) {
                // Document already exists, skip
                continue;
              }

              // Check if we have a document with the same image path (better deduplication)
              if (cloudDoc.imagePath != null && 
                  cloudDoc.imagePath!.isNotEmpty &&
                  documentsByImagePath.containsKey(cloudDoc.imagePath!)) {
                // We have a local document with the same image path
                // Update the local document's ID to match Firestore ID and use cloud version
                final existingDoc = documentsByImagePath[cloudDoc.imagePath!];
                if (existingDoc != null) {
                  final existingDocId = existingDoc.id;
                  if (existingDocId != null) {
                    final existingIndex = documents.indexWhere((d) => d.id == existingDocId);
                    if (existingIndex >= 0) {
                      // Replace local version with cloud version (more up-to-date)
                      documents[existingIndex] = cloudDoc;
                      seenIds.remove(existingDocId);
                      final cloudDocId = cloudDoc.id;
                      if (cloudDocId != null) {
                        seenIds.add(cloudDocId);
                      }
                    }
                  }
                }
                continue;
              }

              // New document, add it
              if (cloudDoc.id != null) {
                documents.add(cloudDoc);
                seenIds.add(cloudDoc.id!);
                
                // Track by image path
                if (cloudDoc.imagePath != null && cloudDoc.imagePath!.isNotEmpty) {
                  documentsByImagePath[cloudDoc.imagePath!] = cloudDoc;
                }

                // Also save to local if not exists
                await saveDocumentLocally(cloudDoc);
              }
            } catch (e) {
              continue;
            }
          }
        } catch (e) {
          // Continue with local documents even if cloud fails
        }
      }

      // Final deduplication pass: remove any remaining duplicates by ID
      final Map<String, DocumentModel> uniqueDocuments = {};
      for (var doc in documents) {
        final docId = doc.id;
        if (docId != null && docId.isNotEmpty) {
          // If we already have a document with this ID, keep the one with more complete data
          if (uniqueDocuments.containsKey(docId)) {
            final existing = uniqueDocuments[docId]!;
            // Prefer document with more complete data (has imagePath, ocrText, etc.)
            final hasImagePath = doc.imagePath?.isNotEmpty ?? false;
            final hasOcrText = doc.ocrText.isNotEmpty;
            final existingHasOcrText = existing.ocrText.isNotEmpty;
            
            if (hasImagePath || (hasOcrText && !existingHasOcrText)) {
              uniqueDocuments[docId] = doc;
            }
          } else {
            uniqueDocuments[docId] = doc;
          }
        }
      }

      // Convert back to list and sort by creation date
      final finalDocuments = uniqueDocuments.values.toList();
      finalDocuments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return finalDocuments;
    } catch (e) {
      // Return what we have
    }

    return documents;
  }

  // Delete document
  static Future<void> deleteDocument(String documentId) async {
    try {
      // Delete from local
      if (FirebaseService.isAuthenticated) {
        if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
          final userBox = HiveHelper.userBox;
          final existingDocsRaw = userBox.get(
            'documents',
            defaultValue: <dynamic>[],
          );

          // Convert to proper type
          final List<Map<String, dynamic>> documents = existingDocsRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();

          documents.removeWhere(
            (Map<String, dynamic> doc) => doc['id'] == documentId,
          );
          await userBox.put('documents', documents);
        }
      } else {
        // Delete from guest box
        if (Hive.isBoxOpen(HiveHelper.guestBoxName)) {
          final guestBox = HiveHelper.guestBox;
          final existingDocsRaw = guestBox.get(
            'documents',
            defaultValue: <dynamic>[],
          );

          // Convert to proper type
          final List<Map<String, dynamic>> documents = existingDocsRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();

          documents.removeWhere(
            (Map<String, dynamic> doc) => doc['id'] == documentId,
          );
          await guestBox.put('documents', documents);
        }
      }

      // Delete from cloud
      if (FirebaseService.isAuthenticated) {
        await FirebaseService.firestore
            .collection(AppConstants.documentsCollection)
            .doc(documentId)
            .delete();
      }
    } catch (e) {
      throw Exception('Failed to delete document: $e');
    }
  }
}

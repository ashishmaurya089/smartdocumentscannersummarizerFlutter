import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/activity_service.dart';
import '../../../core/models/activity_model.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/models/expense_model.dart';
import '../../../core/services/admob_service.dart';
import '../../../core/services/notification_service.dart';
import 'package:uuid/uuid.dart';

class ExpenseFormPage extends ConsumerStatefulWidget {
  final Map<String, dynamic>? initialData;

  const ExpenseFormPage({super.key, this.initialData});

  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedCategory = AppConstants.expenseCategories.first;
  DateTime _selectedDate = DateTime.now();
  String? _receiptImagePath;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    try {
      if (widget.initialData != null) {
        _amountController.text =
            widget.initialData!['amount']?.toString() ?? '';
        _notesController.text = widget.initialData!['notes'] ?? '';
        _selectedCategory =
            widget.initialData!['category'] ??
            AppConstants.expenseCategories.first;

        // Handle date parsing safely
        if (widget.initialData!['date'] != null) {
          if (widget.initialData!['date'] is DateTime) {
            _selectedDate = widget.initialData!['date'] as DateTime;
          } else if (widget.initialData!['date'] is String) {
            try {
              _selectedDate = DateTime.parse(
                widget.initialData!['date'] as String,
              );
            } catch (e) {
              _selectedDate = DateTime.now();
            }
          } else {
            _selectedDate = DateTime.now();
          }
        } else {
          _selectedDate = DateTime.now();
        }

        _receiptImagePath = widget.initialData!['receiptPath'];
      }
    } catch (e) {
      debugPrint('Error initializing expense form: $e');
      // Set defaults on error
      _selectedDate = DateTime.now();
      _selectedCategory = AppConstants.expenseCategories.isNotEmpty
          ? AppConstants.expenseCategories.first
          : 'Other';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickReceipt() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _receiptImagePath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      debugPrint('Saving expense...');

      final isEditing =
          widget.initialData != null &&
          widget.initialData!['id'] != null &&
          widget.initialData!['id'].toString().isNotEmpty;

      final expenseId = isEditing
          ? widget.initialData!['id'].toString()
          : const Uuid().v4();

      final expense = ExpenseModel(
        id: expenseId,
        userId: FirebaseService.currentUser?.uid ?? 'guest',
        amount: double.parse(_amountController.text),
        category: _selectedCategory,
        date: _selectedDate,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
        receiptPath: _receiptImagePath,
        createdAt: isEditing && widget.initialData?['createdAt'] != null
            ? (widget.initialData!['createdAt'] is DateTime
                  ? widget.initialData!['createdAt']
                  : DateTime.parse(widget.initialData!['createdAt'].toString()))
            : DateTime.now(),
        updatedAt: DateTime.now(),
      );

      /// 1️⃣ SAVE LOCALLY (must complete - blocks navigation)
      await ExpenseRepository.saveExpenseLocally(expense);
      debugPrint('✅ Saved locally');

      if (!mounted) return;

      final successMessage = isEditing
          ? 'Expense updated successfully!'
          : 'Expense saved successfully!';

      setState(() => _isLoading = false);

      /// 2️⃣ NAVIGATE IMMEDIATELY (don't wait for cloud/background tasks)
      debugPrint('🚀 Navigating to dashboard immediately...');
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/dashboard',
        (route) => false,
        arguments: {'success': true, 'message': successMessage},
      );

      /// 3️⃣ BACKGROUND TASKS (non-blocking - run after navigation)
      // These run in background and won't block navigation
      Future.microtask(() async {
        try {
          /// Cloud save (best effort - don't block)
          if (FirebaseService.isAuthenticated) {
            try {
              await ExpenseRepository.saveExpenseToCloud(expense);
              debugPrint('✅ Saved to cloud (background)');
            } catch (e) {
              debugPrint('⚠️ Cloud save failed (background): $e');
            }
          }

          /// Log activity (background)
          try {
            await ActivityService.logActivity(
              ActivityModel(
                userId: FirebaseService.currentUser?.uid ?? 'guest',
                type: isEditing
                    ? ActivityType.expenseEdit
                    : ActivityType.expenseAdd,
                timestamp: DateTime.now(),
                screenName: 'ExpenseFormPage',
                inputData: {
                  'amount': expense.amount,
                  'category': expense.category,
                },
              ),
            );
            debugPrint('✅ Activity logged (background)');
          } catch (e) {
            debugPrint('⚠️ Activity logging failed: $e');
          }

          /// Show notification (background)
          try {
            await NotificationService().showExpenseSavedNotification(
              expense.amount.toStringAsFixed(2),
              expense.category,
            );
          } catch (_) {}

          /// Show ad (background)
          try {
            await AdMobService().showInterstitialAd();
          } catch (_) {}
        } catch (e) {
          debugPrint('⚠️ Background task error: $e');
        }
      });
    } catch (e) {
      debugPrint('Save failed: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to save expense')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('ExpenseFormPage: Building widget...');

    try {
      // Ensure categories list is not empty
      if (AppConstants.expenseCategories.isEmpty) {
        debugPrint('ExpenseFormPage: No categories available');
        return Scaffold(
          appBar: AppBar(title: const Text('Add Expense')),
          body: const Center(
            child: Text('Error: No expense categories available'),
          ),
        );
      }

      // Ensure selected category is valid
      if (!AppConstants.expenseCategories.contains(_selectedCategory)) {
        debugPrint('ExpenseFormPage: Invalid category, resetting to first');
        _selectedCategory = AppConstants.expenseCategories.first;
      }

      debugPrint(
        'ExpenseFormPage: Rendering form with category: $_selectedCategory',
      );

      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initialData == null ? 'Add Expense' : 'Edit Expense',
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacing4),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Amount Field
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.currency_rupee),
                    prefixText: '₹ ',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    if (double.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Category Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: AppConstants.expenseCategories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCategory = value);
                    }
                  },
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Date Picker
                InkWell(
                  onTap: _selectDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      DateFormat('MMM dd, yyyy').format(_selectedDate),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Receipt Image
                if (_receiptImagePath != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_receiptImagePath!),
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: AppTheme.spacing4),

                // Add Receipt Button
                OutlinedButton.icon(
                  onPressed: _pickReceipt,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                    _receiptImagePath == null
                        ? 'Add Receipt Photo'
                        : 'Change Receipt Photo',
                  ),
                ),
                const SizedBox(height: AppTheme.spacing4),

                // Notes Field
                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Add any additional notes...',
                    prefixIcon: Icon(Icons.note_outlined),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing6),

                // Save Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveExpense,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Expense'),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('ExpenseFormPage: Error building widget: $e');
      debugPrint('Stack trace: $stackTrace');
      return Scaffold(
        appBar: AppBar(title: const Text('Add Expense')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading expense form: $e'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }
  }
}

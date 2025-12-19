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

  const ExpenseFormPage({
    super.key,
    this.initialData,
  });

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
    if (widget.initialData != null) {
      _amountController.text = 
          widget.initialData!['amount']?.toString() ?? '';
      _notesController.text = widget.initialData!['notes'] ?? '';
      _selectedCategory = widget.initialData!['category'] ?? 
          AppConstants.expenseCategories.first;
      _selectedDate = widget.initialData!['date'] ?? DateTime.now();
      _receiptImagePath = widget.initialData!['receiptPath'];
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
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final expenseId = const Uuid().v4();
        final expense = ExpenseModel(
          id: expenseId,
          userId: FirebaseService.currentUser?.uid ?? 'guest',
          amount: double.parse(_amountController.text),
          category: _selectedCategory,
          date: _selectedDate,
          notes: _notesController.text.isEmpty ? null : _notesController.text,
          receiptPath: _receiptImagePath,
          createdAt: DateTime.now(),
        );

        // Save locally
        await ExpenseRepository.saveExpenseLocally(expense);

        // Save to cloud if authenticated
        String? cloudExpenseId;
        if (FirebaseService.isAuthenticated) {
          try {
            cloudExpenseId = await ExpenseRepository.saveExpenseToCloud(expense);
          } catch (e) {
            // Continue even if cloud save fails
          }
        }

        // Log activity
        await ActivityService.logActivity(ActivityModel(
          userId: FirebaseService.currentUser?.uid ?? 'guest',
          type: ActivityType.expenseAdd,
          timestamp: DateTime.now(),
          screenName: 'ExpenseFormPage',
          inputData: {
            'amount': expense.amount,
            'category': expense.category,
            'date': expense.date.toIso8601String(),
            'notes': expense.notes,
          },
          outputData: {
            'expenseId': expense.id ?? cloudExpenseId,
            'totalAmount': expense.amount,
          },
          attachments: expense.receiptPath != null ? [expense.receiptPath!] : [],
        ));

        // Show notification
        try {
          final notificationService = NotificationService();
          await notificationService.showExpenseSavedNotification(
            expense.amount.toStringAsFixed(2),
            expense.category,
          );
        } catch (e) {
          debugPrint('Failed to show notification: $e');
        }

        // Show ad
        try {
          await AdMobService().showInterstitialAd();
        } catch (e) {
          // Ignore
        }

        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Expense saved successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to save: ${e.toString()}')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialData == null 
            ? 'Add Expense' 
            : 'Edit Expense'),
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
                label: Text(_receiptImagePath == null 
                    ? 'Add Receipt Photo' 
                    : 'Change Receipt Photo'),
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
  }
}


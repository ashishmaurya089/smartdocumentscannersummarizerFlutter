class AppConstants {
  // App Info
  static const String appName = 'Expense Tracker & Scanner';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String documentsCollection = 'documents';
  static const String expensesCollection = 'expenses';
  static const String tripsCollection = 'trips';
  static const String paymentsCollection = 'payments';
  static const String activitiesCollection = 'activities';
  static const String quickActionsCollection = 'quick_actions';

  // Storage Paths
  static const String documentsStoragePath = 'documents';
  static const String receiptsStoragePath = 'receipts';
  static const String profileStoragePath = 'profiles';

  // Premium Features
  static const String premiumFeatureUnlimitedScans = 'unlimited_scans';
  static const String premiumFeatureFullAISummaries = 'full_ai_summaries';
  static const String premiumFeatureAutoTripTracking = 'auto_trip_tracking';
  static const String premiumFeatureRemoveAds = 'remove_ads';

  // Ad IDs (Replace with your actual AdMob IDs)
  static const String adMobAppId = 'ca-app-pub-3940256099942544~3347511713'; // Test ID
  static const String adMobInterstitialId = 'ca-app-pub-3940256099942544/1033173712'; // Test ID
  static const String adMobBannerId = 'ca-app-pub-3940256099942544/6300978111'; // Test ID
  static const String adMobNativeId = 'ca-app-pub-3940256099942544/2247696110'; // Test ID
  static const String adMobRewardedId = 'ca-app-pub-3940256099942544/5224354917'; // Test ID

  // Payment
  static const String razorpayKeyId = 'YOUR_RAZORPAY_KEY_ID'; // Replace with actual key
  static const String stripePublishableKey = 'YOUR_STRIPE_PUBLISHABLE_KEY'; // Replace with actual key

  // AI Service
  static const String openAIApiKey = 'YOUR_OPENAI_API_KEY'; // Replace with actual key
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY'; // Replace with actual key

  // OCR Settings
  static const double minScanConfidence = 0.7;
  static const int maxImageSize = 2048; // pixels

  // Trip Tracking
  static const double minDrivingSpeed = 15.0; // km/h
  static const int tripUpdateInterval = 5; // seconds
  static const int backgroundLocationInterval = 30; // seconds

  // Expense Categories
  static const List<String> expenseCategories = [
    'Fuel',
    'Food',
    'Parking',
    'Maintenance',
    'Toll',
    'Insurance',
    'Repairs',
    'Other',
  ];

  // Document Types
  static const List<String> documentTypes = [
    'Bill',
    'Invoice',
    'Receipt',
    'Form',
    'ID',
    'Note',
    'Other',
  ];

  // Notification Channels
  static const String notificationChannelSummary = 'summary_ready';
  static const String notificationChannelExpense = 'expense_report';
  static const String notificationChannelPayment = 'payment_success';
  static const String notificationChannelFeatures = 'new_features';
}


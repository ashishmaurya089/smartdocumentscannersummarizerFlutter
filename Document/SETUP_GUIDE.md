# Setup Guide - Expense Tracker & Document Scanner

## Quick Start

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Firebase Setup

#### Step 1: Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Click "Add project"
3. Follow the setup wizard

#### Step 2: Enable Firebase Services
1. **Authentication**: 
   - Go to Authentication → Sign-in method
   - Enable Email/Password
   - Enable Google Sign-In (add SHA-1 for Android)

2. **Firestore Database**:
   - Go to Firestore Database
   - Click "Create database"
   - Start in test mode (or production with rules)

3. **Storage**:
   - Go to Storage
   - Click "Get started"
   - Start in test mode

4. **Cloud Messaging**:
   - Go to Cloud Messaging
   - Enable Cloud Messaging API

#### Step 3: Add Android App
1. In Firebase Console, click "Add app" → Android
2. Register app with package name: `com.example.expense_tracker_scanner`
3. Download `google-services.json`
4. Place it in `android/app/google-services.json`

#### Step 4: Add iOS App
1. In Firebase Console, click "Add app" → iOS
2. Register app with bundle ID: `com.example.expenseTrackerScanner`
3. Download `GoogleService-Info.plist`
4. Place it in `ios/Runner/GoogleService-Info.plist`

### 3. Configure API Keys

Update `lib/core/constants/app_constants.dart`:

```dart
// Replace these with your actual keys
static const String razorpayKeyId = 'YOUR_RAZORPAY_KEY_ID';
static const String openAIApiKey = 'YOUR_OPENAI_API_KEY';
static const String geminiApiKey = 'YOUR_GEMINI_API_KEY';
```

### 4. Android Configuration

#### Update `android/app/build.gradle`:

```gradle
android {
    defaultConfig {
        minSdkVersion 21
        // ... other config
    }
}
```

#### Update `android/app/src/main/AndroidManifest.xml`:

Add permissions:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

### 5. iOS Configuration

#### Update `ios/Podfile`:

```ruby
platform :ios, '12.0'
```

#### Update `ios/Runner/Info.plist`:

Add permissions:
```xml
<key>NSCameraUsageDescription</key>
<string>Need camera access to scan documents</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Need location to track trips</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>Need location for auto trip tracking</string>
```

### 6. Deploy Firebase Rules

```bash
# Install Firebase CLI if not installed
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase (if not done)
firebase init

# Deploy rules
firebase deploy --only firestore:rules
firebase deploy --only storage
```

### 7. Run the App

```bash
flutter run
```

## Next Steps

1. **Test Authentication**: Try login, signup, and guest mode
2. **Test Document Scanner**: Scan a document and verify OCR
3. **Configure AdMob**: Replace test ad IDs with real ones
4. **Set up Payment Gateway**: Configure Razorpay/Stripe account
5. **Test Notifications**: Send test notifications from Firebase Console

## Troubleshooting

### Common Issues

1. **Firebase not initialized**: Make sure `google-services.json` and `GoogleService-Info.plist` are in correct locations

2. **Build errors**: Run `flutter clean` then `flutter pub get`

3. **Permission errors**: Make sure permissions are added to AndroidManifest.xml and Info.plist

4. **API errors**: Verify API keys are correctly set in `app_constants.dart`

## Features to Implement

The app structure is complete. You may need to:

1. **Connect Providers**: Wire up Riverpod providers for state management
2. **Implement Repositories**: Add Firestore data repositories
3. **Complete Services**: Finish implementing service methods (currently stubbed)
4. **Add Navigation**: Set up GoRouter for navigation
5. **Add Tests**: Write unit and integration tests

## Support

For issues, refer to:
- [Flutter Documentation](https://docs.flutter.dev/)
- [Firebase Documentation](https://firebase.google.com/docs)
- [Riverpod Documentation](https://riverpod.dev/)


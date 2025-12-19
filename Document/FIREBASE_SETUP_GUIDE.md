# Firebase Setup Guide - Complete Backend Configuration

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Click **"Add project"** or **"Create a project"**
3. Enter project name (e.g., "Expense Tracker Scanner")
4. Disable Google Analytics (optional) or enable if needed
5. Click **"Create project"**
6. Wait for project to be created, then click **"Continue"**

## Step 2: Enable Authentication

1. In Firebase Console, go to **Authentication** → **Get started**
2. Click on **"Sign-in method"** tab
3. Enable the following providers:

### Email/Password:
   - Click **"Email/Password"**
   - Toggle **"Enable"** to ON
   - Click **"Save"**

### Google Sign-In:
   - Click **"Google"**
   - Toggle **"Enable"** to ON
   - Enter your support email
   - Click **"Save"**
   - **Important**: You need to add SHA-1 fingerprint for Android (see below)

### Get SHA-1 Fingerprint for Android:

**On Windows (PowerShell):**
```powershell
cd android
.\gradlew signingReport
```

**On Mac/Linux:**
```bash
cd android
./gradlew signingReport
```

Look for `SHA1:` under `Variant: debug` and copy it.

1. In Firebase Console → Project Settings → Your apps → Android app
2. Click **"Add fingerprint"**
3. Paste the SHA-1 key
4. Click **"Save"**

## Step 3: Create Firestore Database

1. In Firebase Console, go to **Firestore Database** → **Create database**
2. Select **"Start in production mode"** (we'll update rules)
3. Choose your location (preferably closest to your users)
4. Click **"Enable"**

### Deploy Firestore Rules:

**Option 1: Using Firebase CLI (Recommended)**

```bash
# Install Firebase CLI (if not installed)
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase (select Firestore)
firebase init firestore

# Deploy rules
firebase deploy --only firestore:rules
```

**Option 2: Manual Upload**

1. Go to Firestore Database → **Rules** tab
2. Copy the content from `firestore.rules` file
3. Paste it in the rules editor
4. Click **"Publish"**

## Step 4: Enable Storage

1. In Firebase Console, go to **Storage** → **Get started**
2. Start in **production mode**
3. Choose same location as Firestore
4. Click **"Done"**

### Deploy Storage Rules:

**Option 1: Using Firebase CLI**

```bash
firebase deploy --only storage
```

**Option 2: Manual Upload**

1. Go to Storage → **Rules** tab
2. Copy the content from `storage.rules` file
3. Paste it in the rules editor
4. Click **"Publish"**

## Step 5: Add Android App to Firebase

1. In Firebase Console → Project Overview → **Add app** → **Android**
2. Enter Android package name: `com.example.expense_tracker_scanner`
   - Check `android/app/build.gradle.kts` for the actual package name
3. Enter App nickname (optional): "Expense Tracker Scanner"
4. Enter Debug signing certificate SHA-1 (from Step 2)
5. Click **"Register app"**
6. Download `google-services.json`
7. Place it in: `android/app/google-services.json` (replace existing if any)
8. Click **"Next"** → **"Next"** → **"Continue to console"**

## Step 6: Enable Cloud Messaging (Optional but Recommended)

1. In Firebase Console → **Cloud Messaging**
2. Enable Cloud Messaging API if prompted
3. This allows push notifications

## Step 7: Enable Analytics (Optional)

1. In Firebase Console → **Analytics**
2. Enable Google Analytics if desired

## Step 8: Update Android Configuration

The Android configuration should already be set up in `android/app/build.gradle.kts`:

- Google Services plugin is already added
- Dependencies are configured

**Verify the following:**

1. `android/app/build.gradle.kts` should have:
   ```kotlin
   plugins {
       id("com.google.gms.google-services")
   }
   ```

2. `android/settings.gradle.kts` should have Google Services plugin

## Step 9: Test the Connection

1. Run the app:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

2. Test features:
   - ✅ Email/Password Sign Up
   - ✅ Email/Password Sign In
   - ✅ Google Sign In
   - ✅ Guest Mode (Skip Login)
   - ✅ Document Scanning & Saving
   - ✅ View Documents in History
   - ✅ Activities Logging

## Step 10: Verify Firestore Data

1. In Firebase Console → **Firestore Database**
2. You should see collections being created:
   - `users` - User profiles
   - `documents` - Scanned documents
   - `expenses` - Expense records
   - `activities` - Activity logs
   - `trips` - Trip tracking data

## Troubleshooting

### Issue: "Google Sign-In failed"
- Check SHA-1 fingerprint is added in Firebase Console
- Ensure `google-services.json` is in correct location
- Rebuild the app after adding SHA-1

### Issue: "Firestore permission denied"
- Verify Firestore rules are deployed
- Check if user is authenticated
- Ensure `userId` field matches `request.auth.uid`

### Issue: "Storage permission denied"
- Verify Storage rules are deployed
- Check file size (max 10MB for documents, 5MB for profiles)
- Ensure file type is image

### Issue: "Authentication not working"
- Check Firebase Console → Authentication → Sign-in methods are enabled
- Verify `google-services.json` is correct
- Check app package name matches Firebase app registration

## Security Best Practices

1. **Never commit sensitive data:**
   - `google-services.json` should be in `.gitignore` for production
   - API keys should be stored securely

2. **Regular Security Rules Review:**
   - Review Firestore and Storage rules regularly
   - Test rules with Firebase Emulator Suite

3. **Monitor Usage:**
   - Set up Firebase Usage alerts
   - Monitor Firestore read/write operations

## Next Steps

After setup is complete:
1. ✅ Test all authentication methods
2. ✅ Verify data is saving to Firestore
3. ✅ Check Storage is working for images
4. ✅ Test cloud sync functionality
5. ✅ Configure notifications (optional)
6. ✅ Set up analytics tracking (optional)

Your Firebase backend is now fully connected! 🎉

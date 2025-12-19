# Fix Google Sign-In SHA-1 Error (Code 10: DEVELOPER_ERROR)

## Problem
Google Sign-In is failing with error code 10 (DEVELOPER_ERROR) because the SHA-1 fingerprint is not properly registered in Firebase Console.

## Your SHA-1 Fingerprint
```
53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA
```

## Solution: Add SHA-1 to Firebase Console

### Step 1: Open Firebase Console
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **smartdocumentscannersummarizer**

### Step 2: Navigate to Project Settings
1. Click the **⚙️ Settings** icon (gear icon) next to "Project Overview"
2. Select **Project settings**

### Step 3: Add SHA-1 Fingerprint
1. Scroll down to **Your apps** section
2. Find your Android app with package name: `com.smartdocumentscannersummarizer.applaa`
3. Click on the app to expand it
4. In the **SHA certificate fingerprints** section, click **Add fingerprint**
5. Paste your SHA-1 fingerprint:
   ```
   53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA
   ```
6. Click **Save**

### Step 4: Download Updated google-services.json (Optional)
After adding the SHA-1, you may need to download a new `google-services.json`:
1. In the same app settings, click **Download google-services.json**
2. **DO NOT** replace the existing file (as per your request)
3. The existing file should work once Firebase processes the SHA-1

### Step 5: Wait and Rebuild
1. **Wait 2-5 minutes** for Firebase to process the SHA-1 addition
2. Clean your Flutter project:
   ```bash
   flutter clean
   flutter pub get
   ```
3. Rebuild and run your app:
   ```bash
   flutter run
   ```

## Alternative: Verify SHA-1 is Already Added

If you believe the SHA-1 is already added, verify it:
1. Go to Firebase Console → Project Settings
2. Your apps → Android app
3. Check if `53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA` appears in the SHA certificate fingerprints list

## Troubleshooting

### If the error persists after adding SHA-1:
1. **Wait longer**: Firebase can take up to 10 minutes to propagate changes
2. **Verify package name**: Ensure your app's package name matches exactly: `com.smartdocumentscannersummarizer.applaa`
3. **Check OAuth consent screen**: In Google Cloud Console, ensure OAuth consent screen is configured
4. **Clear app data**: Uninstall and reinstall the app to clear cached credentials

### Get SHA-1 Again (if needed)
If you need to verify or get the SHA-1 again:
```bash
cd android
./gradlew signingReport
```
Look for the SHA1 value in the output.

## Notes
- The SHA-1 in `google-services.json` (as `certificate_hash`) is different from the one needed in Firebase Console settings
- Both need to match for Google Sign-In to work
- Debug and Release builds may have different SHA-1 fingerprints if using different keystores


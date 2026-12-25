# Google Play Store Readiness Checklist

## 1. App Bundle & Release Signing
1. Generate an upload keystore (never commit `.jks` or `key.properties` to git):
   ```powershell
   keytool -genkey -v -keystore d:\Project-Expo\mobile\android\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `d:\Project-Expo\mobile\android\key.properties` (already in `.gitignore`):
   ```properties
   storePassword=YOUR_STORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```
3. Build the signed Android App Bundle (`.aab`) for **Closed Testing**:
   ```powershell
   cd d:\Project-Expo\mobile
   C:\Users\pk710\flutter\bin\flutter.bat build appbundle --release --dart-define=SUPABASE_URL=https://olcwuqyqnzrerluqkujw.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_W9-XgczHJlVDdzuz8skFLA_xM9esq7w
   ```
   Output: `mobile/build/app/outputs/bundle/release/app-release.aab`

## 2. Hosted URLs (from `admin/dist/` deployment)
- **Privacy Policy URL**: `https://<your-admin-domain>/privacy.html`
- **Account Deletion URL**: `https://<your-admin-domain>/delete-account.html`

## 3. Google Play Console — Health Apps Declaration
- **Categories to select**:
  - *Activity and fitness* / *Health & wellness screening* (educational/exhibition screening).
  - Clearly note in Store Listing & App: **Not a medical device; screening estimate only; photo estimation is an unvalidated prototype.**
  - Reference **NICE Guideline NG246** for Waist-to-Height Ratio bands.

## 4. Google Play Console — Data Safety Form
- **Does your app collect or share any of the required user data types?** → **Yes**
- **Is all user data collected encrypted in transit?** → **Yes** (HTTPS/TLS via Supabase)
- **Do you provide a way for users to request that their data is deleted?** → **Yes** (In-app + Web deletion link)
- **Data Types Collected**:
  - *Personal info*: Name, Email address (Account functionality, App functionality; not shared with third parties).
  - *Health and fitness*: Height, Weight, Waist-to-Height Ratio, BMI (App functionality; not shared).
  - *Photos and videos*: **Not collected** (photos stay strictly on-device and are deleted after session).

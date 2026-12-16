# VAYZEN APK Kaise Banayein (Bina Laptop Par Kuch Install Kiye)

Kyunke aapke laptop par Flutter ya Android Studio install nahi karna, humne **GitHub Actions Cloud Builder** setup kar diya hai. GitHub ke free servers 4 minute me aapki ready-to-install **`VAYZEN-v1.0.0-Android.apk`** bana denge!

---

## Step-by-Step Guide (Sirf Browser Se — 5 Minutes)

### Step 1: Free GitHub Repository Banayein
1. Browser me [https://github.com/new](https://github.com/new) open karein (agar account nahi hai to free sign up kar lein).
2. **Repository name:** `vayzen-vpn` likhein.
3. Visibility: **Private** ya **Public** select karein.
4. **"Create repository"** par click karein.

### Step 2: Project Upload Karein
1. Nayi repo me **"uploading an existing file"** link par click karein.
2. Apne laptop par ye folder kholein:
   `C:\Users\Keenly Digital\.gemini\antigravity\scratch\vayzen_vpn`
3. Folder ke andar maujood **saari files aur folders** (`lib`, `assets`, `scripts`, `test`, `ios_extension`, `pubspec.yaml`, `flutter_launcher_icons.yaml`, `analysis_options.yaml`, `README.md`) ko select karke browser me drag & drop karein aur **"Commit changes"** par click karein.

### Step 3: Workflow File Add Karein (Important!)
> Windows browser drag-and-drop kabhi kabhi `.github` hidden folder skip kar deta hai. Check karein ke repo me `.github/workflows/build.yml` aa gayi hai ya nahi:
- Agar **aa gayi hai**: Direct Step 4 par jayein!
- Agar **nahi aayi**:
  1. GitHub repo me **"Actions"** tab → **"set up a workflow yourself"** par click karein.
  2. File ka naam `build.yml` rakhein.
  3. Apne laptop ki file `.github/workflows/build.yml` ko Notepad me khol kar poora content copy-paste karein aur **"Commit changes"** click karein.

### Step 4: APK Download & Phone Me Install Karein
1. GitHub repo ke **"Actions"** tab par jayein.
2. **"Build VAYZEN VPN (Android & iOS)"** workflow khud start ho jayega (ya **"Run workflow"** button dabain).
3. ~3–5 minute baad green tick ✅ aane par run ko open karein.
4. Neeche **Artifacts** section me **`VAYZEN-Android-APK`** par click karke `.zip` download karein.
5. Zip extract karein → **`VAYZEN-v1.0.0-Android.apk`** apne Android phone me transfer karke install kar lein!

---

## Phone Me Test Karne Ka Tareeqa
1. App open karein — **VAYZEN** logo aur splash screen nazar aayegi.
2. Home screen par aapka current **Real IP** show hoga.
3. **"Select Location"** ya **"SMART CONNECT FASTEST SERVER"** dabain.
4. Android pehli dafa **"Connection request (Allow VAYZEN to set up a VPN connection)"** poochega → **OK** kar dein.
5. Connect hone ke 2 second baad Home screen par aapka **IP address aur Country automatically change** ho kar **PROTECTED** (green) show ho jayega!

---

## Future Me Monthly Subscription Kaise On Karein?
1. `lib/services/subscription_service.dart` kholein.
2. `subscriptionsEnabled = false` ko `true` karein.
3. `pubspec.yaml` me `purchases_flutter` (RevenueCat) ya `in_app_purchase` add karke apne Google Play / Apple App Store monthly product IDs (`vayzen_pro_monthly`, `vayzen_pro_yearly`) link kar dein.

## iPhone (iOS) Build Ke Liye
- Jab aap iOS par publish karna chahein, `ios_extension/IOS_SETUP_NOTES.md` follow karein (Mac + Xcode + Apple Developer Account \$99/year).

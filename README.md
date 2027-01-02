<div align="center">

<img src="assets/images/mandal_logo.webp" alt="Gopal Krishna Nagar Rahivasi Mandal Logo" width="110" />

# गोपाळ कृष्ण नगर रहिवासी मंडळ
### Gopal Krishna Nagar Rahivasi Mandal

**Est. 1989 · Reg. No. महा/४३१/९५ (Maha/431/95)**

A **100% Native Flutter (Dart) Android & iOS** mobile application backed by **Supabase** (PostgreSQL, Authentication, Storage, Realtime & Row Level Security) — with **zero demo or dummy data**.

![Flutter](https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14.4-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%7C%20Auth%20%7C%20Storage-3ECF8E?logo=supabase&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-692036)
![Version](https://img.shields.io/badge/Version-1.2.1-B7460B)

<br/>

[![Download Android APK](https://img.shields.io/badge/Download%20Android%20APK-v1.2.1-B7460B?style=for-the-badge&logo=android&logoColor=white)](https://github.com/kambleganesh775/Ganesh-Mandal/raw/main/releases/Gopal_Krishna_Mandal_v1.2.1.apk)

**[📲 Install Guide (मराठी / English)](DOWNLOAD_APK.md)** · **[🗄️ Database Schema](supabase/schema.sql)** · **[🔒 RLS Policies](supabase/rls_policies.sql)** · **[🛡️ User Permissions](supabase/user_permissions.sql)**

</div>

---

## 📥 Direct Android APK Download

| File | Version | Size | Platform |
| :--- | :---: | :---: | :--- |
| [Gopal_Krishna_Mandal_v1.2.1.apk](https://github.com/kambleganesh775/Ganesh-Mandal/raw/main/releases/Gopal_Krishna_Mandal_v1.2.1.apk) | `1.2.1` | Latest | Android 5.0+ |

> **Install कसे करावे:** APK डाउनलोड करा → File उघडा → *"Install unknown apps"* विचारल्यास Allow करा → **Install** दाबा. सविस्तर माहितीसाठी [DOWNLOAD_APK.md](DOWNLOAD_APK.md) पहा.

---

## 📱 App Screenshots

| Home Dashboard | Add Contributor | Official Receipt | Settings |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home_dashboard.jpg" width="190" alt="Home Dashboard" /> | <img src="docs/screenshots/add_contributor.jpg" width="190" alt="Add Contributor" /> | <img src="docs/screenshots/receipt_preview.jpg" width="190" alt="Official Receipt" /> | <img src="docs/screenshots/settings.jpg" width="190" alt="Settings" /> |

---

## ✨ Features

| Module | What It Does |
| :--- | :--- |
| **🔐 Auth & Approval** | Supabase Email/Password Auth, Deep Link (`com.gopalkrishna.mandal://login-callback`), **Pending Approval Gate** for new signups |
| **👆 Biometric App Lock** | Optional **Fingerprint / Face ID / Device PIN** unlock with **60s background auto-lock** (no passwords stored locally) |
| **🛡️ Roles & Permissions** | Admin panel to approve/reject/disable users, assign presets (`Admin`, `Treasurer`, `Collector`, `Member`), and toggle 11 granular permissions (including **`Delete records` ON/OFF**) — enforced by PostgreSQL RLS |
| **📅 Festival Seasons** | Create first festival year, archive completed years, and carry forward opening balances |
| **🤝 Contributions & Instant Pay** | Full CRUD, **record payment & issue receipt right inside Add Contributor**, category/status filters, individual Delete (permission-gated), paired Marathi/English names with offline Marathi suggestion |
| **🧾 Custom Receipts & WhatsApp** | Official Mandal receipt template (`assets/images/receipt_template.jpg`) with **Year, Receipt No. (`MS-YYYY-0001`), Date, Name, Amount in Words (मराठी / English), and Numeric Amount Box** — live preview, print/PDF & rich **WhatsApp share message** |
| **💸 Expenses** | Fast Add/Edit/Delete expense entries with categories and payment modes (clean UI without bill photo clutter) |
| **📊 P&L, Balance Sheet & CSV** | One-tap **Profit & Loss PDF**, **Balance Sheet PDF** (with President/Secretary/Treasurer signatures), period/mode breakdown & CSV export |
| **📲 Pending Dues & UPI QR** | Pre-filled WhatsApp reminder messages & native UPI QR code payment launcher |
| **🗓️ Festival Planning** | Full CRUD for **Budget**, **Committee Members**, **Events**, **Tasks**, **Volunteers**, and **Inventory** |
| **🕒 Audit History & Realtime** | Append-only change history (`entry_history`) and live multi-user Supabase Realtime sync with `FOR UPDATE` locks (zero duplicate receipt numbers) |
| **⚖️ Legal & Developer Info** | Built-in **Privacy Policy**, **Terms & Conditions**, **Disclaimer**, and Developer contact (`Ganesh Dilip Kamble`) |
| **🌐 Bilingual UI** | Instant **मराठी / English** language switching |

---

## 🏗️ Project Structure

```text
├── assets/
│   └── images/
│       ├── mandal_logo.webp          # Official Mandal logo & app icon source
│       ├── mandal_logo.png           # 1024x1024 launcher icon asset
│       └── receipt_template.jpg      # Official printed receipt template
├── releases/
│   └── Gopal_Krishna_Mandal_v1.2.1.apk
├── supabase/
│   ├── schema.sql                    # Tables, triggers, atomic RPCs & Realtime
│   ├── rls_policies.sql              # GRANTs, base RLS policies & Storage bucket
│   └── user_permissions.sql          # Admin approval, roles & granular RLS permissions
├── android/                          # Native Android config, permissions & deep link
├── ios/                              # Native iOS config, Info.plist & launcher icons
├── lib/
│   ├── main.dart                     # App entrypoint & Supabase initialization
│   ├── app.dart                      # Theme, locale & auth gate
│   ├── core/                         # Constants, config, theme, L10n, validators, PDF & amount words
│   ├── models/                       # Typed Dart models for every table
│   ├── services/                     # Supabase Auth, DB CRUD, RPC, Storage & Realtime services
│   ├── state/                        # AppController (ChangeNotifier)
│   ├── widgets/                      # Reusable UI components
│   └── screens/                      # Auth, Dashboard, Contributions, Expenses, Receipts, Reports & Tools
├── DOWNLOAD_APK.md                   # End-user APK download & install guide
├── .env.example                      # Template for Supabase client config
└── pubspec.yaml                      # Flutter dependencies & assets
```

---

## 🔒 Security & Data Policy

- **Zero Demo Data:** No sample users, fake records, hardcoded statistics, or mock APIs anywhere in the app or database scripts.
- **No Exposed Secrets:** Only the public `SUPABASE_URL` and `sb_publishable_` key are used in client code. The `service_role` key is never included.
- **Protected Storage & RLS:** All tables use PostgreSQL Row Level Security with self-escalation protection triggers.
- **Biometric & Re-Auth Safety:** Optional Fingerprint/Face ID/PIN lock with 60s background auto-lock; Admin's `Clear all entries` requires typing `DELETE` (+ biometric re-auth when enabled).
- **Temp File Cleanup:** Cached `.png`, `.pdf`, and `.csv` receipt/report files are automatically cleared on app launch.
- **Release Hardening:** Built with `--obfuscate` and ready for custom release keystore signing (`android/key.properties`).

---

## 🛠️ Developer Setup

### 1. Supabase Setup
1. Create a project at [supabase.com](https://supabase.com).
2. In **SQL Editor**, run:
   - [`supabase/schema.sql`](supabase/schema.sql) first
   - [`supabase/rls_policies.sql`](supabase/rls_policies.sql) second
   - [`supabase/user_permissions.sql`](supabase/user_permissions.sql) third (enables Admin Approval & Granular Permissions)
3. In **Authentication → URL Configuration → Redirect URLs**, add:
   ```text
   com.gopalkrishna.mandal://login-callback
   ```

### 2. Local Environment
Copy `.env.example` to `.env.json` (git-ignored):

```json
{
  "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR_SUPABASE_PUBLISHABLE_KEY"
}
```

### 3. Run & Analyze
```bash
flutter pub get
flutter analyze
flutter run --dart-define-from-file=.env.json
```

### 4. Build Release Binaries
```bash
# Android APK (obfuscated release)
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --dart-define-from-file=.env.json

# Android App Bundle (Google Play)
flutter build appbundle --release --dart-define-from-file=.env.json

# iOS (macOS with Xcode)
flutter build ios --release --dart-define-from-file=.env.json
```

---

## 👨‍💻 Developer

- **Name:** Ganesh Dilip Kamble
- **Email:** [kambleganesh775@gmail.com](mailto:kambleganesh775@gmail.com)

<div align="center">

**गणपती बाप्पा मोरया! 🙏**

</div>

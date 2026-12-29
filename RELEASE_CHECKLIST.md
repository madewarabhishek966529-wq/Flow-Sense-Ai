# FlowSense AI — Production Release Checklist & Feature Honesty Gate

## 1. Feature Classification (`REAL` / `FAKE` / `BROKEN`)

Every feature must be explicitly labeled before release. **Zero `FAKE` or `BROKEN` flows are permitted in production.**

| Feature | Classification | Evidence & Current Production Behavior |
|---|---|---|
| **Local Email/Password Auth & Session Expiry** | **REAL** | `AuthService` ([auth_service.dart](lib/services/auth_service.dart)) registers accounts with `Random.secure()` salt + iterated SHA-256 hashing ([crypto_utils.dart](lib/core/utils/crypto_utils.dart)), verifies credentials in constant time, enforces 24h TTL + `GoRouter.redirect` guard ([router.dart](lib/core/config/router.dart)). Starts signed out; demo login banned outside automated tests (`AppEnvironment`). |
| **Google OAuth & Email Password Reset** | **REAL (Disabled / Gated)** | Previously **FAKE** (fabricated user & fake "sent" notice). Now explicitly disabled (`isGoogleOAuthConfigured == false`, `isPasswordResetConfigured == false`) with honest UI notice until a real OAuth/SMTP backend is connected. |
| **Project CRUD, Ownership Isolation & Undo** | **REAL** | `FirestoreService` ([firestore_service.dart](lib/services/firestore_service.dart)) starts with **0 demo projects**, enforces `ownerId` tenant checks on every read/write/delete, supports idempotency keys, and provides snapshot-based Undo on delete. *(Note: in-memory persistence until disk/cloud DB is added.)* |
| **Screenshot Upload & Magic-Byte Validation** | **REAL** | `UploadScreen` ([upload_screen.dart](lib/features/upload/upload_screen.dart)) picks files with `withData: true`, validates extension allowlist, 10 MB limit, max 20 files, and PNG/JPEG/WebP magic bytes ([validators.dart](lib/core/utils/validators.dart)), and renders real `Image.memory` thumbnails in Project Detail, Flow Builder, and Screen Inspector. |
| **Interactive Flow Builder Canvas** | **REAL** | Pan/zoom `InteractiveViewer` canvas ([interactive_flow_builder_screen.dart](lib/features/flow_builder/interactive_flow_builder_screen.dart)) with draggable screen nodes (debounced commit on `onPanEnd`), deduplicated Bezier edges, and O(S) map-indexed painting. |
| **Graph & Heuristic UX Analysis + Personas** | **REAL (Deterministic Heuristic)** | Previously **FAKE** (hardcoded checkout copy & static personas). `AiAnalysisEngine` ([ai_analysis_engine.dart](lib/services/ai_analysis_engine.dart)) and `SimulationEngine` ([simulation_engine.dart](lib/services/simulation_engine.dart)) now derive all scores, dead ends, loops, WCAG checks, funnel attrition, and persona metrics from actual screens and edges. *(Not an external LLM/vision API.)* |
| **Analysis Run History** | **REAL** | Previously **FAKE** (hardcoded 2026-08-16 list). `HistoryScreen` ([history_screen.dart](lib/features/history/history_screen.dart)) reads real `AnalysisRunRecord` entries recorded on each analysis. |
| **Screen Inspector & Predictive Heatmaps** | **REAL (Inspector) / DISABLED (Eye-Tracking)** | Previously **FAKE** (`mockHotSpots`). Synthetic hotspots are removed; `HeatmapScreen` ([heatmap_screen.dart](lib/features/heatmaps/heatmap_screen.dart)) displays real uploaded pixels, real incoming/outgoing transitions, real file density, and honestly discloses that coordinate heatmaps require a connected telemetry/vision backend. |
| **PDF Audit Report Export** | **REAL** | `ReportService` ([report_service.dart](lib/services/report_service.dart)) generates real multi-page A4 `%PDF` reports with sanitized export filenames and 20s share timeout. |
| **Backups, Integrity & Rollback** | **REAL** | SHA-256 checksummed versioned JSON snapshots (`schemaVersion: 1`), tamper detection, owner-scoped atomic restore, and `Rollback Latest` in Settings ([profile_screen.dart](lib/features/profile/profile_screen.dart)). |
| **Privacy & Right to Erasure** | **REAL** | Local-only processing notice, opt-in PII-redacted diagnostics (`AppLogger.diagnosticsEnabled == false` by default), log clearing, JSON export, and 2-step `Delete All Data & Account` erasure. |
| **Cloud Storage (`storage_service.dart`)** | **REMOVED** | Previously **FAKE** Firebase Storage stub; deleted. |
| **Android Release Signing & App ID** | **BROKEN (Blocker for Play Store)** | [android/app/build.gradle.kts](android/app/build.gradle.kts) still uses `com.example.flowsense_ai` and `signingConfigs.getByName("debug")` for release builds. Must configure real keystore + unique `applicationId` before store release. |

---

## 2. Automated Pre-Release Gate (Must All Pass)

Run these commands cleanly before cutting any release tag:

```powershell
dart analyze
flutter test --no-pub
flutter build web --no-pub
```

`test/production_release_gate_test.dart` automatically blocks release if:
- `AppEnvironment.allowDemoData` is `true` by default or demo helpers run outside tests.
- `FirestoreService` seeds any default/demo projects.
- Any banned demo/mock strings (`assets/mock/`, `password123`, `mockHotSpots`, `ShopEase`, `CloudSync`, `FinTech Mobile Wallet`, `alex.designer@flowsense.ai`) appear anywhere in `lib/`.
- Backup SHA-256 verification, cross-user backup isolation, rollback restore, or full account erasure fails.

---

## 3. Backup & Restore Procedure

1. **Before upgrades or destructive operations**, open **Settings → Backups & Rollback → Create Backup** (and **Copy Backup JSON** to store an off-device copy, since current storage is local in-memory).
2. **Verification**: Confirm the displayed SHA-256 checksum prefix and project count.
3. **Restore**: Use `restoreFromBackupJson(json)` or **Rollback Latest**. Tampered checksums, mismatched schema versions, or backups owned by another account are rejected without modifying current workspace state.

---

## 4. Rollback Runbook

- **Workspace Data Rollback (In-App)**: Settings → **Rollback Latest** restores the last SHA-256 verified snapshot atomically. Single-project accidental deletes can be reversed immediately via the 5-second **Undo** SnackBar.
- **Application Code Rollback (Git / Release)**:
  1. Identify last known-good commit/tag (`git log --oneline -n 10`).
  2. Revert the bad release (`git revert <bad_commit>` or re-deploy previous release artifact).
  3. Re-run `dart analyze`, `flutter test --no-pub`, and `flutter build web --no-pub`.
  4. Never force-push or drop production database migrations without taking a verified backup first.

---

## 5. Privacy & Security Release Checks

- [x] Zero hardcoded credentials, API keys, or demo accounts in `lib/`.
- [x] `.gitignore` excludes `.env*`, `*.jks`, `*.keystore`, `key.properties`, `google-services.json`, `GoogleService-Info.plist`.
- [x] Diagnostic logging is opt-in (`false` by default) and redacts `password`, `token`, `secret`, `api_key`, `cookie`, `authorization`, and `email` keys.
- [x] Users can export their workspace JSON and permanently delete all workspace data, backups, logs, and credentials from Settings.
- [ ] **Required before public production launch**: Replace local in-memory storage with encrypted persistent/cloud storage, configure real Android/iOS signing keys and bundle IDs, enable HTTPS + Brotli on web hosting, and add server-side auth/OAuth/rate-limiting/CAPTCHA if multi-user cloud accounts are launched.

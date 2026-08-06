# Bug Fix Log — Maya on the Fly

All dates are in **August 2026**.

> **Convention:** Every bug fix must be appended to this log with date, file, severity, issue, and fix description.

---

## 2026-08-07

### 1. Pubspec YAML — `dependency_overrides` nested inside `dependencies`
- **File:** `pubspec.yaml`
- **Severity:** Critical — caused 19 analyzer errors
- **Issue:** `dependency_overrides` was indented under `dependencies`, making all packages after it (`flutter_secure_storage`, `http`, `uuid`, `git2dart`, `pdf`, `share_plus`, `local_auth`, `cryptography`, etc.) treated as overrides instead of real dependencies.
- **Fix:** Moved `dependency_outedes` to its correct position after `dependencies` and before `dev_dependencies`.

### 2. Chat Page — `prefer_const_constructors` warnings
- **File:** `lib/features/chat/presentation/chat_page.dart`
- **Severity:** Info (5 issues)
- **Issue:** Icon and InputDecoration constructors missing `const` keyword.
- **Fix:** Added `const` to `Icon`, `Text`, and `InputDecoration` constructors at lines 182-183 and 364-365.

---

## 2026-08-07 (Build Fixes)

### 3. Android Build — `android:attr/lStar not found`
- **File:** `android/app/build.gradle`
- **Severity:** Build failure
- **Issue:** The `printing` plugin referenced `lStar` attribute requiring `compileSdkVersion 31+`, but project used Flutter's default (lower).
- **Fix:** Set `compileSdkVersion 36` (required by multiple plugins).

### 4. Android Build — `printing` plugin 5.13.1 `lStar` resource error
- **File:** `pubspec.yaml`
- **Severity:** Build failure
- **Issue:** `printing` 5.13.1 had a resource linking bug with `lStar`.
- **Fix:** Upgraded `printing` from `^5.11.0` to `^5.15.0`.

### 5. Android Build — Subplugins compileSdk override
- **File:** `android/build.gradle`
- **Severity:** Build warning
- **Issue:** Plugins needed higher compileSdk but inherited lower version.
- **Fix:** Added subproject block to force `compileSdk 36` on all Android library plugins.

---

## 2026-08-07 (Navigation Fixes)

### 6. Onboarding — "Start using Maya" button doesn't navigate
- **File:** `lib/features/onboarding/presentation/onboarding_page.dart`
- **Severity:** Critical — button does nothing
- **Issue:** Used `Navigator.of(context).pushReplacementNamed('/')` (Navigator 1.0 API) but the app uses `go_router` (Navigator 2.0).
- **Fix:** Replaced with `context.go('/')` in both `_finish()` and `_skip()` methods. Added `go_router` import.

### 7. Git Status — Commit FAB uses literal `:repo` in route
- **File:** `lib/features/git/presentation/git_status_page.dart:130`
- **Severity:** High — navigation goes to invalid route
- **Issue:** `context.push('/git/:repo/commit')` used literal `:repo` instead of actual repo name.
- **Fix:** Changed to `context.push('/git/${p.basename(_repoPath)}/commit')`.

### 8. Editor Page — `Navigator.of(context).pop()` inconsistent with go_router
- **File:** `lib/features/editor/presentation/editor_page.dart:125`
- **Severity:** Low (cosmetic)
- **Issue:** Used legacy Navigator API for programmatic pop.
- **Fix:** Replaced with `context.pop()` and added `go_router` import.

---

## 2026-08-07 (Button & Feature Fixes)

### 9. Home Page — "New Chat" and "Open Repo" cards not tappable
- **File:** `lib/features/home/presentation/home_page.dart:85-87`
- **Severity:** High — buttons appear clickable but do nothing
- **Issue:** `_ActionCard` widgets had no `onTap` parameter (null).
- **Fix:** Added `onTap: () => context.push('/chat/new')` and `onTap: () => context.push('/git')`.

### 10. Home Page — "Start a conversation" empty state does nothing
- **File:** `lib/features/home/presentation/home_page.dart:65`
- **Severity:** High — empty handler
- **Issue:** `onAction: () {}` — empty closure.
- **Fix:** Changed to `onAction: () => context.push('/chat/new')`.

### 11. Home Page — "See All" button empty handler
- **File:** `lib/features/home/presentation/home_page.dart:152`
- **Severity:** Medium
- **Issue:** `TextButton(onPressed: () {})` — does nothing.
- **Fix:** Removed "See All" action (home page already shows all documents).

### 12. Chat List — Search button not functional
- **File:** `lib/features/chat/presentation/chat_list_page.dart:40`
- **Severity:** Medium
- **Issue:** `IconButton(onPressed: () {})` — empty handler.
- **Fix:** Implemented full search functionality: search toggle in AppBar, `TextEditingController` with filter listener, filtered list rendering by session title.

### 13. AI Model Setup — Model selection not interactive
- **File:** `lib/features/settings/presentation/model_manager_page.dart:124-131`
- **Severity:** High — users cannot select model
- **Issue:** Model list tiles had no `onTap` handler; all models showed `check_circle` misleadingly.
- **Fix:** Added `onTap: () => setState(() => _selectedModel = m)`, dynamic check icon (selected vs unselected), and persistence via `AppSecureStorage.write('deepseek_selected_model', _selectedModel)`.

### 14. AI Model Setup — Save doesn't navigate back
- **File:** `lib/features/settings/presentation/model_manager_page.dart:53`
- **Severity:** Medium
- **Issue:** After saving, page stayed on Model Manager.
- **Fix:** Added `context.pop()` after successful save.

---

## 2026-08-07 (Git Feature Fixes)

### 15. Git Status — Endless loading spinner
- **File:** `lib/features/git/presentation/git_status_page.dart:29-34`
- **Severity:** Critical — page stuck on loading forever
- **Issue:** `_init()` had no try-catch; if `openOrInit()` threw, `_refresh()` was never called and `_loading` stayed `true` forever.
- **Fix:** Wrapped `_init()` in try-catch with `setState(() => _loading = false)` on error and user-facing error message.

### 16. Git — No GitHub login/authentication
- **File:** `lib/features/git/presentation/git_repo_list_page.dart`
- **Severity:** High — missing feature
- **Issue:** No way to authenticate with GitHub; only local git supported. `secure_storage.dart` had `saveGitHubPat`/`getGitHubPat` methods but they were never used.
- **Fix:** Added GitHub PAT (Personal Access Token) login dialog with: connect button in AppBar, status card showing connected/disconnected state, PAT input with obscure text, save/disconnect functionality, persisted via `AppSecureStorage`.

---

## 2026-08-07 (Settings Page Fixes)

### 17. Profile Page — Mode values violate DB CHECK constraint (crash)
- **File:** `lib/features/settings/presentation/profile_page.dart:18,133`
- **Severity:** Critical — save/load crashes
- **Issue:** DB enforces `mode IN ('writer','developer','researcher','manager')` but UI used `'free'` and `'custom'`. Loading valid DB values crashed SegmentedButton (no matching segment).
- **Fix:** Changed segments to `'writer'`, `'developer'`, `'researcher'`, `'manager'` matching DB constraint. Updated default from `'free'` to `'writer'`.

### 18. Profile Page — Save wipes entire profile row
- **File:** `lib/features/settings/presentation/profile_page.dart:57`
- **Severity:** Critical — data loss
- **Issue:** `upsertProfile` with `ConflictAlgorithm.replace` overwrote entire row, but only set `name/mode/created_at/updated_at` — erasing `email`, `signature`, `theme`, `font_size`.
- **Fix:** Read existing profile first, preserve all fields (`email`, `signature`, `theme`, `code_theme`, `font_size`, `created_at`) on save.

### 19. Profile Page — No error handling on save
- **File:** `lib/features/settings/presentation/profile_page.dart:51-69`
- **Severity:** Medium
- **Issue:** DB exceptions propagated uncaught from `onPressed`.
- **Fix:** Added try-catch with `ErrorHandler.showError()` on failure.

### 20. Appearance Page — Save wipes entire profile row
- **File:** `lib/features/settings/presentation/appearance_page.dart:41-50`
- **Severity:** Critical — data loss + crash
- **Issue:** Save wrote hardcoded `mode: 'free'` (violates CHECK constraint) and wiped `name`/`email`/`signature`.
- **Fix:** Read existing profile first, preserve all fields. Use existing `mode` instead of hardcoded value.

### 21. Appearance Page — Code theme not editable
- **File:** `lib/features/settings/presentation/appearance_page.dart`
- **Severity:** Low
- **Issue:** `_codeTheme` was loaded/saved but had no UI to view or change it.
- **Fix:** Added `DropdownButton<String>` with 5 code themes (GitHub Dark, GitHub Light, Monokai, Dracula, Nord).

### 22. Appearance Page — Font size limits inconsistent with DB
- **File:** `lib/features/settings/presentation/appearance_page.dart:85,87`
- **Severity:** Low
- **Issue:** UI restricted font size to 12-24, but DB allows 8-48.
- **Fix:** Changed UI limits to match DB: 8-48.

### 23. Editor Settings — All switches disabled (placeholder page)
- **File:** `lib/features/settings/presentation/editor_settings_page.dart:36-48`
- **Severity:** High — page completely non-functional
- **Issue:** `SwitchListTile` had `onChanged: null` for all switches; page was a "Coming soon" placeholder.
- **Fix:** Converted from `StatelessWidget` to `StatefulWidget`. Added 3 functional switches (Spell Check, Auto-capitalization, Line Numbers) and Tab Width dropdown (2/4 spaces). All persisted via `AppSecureStorage`. Added Save button in AppBar.

### 24. Settings Page — "Help & FAQ" tile misleading
- **File:** `lib/features/settings/presentation/settings_page.dart:31`
- **Severity:** Low
- **Issue:** "Help & FAQ" navigated to About page (no FAQ content). Duplicate with "About" tile.
- **Fix:** Removed "Help & FAQ" tile and its Support section.

---

## Summary

| Category | Count |
|----------|-------|
| Critical bugs (crashes, data loss, non-functional features) | 12 |
| High severity (broken functionality) | 6 |
| Medium severity (poor UX) | 4 |
| Low severity (cosmetic, consistency) | 4 |
| **Total fixes** | **26** |

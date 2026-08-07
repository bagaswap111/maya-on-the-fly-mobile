# Appium QA Automation Plan — Maya on the Fly v2

## Overview
Automated QA testing using Appium + Python + pytest for the Maya on the Fly Flutter Android app.

---

## Phase 1: Add Key Identifiers to Flutter Widgets

### Files to modify:
1. `lib/features/onboarding/presentation/onboarding_page.dart`
   - Key('onboarding_skip_button') on Skip button
   - Key('onboarding_next_button') on Next/Start button
   - Key('onboarding_page_{index}') on each page

2. `lib/features/home/presentation/home_page.dart`
   - Key('home_new_doc') on New Doc action card
   - Key('home_new_chat') on New Chat action card
   - Key('home_open_repo') on Open Repo action card
   - Key('document_tile_{id}') on each document tile
   - Key('document_menu_{id}') on popup menu button

3. `lib/features/chat/presentation/chat_page.dart`
   - Key('chat_provider_selector') on provider dropdown in AppBar
   - Key('chat_input') on message text field
   - Key('chat_send_button') on send button
   - Key('chat_cancel_button') on cancel button (while sending)
   - Key('chat_message_{index}') on message bubbles

4. `lib/features/editor/presentation/editor_page.dart`
   - Key('editor_text_field') on markdown editor
   - Key('editor_save_button') on save icon
   - Key('editor_preview_toggle') on preview toggle

5. `lib/features/settings/presentation/model_manager_page.dart`
   - Key('provider_tab_{id}') on each provider tab
   - Key('api_key_input_{id}') on API key fields
   - Key('model_option_{provider}_{model}') on model radio options
   - Key('settings_save_button') on save button

6. `lib/features/settings/presentation/settings_page.dart`
   - Key('settings_profile') on Profile tile
   - Key('settings_ai') on Model Manager tile
   - Key('settings_appearance') on Theme tile
   - Key('settings_privacy') on App Lock tile

---

## Phase 2: Build Debug APK

```bash
cd /Users/bagaskorosaputro/Documents/GithubDesktop/mobile-opencode/maya_on_the_fly
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

---

## Phase 3: Setup Test Project Structure

### 3.1 Create directory structure
```
e2e/
├── requirements.txt
├── pytest.ini
├── README.md
├── conftest.py
├── pages/
│   ├── __init__.py
│   ├── base_page.py
│   ├── onboarding_page.py
│   ├── home_page.py
│   ├── editor_page.py
│   ├── chat_list_page.py
│   ├── chat_page.py
│   ├── new_chat_page.py
│   ├── git_status_page.py
│   ├── settings_page.py
│   ├── profile_page.py
│   ├── appearance_page.py
│   └── model_manager_page.py
└── tests/
    ├── __init__.py
    ├── test_onboarding.py
    ├── test_navigation.py
    ├── test_document.py
    ├── test_chat.py
    ├── test_settings.py
    └── test_providers.py
```

### 3.2 requirements.txt
```
Appium-Python-Client>=4.0.0
pytest>=8.0.0
pytest-html>=4.0.0
selenium>=4.20.0
```

### 3.3 pytest.ini
```ini
[pytest]
testpaths = tests
python_files = test_*.py
python_classes = Test*
python_functions = test_*
addopts = -v --html=reports/report.html --self-contained-html
log_cli = true
log_cli_level = INFO
```

---

## Phase 4: Write conftest.py (Driver Setup)

```python
import pytest
from appium import webdriver
from appium.options.android import UiAutomator2Options

APP_PATH = "build/app/outputs/flutter-apk/app-debug.apk"
APP_PACKAGE = "com.mayaonthefly.maya_on_the_fly"
APP_ACTIVITY = "com.mayaonthefly.maya_on_the_fly.MainActivity"

def create_driver():
    options = UiAutomator2Options()
    options.app = APP_PATH
    options.app_package = APP_PACKAGE
    options.app_activity = APP_ACTIVITY
    options.no_reset = False
    options.full_reset = False
    options.auto_grant_permissions = True
    options.new_command_timeout = 300
    return webdriver.Remote("http://127.0.0.1:4723", options=options)

@pytest.fixture(scope="session")
def driver():
    d = create_driver()
    yield d
    d.quit()

@pytest.fixture(scope="function")
def fresh_driver():
    d = create_driver()
    yield d
    d.quit()
```

---

## Phase 5: Write Page Object Model Classes

### 5.1 base_page.py
```python
from appium.webdriver.common.appiumby import AppiumBy
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

class BasePage:
    def __init__(self, driver):
        self.driver = driver
        self.wait = WebDriverWait(driver, 15)

    def find_by_key(self, key):
        return self.wait.until(
            EC.presence_of_element_located((AppiumBy.ACCESSIBILITY_ID, key))
        )

    def find_by_text(self, text):
        return self.wait.until(
            EC.presence_of_element_located(
                (AppiumBy.XPATH, f'//*[@text="{text}"]')
            )
        )

    def tap_key(self, key):
        self.find_by_key(key).click()

    def tap_text(self, text):
        self.find_by_text(text).click()

    def type_key(self, key, text):
        el = self.find_by_key(key)
        el.clear()
        el.send_keys(text)

    def is_displayed_key(self, key):
        try:
            return self.find_by_key(key).is_displayed()
        except:
            return False

    def is_displayed_text(self, text):
        try:
            return self.find_by_text(text).is_displayed()
        except:
            return False
```

### 5.2 Other page classes follow same pattern (one per screen)

---

## Phase 6: Write Priority Test Cases

### test_onboarding.py
- test_skip_onboarding → taps Skip → Home visible
- test_complete_onboarding → taps Next x4 → taps Start → Home visible

### test_navigation.py
- test_bottom_nav_tabs → tap each tab → verify page title

### test_document.py
- test_create_document → New Doc → Editor opens → type → Save → Back
- test_rename_document → menu → Rename → edit → Save → verify title

### test_chat.py
- test_new_chat_flow → New Chat → select agent → type → Send → response
- test_provider_selector → tap header → select OpenAI → verify

### test_settings.py
- test_settings_pages → navigate to each sub-page → verify loads
- test_theme_change → Appearance → Dark → verify

### test_providers.py
- test_api_key_entry → AI Providers → DeepSeek tab → enter key → Save
- test_model_selection → AI Providers → select model → Save

---

## Phase 7: Appium Desired Capabilities

```json
{
  "platformName": "Android",
  "appium:automationName": "UiAutomator2",
  "appium:app": "build/app/outputs/flutter-apk/app-debug.apk",
  "appium:appPackage": "com.mayaonthefly.maya_on_the_fly",
  "appium:appActivity": "com.mayaonthefly.maya_on_the_fly.MainActivity",
  "appium:noReset": false,
  "appium:fullReset": false,
  "appium:autoGrantPermissions": true,
  "appium:newCommandTimeout": 300
}
```

---

## Phase 8: Run Tests

```bash
# Start Appium server
appium

# In another terminal, run tests
cd e2e
pip install -r requirements.txt
pytest

# Run specific test
pytest tests/test_onboarding.py -v

# Generate report
pytest --html=reports/report.html --self-contained-html
```

---

## Element Location Strategy

| Method | Usage | Example |
|--------|-------|---------|
| ACCESSIBILITY_ID | Preferred — uses Key values | `find_element(ACCESSIBILITY_ID, 'chat_send_button')` |
| XPATH + text | Fallback — visible text | `find_element(XPATH, '//*[@text="Send"]')` |
| XPATH + content-desc | Flutter Semantics labels | `find_element(XPATH, '//*[@content-desc="New Doc"]')` |

---

## App Info

| Property | Value |
|----------|-------|
| Package | `com.mayaonthefly.maya_on_the_fly` |
| Activity | `com.mayaonthefly.maya_on_the_fly.MainActivity` |
| Min SDK | 24 (Android 7.0) |
| Target SDK | 36 |
| APK path | `build/app/outputs/flutter-apk/app-debug.apk` |

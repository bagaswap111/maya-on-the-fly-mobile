# Multi-Provider AI Support — v2 Implementation Plan

## Goal
Connect the app to multiple AI providers: DeepSeek, OpenAI, Anthropic, and any OpenAI-compatible API (OpenRouter, Together, local LLMs, etc.)

---

## Files to Create

### 1. `lib/features/ai/data/providers/openai_provider.dart`
- Provider ID: `openai`
- Base URL: `https://api.openai.com/v1`
- Models: `gpt-4o`, `gpt-4o-mini`, `o1-preview`, `o1-mini`
- Auth: `Bearer {apiKey}` header
- Storage key: `api_key_openai` (via `AppSecureStorage.getApiKey('openai')`)
- Endpoints: `POST /chat/completions` (streaming & non-streaming)

### 2. `lib/features/ai/data/providers/anthropic_provider.dart`
- Provider ID: `anthropic`
- Base URL: `https://api.anthropic.com/v1`
- Models: `claude-3-5-sonnet-20241022`, `claude-3-opus-20240229`, `claude-3-haiku-20240307`
- Auth: `x-api-key` header + `anthropic-version: 2023-06-01`
- Storage key: `api_key_anthropic`
- Endpoints: `POST /messages` (Anthropic format, not OpenAI format)
- Note: Uses `messages` array + `system` field separately. Streams via `content_block_delta`

### 3. `lib/features/ai/data/providers/custom_provider.dart`
- Provider ID: `custom`
- Base URL: User-defined (stored in secure storage)
- Models: User-defined comma-separated list
- Auth: `Bearer {apiKey}` header (configurable)
- Storage keys: `custom_api_url`, `custom_api_key`, `custom_models`
- Endpoints: `POST {baseUrl}/chat/completions` (OpenAI-compatible format)

---

## Files to Modify

### 4. `lib/features/ai/data/ai_service.dart`
- Register all 4 providers in `_providers` list
- Add cost estimation for OpenAI and Anthropic models

### 5. `lib/features/ai/data/providers/deepseek_provider.dart`
- Fix storage key from `'deepseek_api_key'` to `AppSecureStorage.getApiKey('deepseek')` (=`'api_key_deepseek'`)

### 6. `lib/features/settings/presentation/model_manager_page.dart` (rewrite)
New layout:
```
┌─────────────────────────────────────┐
│  [DeepSeek] [OpenAI] [Anthropic] [Custom]  ← TabBar
├─────────────────────────────────────┤
│  API Key: [••••••••] [👁]           │
│  Validate: sk-... / sk-ant-...      │
│                                     │
│  Models:                            │
│  ○ deepseek-v4-flash (recommended)  │
│  ○ deepseek-chat                    │
│  ○ deepseek-reasoner                │
│                                     │
│  [Custom URL field if Custom tab]   │
│  [Custom models field if Custom]    │
│                                     │
│  Status: ✅ Configured / ❌ No key  │
└─────────────────────────────────────┘
```

### 7. `lib/features/chat/presentation/chat_page.dart`
- Add provider dropdown in AppBar
- Show current provider + model name
- Per-session provider selection persistence

### 8. `lib/features/agent/data/engine/agent_engine.dart`
- Remove hardcoded `_defaultProvider` and `_defaultModel`
- Accept provider + model as parameters from UI
- Fall back to first configured provider

### 9. `lib/utils/secure_storage.dart`
- Add migration: read `deepseek_api_key` → write to `api_key_deepseek` if exists

---

## Implementation Order

1. Create `openai_provider.dart`
2. Create `anthropic_provider.dart`
3. Create `custom_provider.dart`
4. Update `ai_service.dart` to register all providers
5. Fix `deepseek_provider.dart` storage key
6. Add migration in `secure_storage.dart`
7. Rewrite `model_manager_page.dart` for multi-provider UI
8. Update `agent_engine.dart` for dynamic provider
9. Add provider selector to `chat_page.dart`
10. Build APK
11. Update BUGFIX_LOG.md

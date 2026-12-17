# TREN Supabase Backend Architecture

This directory contains the reference PostgreSQL schema, Row-Level Security (RLS) policies, private encrypted storage buckets, and Edge Functions for TREN.

## Security Model
- **Zero-Knowledge Encryption**: Personal workout logs, body metrics, routines, notes, gym passes, and progress photos are encrypted client-side using **AES-256-GCM** before leaving the device.
- **Argon2id Recovery Wrap**: The random 256-bit Data Encryption Key (DEK) is stored in hardware-backed Android Keystore (`flutter_secure_storage`) and wrapped both with the user's Argon2id-derived passphrase key and an exportable 24-word/hex recovery key stored in `recovery_key_metadata`.
- **Strict RLS**: Every table enforces `auth.uid() = user_id` across `SELECT`, `INSERT`, `UPDATE`, and `DELETE`.
- **Private Storage**: `progress-photos` and `encrypted-backups` buckets are private and scoped to `<user_id>/...` folders via `storage.objects` policies.

## Runtime Configuration (No Hardcoded Secrets)
Pass project configuration at build/run time using `--dart-define`:
```sh
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID
```
Without `--dart-define` credentials, TREN boots cleanly into **Local / Guest Mode** with full offline functionality intact.

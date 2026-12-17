-- TREN End-to-End Encrypted Local-First Schema
-- Target: Supabase PostgreSQL 15+
-- Do NOT apply directly to production without explicit approval.

create extension if not exists "pgcrypto";

-- Helper trigger function to maintain authoritative server timestamps.
create or replace function public.tren_set_server_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  new.server_updated_at := now();
  return new;
end;
$$;

-- 1. User profiles (encrypted client payload + lightweight server metadata)
create table if not exists public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  client_rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create trigger trg_profiles_updated_at
  before insert or update on public.profiles
  for each row execute function public.tren_set_server_updated_at();

-- 2. Zero-knowledge recovery & wrapped DEK metadata
create table if not exists public.recovery_key_metadata (
  user_id uuid primary key references auth.users (id) on delete cascade,
  kdf_algorithm text not null default 'argon2id',
  kdf_salt text not null,
  kdf_memory_kib int not null default 65536,
  kdf_iterations int not null default 3,
  kdf_parallelism int not null default 1,
  wrapped_master_key text not null,
  wrap_nonce text not null,
  recovery_wrapped_master_key text not null,
  recovery_wrap_nonce text not null,
  key_fingerprint text not null,
  version int not null default 1,
  created_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now()
);

create trigger trg_recovery_key_metadata_updated_at
  before insert or update on public.recovery_key_metadata
  for each row execute function public.tren_set_server_updated_at();

-- 3. Multi-device sync registry
create table if not exists public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  device_id text not null,
  device_name text not null default 'Android Device',
  platform text not null default 'android',
  app_version text not null default '2.4.0',
  last_sync_rev bigint not null default 0,
  last_seen_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  unique (user_id, device_id)
);

create trigger trg_user_devices_updated_at
  before insert or update on public.user_devices
  for each row execute function public.tren_set_server_updated_at();

-- 4. Encrypted settings & app state snapshot (preferences, awards, timeline refs, checkins)
create table if not exists public.user_settings_snapshots (
  user_id uuid primary key references auth.users (id) on delete cascade,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now()
);

create trigger trg_user_settings_updated_at
  before insert or update on public.user_settings_snapshots
  for each row execute function public.tren_set_server_updated_at();

-- 5. Encrypted workout sessions
create table if not exists public.workouts (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  started_at timestamptz,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create index if not exists idx_workouts_sync
  on public.workouts (user_id, server_updated_at desc);

create trigger trg_workouts_updated_at
  before insert or update on public.workouts
  for each row execute function public.tren_set_server_updated_at();

-- 6. Encrypted routines
create table if not exists public.routines (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  sort_order int not null default 0,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create index if not exists idx_routines_sync
  on public.routines (user_id, server_updated_at desc);

create trigger trg_routines_updated_at
  before insert or update on public.routines
  for each row execute function public.tren_set_server_updated_at();

-- 7. Encrypted custom exercises
create table if not exists public.exercises_custom (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_exercises_custom_updated_at
  before insert or update on public.exercises_custom
  for each row execute function public.tren_set_server_updated_at();

-- 8. Encrypted training locations / equipment profiles
create table if not exists public.places (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_places_updated_at
  before insert or update on public.places
  for each row execute function public.tren_set_server_updated_at();

-- 9. Encrypted body measurements
create table if not exists public.body_measures (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  measured_at timestamptz,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_body_measures_updated_at
  before insert or update on public.body_measures
  for each row execute function public.tren_set_server_updated_at();

-- 10. Encrypted bodyweight log entries
create table if not exists public.bodyweight_entries (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  recorded_at timestamptz,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_bodyweight_entries_updated_at
  before insert or update on public.bodyweight_entries
  for each row execute function public.tren_set_server_updated_at();

-- 11. Encrypted note folders & training notes
create table if not exists public.note_folders (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_note_folders_updated_at
  before insert or update on public.note_folders
  for each row execute function public.tren_set_server_updated_at();

create table if not exists public.notes (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  folder_id text,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_notes_updated_at
  before insert or update on public.notes
  for each row execute function public.tren_set_server_updated_at();

-- 12. Encrypted moments / progress photos metadata
create table if not exists public.moments (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  storage_object_path text,
  taken_at timestamptz,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_moments_updated_at
  before insert or update on public.moments
  for each row execute function public.tren_set_server_updated_at();

-- 13. Encrypted gym membership passes
create table if not exists public.gym_passes (
  user_id uuid not null references auth.users (id) on delete cascade,
  id text not null,
  encrypted_payload text not null,
  nonce text not null,
  key_version int not null default 1,
  device_id text not null,
  rev bigint not null default 1,
  client_updated_at timestamptz not null default now(),
  server_updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

create trigger trg_gym_passes_updated_at
  before insert or update on public.gym_passes
  for each row execute function public.tren_set_server_updated_at();

-- 14. Append-only sync ledger for idempotency & conflict tracing
create table if not exists public.sync_queue_log (
  seq bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  device_id text not null,
  entity_type text not null,
  entity_id text not null,
  operation text not null check (operation in ('upsert', 'delete')),
  rev bigint not null,
  client_updated_at timestamptz not null,
  server_updated_at timestamptz not null default now()
);

create index if not exists idx_sync_queue_log_user_seq
  on public.sync_queue_log (user_id, seq desc);

-- ============================================================================
-- STRICT ROW-LEVEL SECURITY (RLS) POLICIES
-- ============================================================================
do $$
declare
  tbl text;
  tables text[] := array[
    'profiles',
    'recovery_key_metadata',
    'user_devices',
    'user_settings_snapshots',
    'workouts',
    'routines',
    'exercises_custom',
    'places',
    'body_measures',
    'bodyweight_entries',
    'note_folders',
    'notes',
    'moments',
    'gym_passes',
    'sync_queue_log'
  ];
begin
  foreach tbl in array tables loop
    execute format('alter table public.%I enable row level security;', tbl);
    execute format('alter table public.%I force row level security;', tbl);
    execute format('drop policy if exists %I on public.%I;', tbl || '_owner_all', tbl);
    execute format(
      'create policy %I on public.%I for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);',
      tbl || '_owner_all',
      tbl
    );
  end loop;
end $$;

-- ============================================================================
-- REALTIME SUBSCRIPTIONS (encrypted change notifications only)
-- ============================================================================
do $$
declare
  tbl text;
  realtime_tables text[] := array[
    'profiles',
    'user_settings_snapshots',
    'workouts',
    'routines',
    'exercises_custom',
    'places',
    'body_measures',
    'bodyweight_entries',
    'note_folders',
    'notes',
    'moments',
    'gym_passes'
  ];
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach tbl in array realtime_tables loop
      begin
        execute format('alter publication supabase_realtime add table public.%I;', tbl);
      exception when duplicate_object then
        null;
      end;
    end loop;
  end if;
end $$;

-- ============================================================================
-- PRIVATE ENCRYPTED STORAGE BUCKETS & RLS
-- ============================================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'progress-photos',
  'progress-photos',
  false,
  15728640,
  array['application/octet-stream']
)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'encrypted-backups',
  'encrypted-backups',
  false,
  104857600,
  array['application/octet-stream', 'application/json']
)
on conflict (id) do nothing;

drop policy if exists "tren_private_photos_select" on storage.objects;
create policy "tren_private_photos_select"
  on storage.objects for select to authenticated
  using (bucket_id in ('progress-photos', 'encrypted-backups') and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "tren_private_photos_insert" on storage.objects;
create policy "tren_private_photos_insert"
  on storage.objects for insert to authenticated
  with check (bucket_id in ('progress-photos', 'encrypted-backups') and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "tren_private_photos_update" on storage.objects;
create policy "tren_private_photos_update"
  on storage.objects for update to authenticated
  using (bucket_id in ('progress-photos', 'encrypted-backups') and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id in ('progress-photos', 'encrypted-backups') and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "tren_private_photos_delete" on storage.objects;
create policy "tren_private_photos_delete"
  on storage.objects for delete to authenticated
  using (bucket_id in ('progress-photos', 'encrypted-backups') and (storage.foldername(name))[1] = auth.uid()::text);

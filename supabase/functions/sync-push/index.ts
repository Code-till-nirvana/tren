import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const ENTITY_TABLES: Record<string, string> = {
  profile: 'profiles',
  settings: 'user_settings_snapshots',
  workout: 'workouts',
  routine: 'routines',
  custom_exercise: 'exercises_custom',
  place: 'places',
  body_measure: 'body_measures',
  bodyweight: 'bodyweight_entries',
  note_folder: 'note_folders',
  note: 'notes',
  moment: 'moments',
  gym_pass: 'gym_passes',
};

interface SyncPushItem {
  entityType: string;
  entityId: string;
  operation: 'upsert' | 'delete';
  encryptedPayload: string;
  nonce: string;
  keyVersion?: number;
  rev: number;
  clientUpdatedAt: string;
  deletedAt?: string | null;
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const authHeader = req.headers.get('Authorization');
  if (!supabaseUrl || !anonKey || !authHeader) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const client = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await client.auth.getUser();
  if (userError || !userData.user) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  let body: { deviceId?: string; deviceName?: string; items?: SyncPushItem[] };
  try {
    body = await req.json();
  } catch {
    return new Response(JSON.stringify({ error: 'Invalid JSON body' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const deviceId = (body.deviceId ?? '').trim();
  const items = Array.isArray(body.items) ? body.items : [];
  if (!deviceId || items.length > 200) {
    return new Response(JSON.stringify({ error: 'Invalid deviceId or batch limit (>200)' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const userId = userData.user.id;
  await client.from('user_devices').upsert(
    {
      user_id: userId,
      device_id: deviceId,
      device_name: (body.deviceName ?? 'Android Device').slice(0, 80),
      last_seen_at: new Date().toISOString(),
    },
    { onConflict: 'user_id,device_id' },
  );

  const accepted: string[] = [];
  const rejected: Array<{ entityId: string; reason: string }> = [];

  for (const item of items) {
    const table = ENTITY_TABLES[item.entityType];
    if (!table || !item.entityId || !item.encryptedPayload || !item.nonce) {
      rejected.push({ entityId: item.entityId ?? 'unknown', reason: 'invalid_item' });
      continue;
    }

    const isSingleton = item.entityType === 'profile' || item.entityType === 'settings';
    const row: Record<string, unknown> = {
      user_id: userId,
      encrypted_payload: item.encryptedPayload,
      nonce: item.nonce,
      key_version: item.keyVersion ?? 1,
      client_updated_at: item.clientUpdatedAt,
    };

    if (item.entityType === 'profile') {
      row.client_rev = item.rev;
      row.deleted_at = item.operation === 'delete' ? (item.deletedAt ?? new Date().toISOString()) : null;
    } else if (item.entityType === 'settings') {
      row.device_id = deviceId;
      row.rev = item.rev;
    } else {
      row.id = item.entityId;
      row.device_id = deviceId;
      row.rev = item.rev;
      row.deleted_at = item.operation === 'delete' ? (item.deletedAt ?? new Date().toISOString()) : null;
    }

    const { error: upsertErr } = await client.from(table).upsert(
      row,
      { onConflict: isSingleton ? 'user_id' : 'user_id,id' },
    );

    if (upsertErr) {
      rejected.push({ entityId: item.entityId, reason: upsertErr.message });
      continue;
    }

    await client.from('sync_queue_log').insert({
      user_id: userId,
      device_id: deviceId,
      entity_type: item.entityType,
      entity_id: item.entityId,
      operation: item.operation,
      rev: item.rev,
      client_updated_at: item.clientUpdatedAt,
    });
    accepted.push(`${item.entityType}:${item.entityId}`);
  }

  return new Response(
    JSON.stringify({
      accepted,
      rejected,
      serverTime: new Date().toISOString(),
    }),
    {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    },
  );
});

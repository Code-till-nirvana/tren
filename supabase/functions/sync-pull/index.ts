import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const PULL_TABLES = [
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
  'gym_passes',
] as const;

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

  let body: { since?: string } = {};
  try {
    body = await req.json();
  } catch {
    body = {};
  }

  const sinceIso = body.since && !Number.isNaN(Date.parse(body.since))
    ? new Date(body.since).toISOString()
    : '1970-01-01T00:00:00.000Z';

  const changes: Record<string, unknown[]> = {};
  for (const table of PULL_TABLES) {
    const { data, error } = await client
      .from(table)
      .select('*')
      .eq('user_id', userData.user.id)
      .gt('server_updated_at', sinceIso)
      .order('server_updated_at', { ascending: true })
      .limit(500);

    if (error) {
      return new Response(JSON.stringify({ error: `Failed reading ${table}: ${error.message}` }), {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
    changes[table] = data ?? [];
  }

  return new Response(
    JSON.stringify({
      serverTime: new Date().toISOString(),
      changes,
    }),
    {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    },
  );
});

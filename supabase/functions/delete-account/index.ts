import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, DELETE, OPTIONS',
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST' && req.method !== 'DELETE') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const supabaseUrl =
    Deno.env.get('SUPABASE_URL') ?? 'https://mrwwmackzhsscsozcoay.supabase.co';
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';

  if (!supabaseUrl || !serviceRoleKey) {
    console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
    return jsonResponse({ error: 'Server configuration error' }, 500);
  }

  const authHeader = req.headers.get('authorization') ?? req.headers.get('Authorization') ?? '';
  const jwt = authHeader.replace(/^Bearer\s+/i, '').trim();

  if (!jwt) {
    return jsonResponse({ error: 'Missing authorization token' }, 401);
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });

  try {
    // Verify caller JWT using user-scoped client first, falling back to admin getUser
    const supabaseClient = createClient(supabaseUrl, anonKey || serviceRoleKey, {
      global: {
        headers: { Authorization: `Bearer ${jwt}` },
      },
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    let { data: authData, error: authErr } = await supabaseClient.auth.getUser();
    if (authErr || !authData?.user) {
      const fallback = await supabaseAdmin.auth.getUser(jwt);
      authData = fallback.data;
      authErr = fallback.error;
    }

    const user = authData?.user;
    if (authErr || !user) {
      return jsonResponse({ error: 'Unauthorized user session' }, 401);
    }

    // Look up any linked Telegram ID across profile row and auth metadata
    let telegramId: number | null = null;
    try {
      const { data: profileRow } = await supabaseAdmin
        .from('profiles')
        .select('telegram_id')
        .eq('id', user.id)
        .maybeSingle();

      if (profileRow?.telegram_id != null) {
        telegramId = Number(profileRow.telegram_id);
      }
    } catch (profileReadErr) {
      console.error('profiles telegram_id lookup warning:', profileReadErr);
    }

    if (telegramId === null && user.user_metadata?.telegram_id != null) {
      const parsed = Number(user.user_metadata.telegram_id);
      if (Number.isFinite(parsed)) {
        telegramId = parsed;
      }
    }

    // 1. Delete pending OTP codes tied to user's Telegram ID
    if (telegramId !== null && Number.isFinite(telegramId)) {
      const { error: otpDeleteErr } = await supabaseAdmin
        .from('telegram_otp_codes')
        .delete()
        .eq('telegram_id', telegramId);
      if (otpDeleteErr) {
        console.error('telegram_otp_codes delete warning:', otpDeleteErr.message);
      }
    }

    // 2. Permanently delete all planner notes owned by this user
    const { error: notesDeleteErr } = await supabaseAdmin
      .from('notes')
      .delete()
      .eq('user_id', user.id);
    if (notesDeleteErr) {
      console.error('notes delete error:', notesDeleteErr.message);
      return jsonResponse({ error: 'Failed to delete user notes' }, 500);
    }

    // 3. Delete profile row
    const { error: profileDeleteErr } = await supabaseAdmin
      .from('profiles')
      .delete()
      .eq('id', user.id);
    if (profileDeleteErr) {
      console.error('profiles delete warning:', profileDeleteErr.message);
    }

    // 4. Permanently delete authentication account from auth.users
    const { error: authDeleteErr } = await supabaseAdmin.auth.admin.deleteUser(user.id);
    if (authDeleteErr) {
      console.error('auth.admin.deleteUser error:', authDeleteErr.message);
      return jsonResponse(
        { error: authDeleteErr.message || 'Failed to delete user account' },
        500,
      );
    }

    return jsonResponse({
      ok: true,
      deleted: true,
      user_id: user.id,
    });
  } catch (err) {
    console.error('delete-account unhandled error:', err);
    return jsonResponse({ error: 'Internal server error' }, 500);
  }
});

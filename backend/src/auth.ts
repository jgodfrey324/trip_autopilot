import type { Context, Next } from 'hono';
import { supabaseAnon } from './supabase.js';

export async function requireUser(c: Context, next: Next) {
  const authHeader = c.req.header('authorization') ?? '';
  const accessToken = authHeader.startsWith('Bearer ') ? authHeader.slice('Bearer '.length) : null;

  if (!accessToken) return c.json({ error: 'missing_auth' }, 401);

  const { data, error } = await supabaseAnon.auth.getUser(accessToken);
  if (error || !data.user) return c.json({ error: 'invalid_auth' }, 401);

  c.set('userId', data.user.id);
  c.set('accessToken', accessToken);
  await next();
}


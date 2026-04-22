import { Hono } from 'hono';
import { requireUser } from './auth.js';
import { supabaseAdmin } from './supabase.js';
import { z } from 'zod';
import { env } from './env.js';
import crypto from 'node:crypto';
export const app = new Hono();
app.get('/health', (c) => c.json({ ok: true }));
app.get('/me', requireUser, async (c) => {
    return c.json({ userId: c.get('userId') });
});
// Trips
app.get('/trips', requireUser, async (c) => {
    const userId = c.get('userId');
    const { data, error } = await supabaseAdmin
        .from('trips')
        .select('id,name,start_date,end_date,timezone,created_at,updated_at')
        .eq('owner_id', userId)
        .order('created_at', { ascending: false });
    if (error)
        return c.json({ error: 'db_error', details: error.message }, 500);
    return c.json({ trips: data ?? [] });
});
app.post('/trips', requireUser, async (c) => {
    const userId = c.get('userId');
    const body = await c.req.json().catch(() => null);
    const schema = z.object({
        name: z.string().min(1).max(80),
        startDate: z.string().date().optional(),
        endDate: z.string().date().optional(),
        timezone: z.string().min(1).optional()
    });
    const parsed = schema.safeParse(body);
    if (!parsed.success)
        return c.json({ error: 'bad_request', issues: parsed.error.issues }, 400);
    const { data, error } = await supabaseAdmin
        .from('trips')
        .insert({
        owner_id: userId,
        name: parsed.data.name,
        start_date: parsed.data.startDate ?? null,
        end_date: parsed.data.endDate ?? null,
        timezone: parsed.data.timezone ?? 'UTC'
    })
        .select('id,name,start_date,end_date,timezone,created_at,updated_at')
        .single();
    if (error)
        return c.json({ error: 'db_error', details: error.message }, 500);
    return c.json({ trip: data }, 201);
});
// Ingest (v1: paste raw email text)
app.post('/trips/:tripId/inbox-items', requireUser, async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const body = await c.req.json().catch(() => null);
    const schema = z.object({
        rawText: z.string().min(1).max(200_000),
        source: z.enum(['paste', 'eml']).optional()
    });
    const parsed = schema.safeParse(body);
    if (!parsed.success)
        return c.json({ error: 'bad_request', issues: parsed.error.issues }, 400);
    const { data: inboxItem, error } = await supabaseAdmin
        .from('inbox_items')
        .insert({
        trip_id: tripId,
        user_id: userId,
        source: parsed.data.source ?? 'paste',
        raw_text: parsed.data.rawText,
        status: 'new'
    })
        .select('id,trip_id,user_id,source,received_at,status')
        .single();
    if (error)
        return c.json({ error: 'db_error', details: error.message }, 500);
    // v1: parsing/building will be added next; for now the client can poll inbox + itinerary.
    return c.json({ inboxItem }, 201);
});
// Places proxy (keeps API key off the client)
app.get('/places/nearby', requireUser, async (c) => {
    if (!env.GOOGLE_PLACES_API_KEY)
        return c.json({ error: 'places_not_configured' }, 501);
    const schema = z.object({
        lat: z.coerce.number(),
        lng: z.coerce.number(),
        type: z.string().min(1).optional(),
        keyword: z.string().min(1).optional()
    });
    const parsed = schema.safeParse({
        lat: c.req.query('lat'),
        lng: c.req.query('lng'),
        type: c.req.query('type'),
        keyword: c.req.query('keyword')
    });
    if (!parsed.success)
        return c.json({ error: 'bad_request', issues: parsed.error.issues }, 400);
    const url = new URL('https://maps.googleapis.com/maps/api/place/nearbysearch/json');
    url.searchParams.set('location', `${parsed.data.lat},${parsed.data.lng}`);
    url.searchParams.set('rankby', 'distance');
    if (parsed.data.type)
        url.searchParams.set('type', parsed.data.type);
    if (parsed.data.keyword)
        url.searchParams.set('keyword', parsed.data.keyword);
    url.searchParams.set('key', env.GOOGLE_PLACES_API_KEY);
    const res = await fetch(url);
    if (!res.ok)
        return c.json({ error: 'places_error', status: res.status }, 502);
    const json = (await res.json());
    const items = json.results?.slice(0, 10).map((r) => ({
        placeId: r.place_id,
        name: r.name,
        rating: r.rating,
        userRatingsTotal: r.user_ratings_total,
        vicinity: r.vicinity,
        lat: r.geometry?.location?.lat,
        lng: r.geometry?.location?.lng,
        photoRef: r.photos?.[0]?.photo_reference
    })) ?? [];
    return c.json({ items });
});
// Share links
app.post('/trips/:tripId/share-link', requireUser, async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    // Ensure requester is the owner (v1 policy).
    const { data: trip, error: tripErr } = await supabaseAdmin
        .from('trips')
        .select('id,owner_id')
        .eq('id', tripId)
        .single();
    if (tripErr)
        return c.json({ error: 'db_error', details: tripErr.message }, 500);
    if (!trip || trip.owner_id !== userId)
        return c.json({ error: 'forbidden' }, 403);
    const token = crypto.randomBytes(18).toString('base64url');
    const { data, error } = await supabaseAdmin
        .from('share_links')
        .insert({ trip_id: tripId, token, permission: 'view' })
        .select('token,expires_at,created_at')
        .single();
    if (error)
        return c.json({ error: 'db_error', details: error.message }, 500);
    return c.json({ share: data }, 201);
});
// Public (no auth): token-gated read-only view payload
app.get('/share/:token', async (c) => {
    const token = c.req.param('token');
    const { data: link, error: linkErr } = await supabaseAdmin
        .from('share_links')
        .select('trip_id,expires_at')
        .eq('token', token)
        .single();
    if (linkErr)
        return c.json({ error: 'not_found' }, 404);
    if (link.expires_at && new Date(link.expires_at).getTime() < Date.now()) {
        return c.json({ error: 'expired' }, 410);
    }
    const { data: trip, error: tripErr } = await supabaseAdmin
        .from('trips')
        .select('id,name,start_date,end_date,timezone,created_at')
        .eq('id', link.trip_id)
        .single();
    if (tripErr)
        return c.json({ error: 'db_error', details: tripErr.message }, 500);
    const { data: items, error: itemsErr } = await supabaseAdmin
        .from('itinerary_items')
        .select('id,kind,start_time,end_time,title,subtitle,lat,lng,sort_key,metadata')
        .eq('trip_id', link.trip_id)
        .order('start_time', { ascending: true });
    if (itemsErr)
        return c.json({ error: 'db_error', details: itemsErr.message }, 500);
    return c.json({ trip, itinerary: items ?? [] });
});

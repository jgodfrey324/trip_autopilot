import 'dotenv/config';
import { z } from 'zod';
const EnvSchema = z.object({
    SUPABASE_URL: z.string().url(),
    SUPABASE_ANON_KEY: z.string().min(1),
    SUPABASE_SERVICE_ROLE_KEY: z.string().min(1),
    GOOGLE_PLACES_API_KEY: z.string().min(1).optional(),
    PORT: z.coerce.number().int().positive().optional()
});
export const env = EnvSchema.parse(process.env);

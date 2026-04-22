import { serve } from '@hono/node-server';
import { app } from './app.js';
import { env } from './env.js';

serve(
  {
    fetch: app.fetch,
    port: env.PORT ?? 3001
  },
  (info) => {
    // eslint-disable-next-line no-console
    console.log(`API listening on http://localhost:${info.port}`);
  }
);


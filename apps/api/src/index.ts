import { cleanUp, createApp } from "./app.ts";
import type { Env } from "./env.ts";

const app = createApp();

export default {
  fetch: app.fetch,
  async scheduled(_event: ScheduledController, env: Env, context: ExecutionContext) {
    context.waitUntil(cleanUp(env.DB));
  },
} satisfies ExportedHandler<Env>;

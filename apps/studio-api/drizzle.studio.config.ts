// FR-00004: opens Drizzle Studio on the local Content D1 that `wrangler dev`
// and `wrangler d1 migrations apply --local` keep in .wrangler/state. It reads
// only this local SQLite file and needs no Cloudflare token. Changes made here
// bypass Content Studio's checks and audit records, so use it for looking.
import { readdirSync } from "node:fs";
import { join } from "node:path";
import { defineConfig } from "drizzle-kit";

const folder = ".wrangler/state/v3/d1/miniflare-D1DatabaseObject";
const files = (() => {
  try {
    return readdirSync(folder).filter((name) => name.endsWith(".sqlite") && name !== "metadata.sqlite");
  } catch {
    return [];
  }
})();
if (files.length !== 1) {
  throw new Error(
    `Expected one local Content D1 in apps/studio-api/${folder}, found ${files.length}. ` +
      "Run: pnpm --filter @dungeon-destiny/studio-api run db:migrate:local",
  );
}

export default defineConfig({
  dialect: "sqlite",
  schema: "./src/db/schema.ts",
  dbCredentials: { url: `file:${join(folder, files[0] ?? "")}` },
});

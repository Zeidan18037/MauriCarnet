import { afterEach, describe, expect, it, vi } from "vitest";

const KEYS = ["NEXT_PUBLIC_SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY"] as const;
const saved = new Map<string, string | undefined>();

afterEach(() => {
  for (const key of KEYS) {
    const value = saved.get(key);
    if (value === undefined) delete process.env[key];
    else process.env[key] = value;
  }
  saved.clear();
  vi.resetModules();
});

describe("client Supabase serveur", () => {
  it("ne charge pas les variables d'environnement pendant l'import du module", async () => {
    for (const key of KEYS) {
      saved.set(key, process.env[key]);
      delete process.env[key];
    }
    vi.resetModules();

    const supabaseModule = await import("../src/lib/supabase-server");
    expect(supabaseModule.getSupabaseAdmin).toBeTypeOf("function");
    expect(() => supabaseModule.getSupabaseAdmin()).toThrow("Configuration Supabase serveur manquante");
  });
});

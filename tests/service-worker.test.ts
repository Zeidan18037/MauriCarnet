import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";
import { describe, expect, it, vi } from "vitest";

describe("Service Worker", () => {
  it("ne met pas en cache les requêtes API privées", () => {
    const listeners = new Map<string, (event: unknown) => void>();
    const cacheMatch = vi.fn();
    const respondWith = vi.fn();
    const origin = "https://mauricarnet.vercel.app";

    runInNewContext(readFileSync(new URL("../public/sw.js", import.meta.url), "utf8"), {
      URL,
      caches: { match: cacheMatch },
      self: {
        location: { origin },
        addEventListener: (type: string, listener: (event: unknown) => void) => {
          listeners.set(type, listener);
        },
      },
    });

    listeners.get("fetch")?.({
      request: { method: "GET", url: `${origin}/api/data/pull` },
      respondWith,
    });

    expect(respondWith).not.toHaveBeenCalled();
    expect(cacheMatch).not.toHaveBeenCalled();
  });
});

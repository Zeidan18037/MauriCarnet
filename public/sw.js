const CACHE_NAME = "mauricarnet-v3";
const STATIC_ASSETS = ["/", "/offline"];
const FETCH_TIMEOUT = 10000;

self.addEventListener("install", (event) => {
  self.skipWaiting();
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(STATIC_ASSETS))
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k)))
    )
  );
  self.clients.claim();
});

self.addEventListener("fetch", (event) => {
  if (event.request.method !== "GET") return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin || url.pathname.startsWith("/api/")) return;

  event.respondWith(
    caches.match(event.request).then((cached) => {
      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), FETCH_TIMEOUT);

      return fetch(event.request, { signal: controller.signal })
        .then((res) => {
          clearTimeout(timeout);
          if (res.ok && res.type === "basic") {
            const copy = res.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copy));
          }
          return res;
        })
        .catch(() => cached ?? caches.match("/offline"));
    })
  );
});

self.addEventListener("sync", (event) => {
  if (event.tag === "sync-mauricarnet") {
    event.waitUntil(requestClientSync());
  }
});

async function requestClientSync() {
  try {
    const clients = await self.clients.matchAll();
    const results = await Promise.allSettled(
      clients.map((client) =>
        client.postMessage({ type: "SYNC_REQUEST" })
      )
    );
    const ok = results.some((r) => r.status === "fulfilled");
    clients.forEach((client) =>
      client.postMessage({ type: "SYNC_DONE", ok })
    );
  } catch (err) {
    console.error("Sync request échouée", err);
  }
}

self.addEventListener("message", (event) => {
  if (event.data?.type === "SET_TOKEN") {
    self.clients.matchAll().then((clients) => {
      clients.forEach((client) =>
        client.postMessage({ type: "SW_TOKEN", token: event.data.token })
      );
    });
  }
});

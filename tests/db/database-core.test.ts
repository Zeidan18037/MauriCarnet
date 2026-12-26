import { readFileSync } from "node:fs";
import { PGlite } from "@electric-sql/pglite";
import { beforeAll, describe, expect, it } from "vitest";

const SHOP_A = "00000000-0000-0000-0000-00000000000a";
const SHOP_B = "00000000-0000-0000-0000-00000000000b";

const db = new PGlite();

async function asUser(uid: string | null): Promise<void> {
  await db.exec("reset role");
  if (uid) {
    await db.query("select set_config('request.jwt.claims', $1, false)", [
      JSON.stringify({ sub: uid, role: "authenticated" }),
    ]);
    await db.exec("set role authenticated");
  } else {
    await db.query("select set_config('request.jwt.claims', '', false)");
    await db.exec("set role anon");
  }
}

async function asAdmin(): Promise<void> {
  await db.exec("reset role");
}

async function rows<T = Record<string, unknown>>(sql: string, params: unknown[] = []): Promise<T[]> {
  const result = await db.query<T>(sql, params);
  return result.rows;
}

async function count(table: string, where = "true"): Promise<number> {
  const [row] = await rows<{ n: number }>(`select count(*)::int as n from ${table} where ${where}`);
  return row.n;
}

async function totalVentes(): Promise<number> {
  await asAdmin();
  return count("public.ventes");
}

async function vendre(
  lignes: unknown[],
  clientId: string | null,
  recu: number,
  cle: string
): Promise<string> {
  const [row] = await rows<{ id: string }>(
    "select public.enregistrer_vente($1::jsonb, $2::uuid, $3::numeric, $4::uuid) as id",
    [JSON.stringify(lignes), clientId, recu, cle]
  );
  return row.id;
}

let riz = "";
let sucre = "";
let clientA = "";

beforeAll(async () => {
  await db.exec(readFileSync(new URL("./auth-shim.sql", import.meta.url), "utf8"));
  await db.exec(
    readFileSync(
      new URL("../../supabase/migrations/20261226100000_v2_core.sql", import.meta.url),
      "utf8"
    )
  );

  await asAdmin();
  await db.exec(`
    insert into auth.users (id, email) values
      ('${SHOP_A}', 'a@mauricarnet.test'), ('${SHOP_B}', 'b@mauricarnet.test');
    insert into public.boutiques (id, nom) values
      ('${SHOP_A}', 'Boutique A'), ('${SHOP_B}', 'Boutique B');
  `);
  const produits = await rows<{ id: string; nom: string }>(`
    insert into public.produits (boutique_id, nom, prix_vente, prix_achat, stock)
    values ('${SHOP_A}', 'Riz', 100, 80, 10), ('${SHOP_A}', 'Sucre', 100, 70, null)
    returning id, nom
  `);
  riz = produits.find((p) => p.nom === "Riz")!.id;
  sucre = produits.find((p) => p.nom === "Sucre")!.id;
});

describe("vente", () => {
  it("encaisse une vente comptant sans créer de créance et décrémente le stock", async () => {
    await asUser(SHOP_A);
    const id = await vendre([{ produit_id: riz, quantite: 2 }], null, 200, crypto.randomUUID());
    expect(id).toBeTruthy();

    await asAdmin();
    expect(await count("public.ventes", `id = '${id}' and total = 200 and encaisse = 200`)).toBe(1);
    expect(await count("public.creances", `vente_id = '${id}'`)).toBe(0);
    expect(await rows(`select stock from public.produits where id = '${riz}'`)).toEqual([{ stock: "8.000" }]);
  });

  it("ne crée pas deux ventes lorsqu'une même clé est envoyée deux fois", async () => {
    await asUser(SHOP_A);
    const cle = crypto.randomUUID();
    const premiere = await vendre([{ produit_id: sucre, quantite: 1 }], null, 100, cle);
    const seconde = await vendre([{ produit_id: sucre, quantite: 1 }], null, 100, cle);

    expect(seconde).toBe(premiere);
    await asAdmin();
    expect(await count("public.ventes", `idempotency_key = '${cle}'`)).toBe(1);
  });

  it("annule toute la vente quand le stock est insuffisant", async () => {
    await asUser(SHOP_A);
    const ventesAvant = await totalVentes();
    await asUser(SHOP_A);
    await expect(
      vendre(
        [{ produit_id: sucre, quantite: 1 }, { produit_id: riz, quantite: 11 }],
        null,
        1200,
        crypto.randomUUID()
      )
    ).rejects.toThrow(/Stock insuffisant pour Riz/);

    await asAdmin();
    expect(await count("public.ventes")).toBe(ventesAvant);
    expect(await rows(`select stock from public.produits where id = '${riz}'`)).toEqual([{ stock: "8.000" }]);
  });

  it("rend la monnaie sans créer de dette négative", async () => {
    await asUser(SHOP_A);
    const id = await vendre([{ produit_id: sucre, quantite: 2 }], null, 250, crypto.randomUUID());

    await asAdmin();
    expect(await rows(`select encaisse, monnaie from public.ventes where id = '${id}'`)).toEqual([
      { encaisse: "200.00", monnaie: "50.00" },
    ]);
    expect(await count("public.creances", `vente_id = '${id}'`)).toBe(0);
  });

  it("refuse une vente à crédit sans client", async () => {
    await asUser(SHOP_A);
    await expect(
      vendre([{ produit_id: sucre, quantite: 1 }], null, 40, crypto.randomUUID())
    ).rejects.toThrow(/un client est requis/);
  });

  it("conserve le prix historique quand le produit change ensuite", async () => {
    await asAdmin();
    const [huile] = await rows<{ id: string }>(
      `insert into public.produits (boutique_id, nom, prix_vente, prix_achat) values ('${SHOP_A}', 'Huile', 100, 70) returning id`
    );
    await asUser(SHOP_A);
    const id = await vendre([{ produit_id: huile.id, quantite: 1 }], null, 100, crypto.randomUUID());
    await asAdmin();
    await db.exec(`update public.produits set prix_vente = 150, prix_achat = 120 where id = '${huile.id}'`);

    expect(await rows(`select prix_unitaire, prix_achat_unitaire from public.lignes_ventes where vente_id = '${id}'`)).toEqual([
      { prix_unitaire: "100.00", prix_achat_unitaire: "70.00" },
    ]);
  });

  it("accepte une vente libre sans produit ni effet sur le stock", async () => {
    await asUser(SHOP_A);
    const id = await vendre(
      [{ description: "Recharge téléphonique", quantite: 1, prix_unitaire: 50, vente_libre: true }],
      null,
      50,
      crypto.randomUUID()
    );
    await asAdmin();
    expect(await rows(`select vente_libre, produit_id from public.lignes_ventes where vente_id = '${id}'`)).toEqual([
      { vente_libre: true, produit_id: null },
    ]);
  });
});

describe("clients, dettes et remboursements", () => {
  it("crée un client avec une dette actuelle sans augmenter les ventes", async () => {
    await asUser(SHOP_A);
    const ventesAvant = await totalVentes();
    await asUser(SHOP_A);
    const [row] = await rows<{ id: string }>(
      "select public.creer_client('Moussa Diallo', '+222 00 00 00', 1250, $1::uuid) as id",
      [crypto.randomUUID()]
    );
    clientA = row.id;

    await asAdmin();
    expect(await rows(`select sum(montant_restant)::text as solde from public.creances where client_id = '${clientA}'`)).toEqual([
      { solde: "1250.00" },
    ]);
    expect(await count("public.ventes")).toBe(ventesAvant);
  });

  it("enregistre une vente à crédit avec acompte et reste à payer", async () => {
    await asUser(SHOP_A);
    const id = await vendre([{ produit_id: sucre, quantite: 1 }], clientA, 40, crypto.randomUUID());

    await asAdmin();
    expect(await rows(`select montant_restant::text as reste from public.creances where vente_id = '${id}'`)).toEqual([
      { reste: "60.00" },
    ]);
  });

  it("affecte un remboursement partiel à la créance la plus ancienne", async () => {
    await asUser(SHOP_A);
    await rows(
      "select public.enregistrer_remboursement($1::uuid, 20, null, $2::uuid)",
      [clientA, crypto.randomUUID()]
    );

    await asAdmin();
    const soldes = await rows<{ solde: string }>(
      `select sum(montant_restant)::text as solde from public.creances where client_id = '${clientA}'`
    );
    expect(soldes).toEqual([{ solde: "1290.00" }]);
  });

  it("refuse un remboursement supérieur au solde sans rien enregistrer", async () => {
    await asUser(SHOP_A);
    await asAdmin();
    const remboursementsAvant = await count("public.remboursements");
    await asUser(SHOP_A);
    await expect(
      rows("select public.enregistrer_remboursement($1::uuid, 999999, null, $2::uuid)", [
        clientA,
        crypto.randomUUID(),
      ])
    ).rejects.toThrow(/dépasse le montant/);

    await asAdmin();
    expect(await count("public.remboursements")).toBe(remboursementsAvant);
  });

  it("enregistre un prêt sans l'ajouter aux ventes", async () => {
    await asUser(SHOP_A);
    const ventesAvant = await totalVentes();
    await asUser(SHOP_A);
    await rows("select public.enregistrer_pret($1::uuid, 300, 'Dépannage', $2::uuid)", [
      clientA,
      crypto.randomUUID(),
    ]);

    await asAdmin();
    expect(await count("public.ventes")).toBe(ventesAvant);
    expect(await count("public.creances", "type = 'pret'")).toBe(1);
  });
});

describe("isolation entre boutiques", () => {
  it("ne permet pas à une boutique de lire les ventes d'une autre", async () => {
    await asUser(SHOP_B);
    expect(await count("public.ventes")).toBe(0);
    expect(await count("public.produits")).toBe(0);
  });

  it("refuse d'utiliser les produits ou clients d'une autre boutique", async () => {
    await asUser(SHOP_B);
    await expect(
      vendre([{ produit_id: riz, quantite: 1 }], null, 100, crypto.randomUUID())
    ).rejects.toThrow(/Produit introuvable/);
    await expect(
      rows("select public.enregistrer_pret($1::uuid, 10, null, $2::uuid)", [clientA, crypto.randomUUID()])
    ).rejects.toThrow(/Client introuvable/);
  });

  it("refuse d'insérer un produit au nom d'une autre boutique", async () => {
    await asUser(SHOP_B);
    await expect(
      db.exec(`insert into public.produits (boutique_id, nom, prix_vente) values ('${SHOP_A}', 'Intrus', 10)`)
    ).rejects.toThrow();
  });

  it("refuse toute écriture directe sur les tables financières", async () => {
    await asUser(SHOP_A);
    await expect(
      db.exec(`insert into public.ventes (boutique_id, total, encaisse, monnaie, idempotency_key)
               values ('${SHOP_A}', 10, 10, 0, gen_random_uuid())`)
    ).rejects.toThrow();
  });

  it("refuse les appels anonymes aux fonctions financières", async () => {
    await asUser(null);
    await expect(
      vendre([{ produit_id: riz, quantite: 1 }], null, 100, crypto.randomUUID())
    ).rejects.toThrow();
  });
});

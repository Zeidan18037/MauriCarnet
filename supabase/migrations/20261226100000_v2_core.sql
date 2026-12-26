-- MauriCarnet V2 : schéma métier en ligne (MAURICARNET-BIBLE.md, sections 9 et 10).
-- ATTENTION : supprime l'ancien schéma local-first. Ne pas appliquer en production
-- avant le déploiement de la nouvelle interface (étape 5 de la bible).

drop table if exists public.transactions, public.produits, public.clients,
  public.categories, public.users cascade;

create or replace function public.montant_valide(p_montant numeric)
returns boolean language sql immutable set search_path = '' as $$
  select p_montant is not null and p_montant <> 'NaN'::numeric
    and p_montant >= 0 and p_montant <= 100000000
$$;

create or replace function public.boutique_courante()
returns uuid language plpgsql stable set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Connexion requise' using errcode = '42501';
  end if;
  return v_uid;
end $$;

create table public.boutiques (
  id uuid primary key references auth.users (id) on delete cascade,
  nom text not null check (char_length(nom) between 1 and 80),
  created_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  nom text not null check (char_length(nom) between 1 and 80),
  nom_ar text check (char_length(nom_ar) <= 80),
  emoji text not null default '📦' check (char_length(emoji) between 1 and 16),
  archivee boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.produits (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  categorie_id uuid references public.categories (id) on delete set null,
  nom text not null check (char_length(nom) between 1 and 80),
  nom_ar text check (char_length(nom_ar) <= 80),
  emoji text not null default '📦' check (char_length(emoji) between 1 and 16),
  unite text not null default 'pièce' check (
    unite in ('pièce', 'paquet', 'sachet', 'kg', 'litre', 'bouteille', 'bidon', 'plateau')
  ),
  prix_vente numeric(12, 2) not null check (prix_vente >= 0),
  prix_achat numeric(12, 2) check (prix_achat >= 0),
  stock numeric(12, 3) check (stock >= 0),
  favori boolean not null default false,
  archive boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.clients (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  nom text not null check (char_length(nom) between 1 and 80),
  telephone text check (char_length(telephone) <= 30),
  archive boolean not null default false,
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  unique (boutique_id, idempotency_key)
);

create table public.ventes (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  client_id uuid references public.clients (id) on delete restrict,
  total numeric(12, 2) not null check (total > 0),
  encaisse numeric(12, 2) not null check (encaisse >= 0),
  monnaie numeric(12, 2) not null check (monnaie >= 0),
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  unique (boutique_id, idempotency_key),
  check (encaisse <= total)
);

create table public.lignes_ventes (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  vente_id uuid not null references public.ventes (id) on delete cascade,
  produit_id uuid references public.produits (id) on delete set null,
  description text not null check (char_length(description) between 1 and 120),
  unite text not null check (
    unite in ('pièce', 'paquet', 'sachet', 'kg', 'litre', 'bouteille', 'bidon', 'plateau')
  ),
  quantite numeric(12, 3) not null check (quantite > 0),
  prix_unitaire numeric(12, 2) not null check (prix_unitaire >= 0),
  prix_achat_unitaire numeric(12, 2) check (prix_achat_unitaire >= 0),
  total_ligne numeric(12, 2) not null check (total_ligne >= 0),
  vente_libre boolean not null default false
);

create table public.creances (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  client_id uuid not null references public.clients (id) on delete restrict,
  type text not null check (type in ('vente', 'pret', 'dette_initiale')),
  vente_id uuid references public.ventes (id) on delete restrict,
  montant_initial numeric(12, 2) not null check (montant_initial > 0),
  montant_restant numeric(12, 2) not null check (montant_restant >= 0),
  note text check (char_length(note) <= 200),
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  unique (boutique_id, idempotency_key),
  check (montant_restant <= montant_initial),
  check ((type = 'vente') = (vente_id is not null))
);

create table public.remboursements (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  client_id uuid not null references public.clients (id) on delete restrict,
  montant numeric(12, 2) not null check (montant > 0),
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  unique (boutique_id, idempotency_key)
);

create table public.affectations_remboursements (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  remboursement_id uuid not null references public.remboursements (id) on delete cascade,
  creance_id uuid not null references public.creances (id) on delete restrict,
  montant numeric(12, 2) not null check (montant > 0)
);

create index produits_boutique_idx on public.produits (boutique_id);
create index produits_categorie_idx on public.produits (categorie_id);
create unique index produits_nom_actif_idx on public.produits (boutique_id, lower(nom)) where not archive;
create index categories_boutique_idx on public.categories (boutique_id);
create index clients_boutique_idx on public.clients (boutique_id);
create index ventes_boutique_date_idx on public.ventes (boutique_id, created_at desc);
create index ventes_client_idx on public.ventes (client_id);
create index lignes_vente_idx on public.lignes_ventes (vente_id);
create index lignes_produit_idx on public.lignes_ventes (produit_id);
create index creances_client_idx on public.creances (boutique_id, client_id, created_at);
create index creances_ouvertes_idx on public.creances (boutique_id, client_id, created_at) where montant_restant > 0;
create index creances_vente_idx on public.creances (vente_id);
create index remboursements_client_idx on public.remboursements (boutique_id, client_id, created_at desc);
create index affectations_remboursement_idx on public.affectations_remboursements (remboursement_id);
create index affectations_creance_idx on public.affectations_remboursements (creance_id);

alter table public.boutiques enable row level security;
alter table public.categories enable row level security;
alter table public.produits enable row level security;
alter table public.clients enable row level security;
alter table public.ventes enable row level security;
alter table public.lignes_ventes enable row level security;
alter table public.creances enable row level security;
alter table public.remboursements enable row level security;
alter table public.affectations_remboursements enable row level security;

create policy boutiques_lecture on public.boutiques for select to authenticated
  using (id = (select auth.uid()));
create policy boutiques_creation on public.boutiques for insert to authenticated
  with check (id = (select auth.uid()));
create policy boutiques_modification on public.boutiques for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy categories_lecture on public.categories for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy categories_creation on public.categories for insert to authenticated
  with check (boutique_id = (select auth.uid()));
create policy categories_modification on public.categories for update to authenticated
  using (boutique_id = (select auth.uid())) with check (boutique_id = (select auth.uid()));

create policy produits_lecture on public.produits for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy produits_creation on public.produits for insert to authenticated
  with check (boutique_id = (select auth.uid()));
create policy produits_modification on public.produits for update to authenticated
  using (boutique_id = (select auth.uid())) with check (boutique_id = (select auth.uid()));

create policy clients_lecture on public.clients for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy clients_creation on public.clients for insert to authenticated
  with check (boutique_id = (select auth.uid()));
create policy clients_modification on public.clients for update to authenticated
  using (boutique_id = (select auth.uid())) with check (boutique_id = (select auth.uid()));

create policy ventes_lecture on public.ventes for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy lignes_ventes_lecture on public.lignes_ventes for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy creances_lecture on public.creances for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy remboursements_lecture on public.remboursements for select to authenticated
  using (boutique_id = (select auth.uid()));
create policy affectations_lecture on public.affectations_remboursements for select to authenticated
  using (boutique_id = (select auth.uid()));

revoke all on all tables in schema public from anon, authenticated;
grant select, insert, update on public.boutiques, public.categories, public.produits, public.clients
  to authenticated;
grant select on public.ventes, public.lignes_ventes, public.creances, public.remboursements,
  public.affectations_remboursements to authenticated;

create or replace function public.verifier_client(p_client_id uuid, p_boutique uuid)
returns void language plpgsql stable set search_path = '' as $$
begin
  if not exists (
    select 1 from public.clients c
    where c.id = p_client_id and c.boutique_id = p_boutique and not c.archive
  ) then
    raise exception 'Client introuvable';
  end if;
end $$;

create or replace function public.resoudre_ligne_vente(p_boutique uuid, p_ligne jsonb)
returns public.lignes_ventes language plpgsql stable set search_path = '' as $$
declare
  r public.lignes_ventes;
  v_produit public.produits;
  v_quantite numeric;
  v_prix numeric;
  v_achat numeric;
  v_libre boolean := coalesce((p_ligne ->> 'vente_libre')::boolean, false);
begin
  v_quantite := round((p_ligne ->> 'quantite')::numeric, 3);
  if v_quantite is null or v_quantite <= 0 or v_quantite > 100000 then
    raise exception 'Quantité invalide';
  end if;

  if nullif(p_ligne ->> 'produit_id', '') is not null and not v_libre then
    select p.* into v_produit from public.produits p
    where p.id = (p_ligne ->> 'produit_id')::uuid
      and p.boutique_id = p_boutique and not p.archive;
    if not found then
      raise exception 'Produit introuvable';
    end if;
    r.produit_id := v_produit.id;
    r.description := v_produit.nom;
    r.unite := v_produit.unite;
    r.prix_unitaire := v_produit.prix_vente;
    r.prix_achat_unitaire := v_produit.prix_achat;
    r.vente_libre := false;
  else
    v_prix := (p_ligne ->> 'prix_unitaire')::numeric;
    if not public.montant_valide(v_prix) then
      raise exception 'Prix invalide';
    end if;
    r.description := left(trim(coalesce(p_ligne ->> 'description', '')), 120);
    if r.description = '' then
      raise exception 'Description requise pour une vente libre';
    end if;
    r.unite := coalesce(nullif(p_ligne ->> 'unite', ''), 'pièce');
    v_achat := nullif(p_ligne ->> 'prix_achat_unitaire', '')::numeric;
    if v_achat is not null and not public.montant_valide(v_achat) then
      raise exception 'Coût d''achat invalide';
    end if;
    r.produit_id := null;
    r.prix_unitaire := v_prix;
    r.prix_achat_unitaire := v_achat;
    r.vente_libre := true;
  end if;

  r.quantite := v_quantite;
  r.total_ligne := round(v_quantite * r.prix_unitaire, 2);
  return r;
end $$;

create or replace function public.creer_client(
  p_nom text,
  p_telephone text,
  p_dette_initiale numeric,
  p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := public.boutique_courante();
  v_existant uuid;
  v_client_id uuid;
  v_dette numeric(12, 2);
begin
  select c.id into v_existant from public.clients c
  where c.boutique_id = v_uid and c.idempotency_key = p_idempotency_key;
  if found then return v_existant; end if;

  if char_length(trim(coalesce(p_nom, ''))) = 0 then
    raise exception 'Le nom du client est requis';
  end if;
  if p_dette_initiale is not null and not public.montant_valide(p_dette_initiale) then
    raise exception 'Dette initiale invalide';
  end if;
  v_dette := round(coalesce(p_dette_initiale, 0), 2);

  begin
    insert into public.clients (boutique_id, nom, telephone, idempotency_key)
    values (v_uid, left(trim(p_nom), 80),
            nullif(left(trim(coalesce(p_telephone, '')), 30), ''), p_idempotency_key)
    returning id into v_client_id;
  exception when unique_violation then
    select c.id into v_existant from public.clients c
    where c.boutique_id = v_uid and c.idempotency_key = p_idempotency_key;
    return v_existant;
  end;

  if v_dette > 0 then
    insert into public.creances (boutique_id, client_id, type, montant_initial,
                                 montant_restant, idempotency_key)
    values (v_uid, v_client_id, 'dette_initiale', v_dette, v_dette, p_idempotency_key);
  end if;
  return v_client_id;
end $$;

create or replace function public.enregistrer_vente(
  p_lignes jsonb,
  p_client_id uuid,
  p_montant_recu numeric,
  p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := public.boutique_courante();
  v_existante uuid;
  v_vente_id uuid;
  v_ligne public.lignes_ventes;
  v_total numeric(12, 2) := 0;
  v_recu numeric(12, 2);
  v_encaisse numeric(12, 2);
  v_monnaie numeric(12, 2);
  v_reste numeric(12, 2);
  i integer;
begin
  select v.id into v_existante from public.ventes v
  where v.boutique_id = v_uid and v.idempotency_key = p_idempotency_key;
  if found then return v_existante; end if;

  if jsonb_typeof(p_lignes) is distinct from 'array' or jsonb_array_length(p_lignes) = 0 then
    raise exception 'Le ticket est vide';
  end if;
  if jsonb_array_length(p_lignes) > 100 then
    raise exception 'Ticket trop long (100 articles maximum)';
  end if;
  if not public.montant_valide(p_montant_recu) then
    raise exception 'Montant reçu invalide';
  end if;
  if p_client_id is not null then
    perform public.verifier_client(p_client_id, v_uid);
  end if;

  -- Verrouillage des produits dans un ordre stable pour éviter les interblocages.
  perform 1 from public.produits p
  where p.boutique_id = v_uid
    and p.id in (select (l ->> 'produit_id')::uuid from jsonb_array_elements(p_lignes) l
                 where nullif(l ->> 'produit_id', '') is not null)
  order by p.id for update;

  for i in 0 .. jsonb_array_length(p_lignes) - 1 loop
    v_ligne := public.resoudre_ligne_vente(v_uid, p_lignes -> i);
    v_total := v_total + v_ligne.total_ligne;
  end loop;

  if v_total <= 0 then
    raise exception 'Le total du ticket doit être positif';
  end if;

  v_recu := round(p_montant_recu, 2);
  v_encaisse := least(v_total, v_recu);
  v_monnaie := greatest(0, v_recu - v_total);
  v_reste := v_total - v_encaisse;
  if v_reste > 0 and p_client_id is null then
    raise exception 'Vente à crédit : un client est requis';
  end if;

  begin
    insert into public.ventes (boutique_id, client_id, total, encaisse, monnaie, idempotency_key)
    values (v_uid, p_client_id, v_total, v_encaisse, v_monnaie, p_idempotency_key)
    returning id into v_vente_id;
  exception when unique_violation then
    select v.id into v_existante from public.ventes v
    where v.boutique_id = v_uid and v.idempotency_key = p_idempotency_key;
    return v_existante;
  end;

  for i in 0 .. jsonb_array_length(p_lignes) - 1 loop
    v_ligne := public.resoudre_ligne_vente(v_uid, p_lignes -> i);

    if v_ligne.produit_id is not null and exists (
      select 1 from public.produits p where p.id = v_ligne.produit_id and p.stock is not null
    ) then
      update public.produits set stock = stock - v_ligne.quantite
      where id = v_ligne.produit_id and stock >= v_ligne.quantite;
      if not found then
        raise exception 'Stock insuffisant pour %', v_ligne.description;
      end if;
    end if;

    insert into public.lignes_ventes (boutique_id, vente_id, produit_id, description, unite,
      quantite, prix_unitaire, prix_achat_unitaire, total_ligne, vente_libre)
    values (v_uid, v_vente_id, v_ligne.produit_id, v_ligne.description, v_ligne.unite,
      v_ligne.quantite, v_ligne.prix_unitaire, v_ligne.prix_achat_unitaire,
      v_ligne.total_ligne, v_ligne.vente_libre);
  end loop;

  if v_reste > 0 then
    insert into public.creances (boutique_id, client_id, type, vente_id, montant_initial,
                                 montant_restant, idempotency_key)
    values (v_uid, p_client_id, 'vente', v_vente_id, v_reste, v_reste, p_idempotency_key);
  end if;

  return v_vente_id;
end $$;

create or replace function public.enregistrer_pret(
  p_client_id uuid,
  p_montant numeric,
  p_note text,
  p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := public.boutique_courante();
  v_existant uuid;
  v_creance_id uuid;
  v_montant numeric(12, 2);
begin
  select c.id into v_existant from public.creances c
  where c.boutique_id = v_uid and c.idempotency_key = p_idempotency_key;
  if found then return v_existant; end if;

  if not public.montant_valide(p_montant) then
    raise exception 'Montant du prêt invalide';
  end if;
  v_montant := round(p_montant, 2);
  if v_montant <= 0 then
    raise exception 'Montant du prêt invalide';
  end if;
  perform public.verifier_client(p_client_id, v_uid);

  begin
    insert into public.creances (boutique_id, client_id, type, montant_initial,
                                 montant_restant, note, idempotency_key)
    values (v_uid, p_client_id, 'pret', v_montant, v_montant,
            nullif(left(trim(coalesce(p_note, '')), 200), ''), p_idempotency_key)
    returning id into v_creance_id;
  exception when unique_violation then
    select c.id into v_existant from public.creances c
    where c.boutique_id = v_uid and c.idempotency_key = p_idempotency_key;
    return v_existant;
  end;
  return v_creance_id;
end $$;

create or replace function public.enregistrer_remboursement(
  p_client_id uuid,
  p_montant numeric,
  p_creance_id uuid,
  p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := public.boutique_courante();
  v_existant uuid;
  v_remboursement_id uuid;
  v_montant numeric(12, 2);
  v_restant numeric(12, 2);
  v_affecte numeric(12, 2);
  c record;
begin
  select r.id into v_existant from public.remboursements r
  where r.boutique_id = v_uid and r.idempotency_key = p_idempotency_key;
  if found then return v_existant; end if;

  if not public.montant_valide(p_montant) then
    raise exception 'Montant du remboursement invalide';
  end if;
  v_montant := round(p_montant, 2);
  if v_montant <= 0 then
    raise exception 'Montant du remboursement invalide';
  end if;
  perform public.verifier_client(p_client_id, v_uid);

  begin
    insert into public.remboursements (boutique_id, client_id, montant, idempotency_key)
    values (v_uid, p_client_id, v_montant, p_idempotency_key)
    returning id into v_remboursement_id;
  exception when unique_violation then
    select r.id into v_existant from public.remboursements r
    where r.boutique_id = v_uid and r.idempotency_key = p_idempotency_key;
    return v_existant;
  end;

  -- Les créances les plus anciennes sont soldées en premier.
  v_restant := v_montant;
  for c in
    select cr.id, cr.montant_restant from public.creances cr
    where cr.boutique_id = v_uid and cr.client_id = p_client_id and cr.montant_restant > 0
      and (p_creance_id is null or cr.id = p_creance_id)
    order by cr.created_at, cr.id
    for update
  loop
    exit when v_restant <= 0;
    v_affecte := least(c.montant_restant, v_restant);
    update public.creances set montant_restant = montant_restant - v_affecte where id = c.id;
    insert into public.affectations_remboursements (boutique_id, remboursement_id, creance_id, montant)
    values (v_uid, v_remboursement_id, c.id, v_affecte);
    v_restant := v_restant - v_affecte;
  end loop;

  if v_restant > 0 then
    raise exception 'Le remboursement dépasse le montant à récupérer';
  end if;
  return v_remboursement_id;
end $$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.creer_client(text, text, numeric, uuid),
  public.enregistrer_vente(jsonb, uuid, numeric, uuid),
  public.enregistrer_pret(uuid, numeric, text, uuid),
  public.enregistrer_remboursement(uuid, numeric, uuid, uuid)
  to authenticated;

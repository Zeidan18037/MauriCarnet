# MauriCarnet

Application mobile et tactile pour les boutiques mauritaniennes : ventes, montants libres, crédits, prêts, dettes et remboursements.

Le périmètre produit et les décisions techniques sont définis dans **[`MAURICARNET-BIBLE.md`](./MAURICARNET-BIBLE.md)**. Ce document est la référence obligatoire pour toute évolution.

## État du projet

Refonte V1 en cours sur une architecture **en ligne d’abord** : Next.js pour l’interface, Supabase/PostgreSQL comme source de vérité et Vercel pour l’hébergement. Le scoring et la synchronisation locale historique sont hors du nouveau périmètre.

## Prérequis

- Node.js 24
- Un projet Supabase
- npm

## Installation

```bash
npm ci
cp .env.example .env.local
npm run dev
```

Sous Windows, copier manuellement `.env.example` vers `.env.local` si `cp` n’est pas disponible.

Variables à renseigner :

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY` — serveur uniquement, jamais exposée dans le navigateur

## Contrôles

```bash
npm run typecheck
npm run lint
npm test
npm run build
```

La CI GitHub exécute ces quatre contrôles sur les pull requests et sur `master`.

## Structure

- `src/app` : pages et routes Next.js
- `src/components` : composants d’interface
- `src/lib` : accès aux données et règles de calcul
- `supabase` : schéma et migrations
- `scripts` : outils d’administration ponctuels
- `.github/workflows` : intégration continue

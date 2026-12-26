# MauriCarnet — Bible produit et technique de la V1

> **Document directeur.** Toute implémentation doit servir la raison d'être du produit et respecter ce périmètre. Une évolution de ces décisions doit être explicitement validée puis reportée ici.

## 1. Raison d’être

MauriCarnet est une application mobile et tactile destinée aux petites et moyennes boutiques mauritaniennes.

Son objectif est de remplacer le carnet papier et les calculs dispersés pour aider le boutiquier à suivre simplement :

- ses **ventes** ;
- ses **encaissements** ;
- ses **ventes à crédit** ;
- ses **prêts d’argent** ;
- les **dettes de ses clients** ;
- les **remboursements partiels** ;
- éventuellement son **stock** et sa **marge**.

L’application doit être utilisable par une personne **non technique**, sans formation complexe et sans vocabulaire informatique ou financier inutile.

Le scoring et l’analyse avancée ne font pas partie de l’application boutiquier. Les données pourront servir plus tard dans un cadre séparé, mais la valeur immédiate pour le commerçant reste la priorité.

> **Principe directeur : aucune fonctionnalité ne doit compliquer ou ralentir une vente.**

---

# 2. Utilisateurs

## Boutiquier

Il veut :

- vendre rapidement ;
- retrouver un client ;
- savoir combien on lui doit ;
- enregistrer un paiement partiel ;
- prêter de l’argent sans le confondre avec une vente ;
- connaître son activité quotidienne.

## Administrateur MauriCarnet

Il veut :

- suivre l’adoption de l’application ;
- consulter les boutiques inscrites et leur activité ;
- examiner les ventes, créances et remboursements ;
- exporter les données en CSV ;
- préparer des jeux de données exploitables ultérieurement dans Python ou R.

L’espace admin sera **en lecture seule** dans la V1.

---

# 3. Périmètre fonctionnel de l’application boutiquier

## 3.1 Navigation

L’application s’ouvre directement sur **Vendre**.

Quatre entrées principales :

1. **Vendre**
2. **Clients**
3. **Stock**
4. **Plus** — rapports, langue et réglages

Le scoring, les notations de risque et les indicateurs financiers complexes disparaissent de l’interface.

---

## 3.2 Vente tactile

L’écran de vente comporte :

- une recherche de produit ;
- des catégories ;
- les produits favoris ;
- une grille de produits avec **emoji, nom et prix** ;
- un bouton permanent **Vendre un montant libre** ;
- un ticket affichant les articles et le total ;
- un bouton **Encaisser**.

### Ticket

Le ticket accepte :

- plusieurs produits ;
- plusieurs quantités ;
- des produits à l’unité ;
- des produits au poids ou au volume ;
- une ou plusieurs ventes libres.

Chaque ligne permet de modifier :

- la quantité ;
- le montant de la ligne lorsque cela est pertinent ;
- ou de retirer l’article.

Sur mobile, le ticket est présenté dans un panneau inférieur. Sur tablette et ordinateur, il reste visible à droite du catalogue.

### Vente simple

Le parcours cible est :

1. Toucher un produit.
2. Toucher **Encaisser**.
3. Confirmer le montant déjà rempli.

---

## 3.3 Vente d’un montant libre

Cette fonction permet de vendre sans créer de produit.

Le boutiquier saisit :

- le **montant**, obligatoire ;
- une **description**, facultative ;
- éventuellement un prix d’achat pour le calcul de marge.

Exemples :

- divers ;
- recharge téléphonique ;
- légumes ;
- petites courses ;
- service ponctuel.

### Règles

- Aucun produit requis.
- Aucun effet sur le stock.
- La vente compte dans le chiffre d’affaires.
- Sans coût d’achat, elle est exclue du bénéfice calculé.
- Une vente libre peut être payée comptant ou partiellement, ou ajoutée à la dette d’un client.

Le ticket peut mélanger des produits du catalogue et des ventes libres.

---

## 3.4 Paiement

Deux choix simples :

### Payé

- Montant rempli par défaut.
- Possibilité de saisir le montant remis par le client.
- Si ce montant dépasse le total, affichage de la **monnaie à rendre**.
- L’excédent ne devient ni du bénéfice ni une dette négative.

### Crédit

- Client obligatoire.
- Acompte facultatif.
- Affichage avant validation :
  - total ;
  - montant payé maintenant ;
  - reste à payer.

### Sécurité de l’enregistrement

- Bouton désactivé pendant l’enregistrement.
- Confirmation uniquement après réponse du serveur.
- Clé d’idempotence pour empêcher les doublons après un double toucher ou une nouvelle tentative.
- Message clair en cas de coupure : **« Vente non enregistrée. Vérifiez la connexion et réessayez. »**

---

# 4. Produits et catalogue mauritanien

## 4.1 Produit

Un produit comporte :

- un nom français ;
- un nom arabe facultatif ;
- un emoji ;
- une catégorie ;
- un prix de vente ;
- un prix d’achat facultatif ;
- une unité ;
- un stock facultatif ;
- un état actif ou archivé ;
- un indicateur favori.

Unités proposées :

- pièce ;
- paquet ;
- sachet ;
- kg ;
- litre ;
- bouteille ;
- bidon ;
- plateau.

Si le stock n’est pas renseigné, le produit reste vendable sans suivi de quantité. S’il est renseigné, la vente vérifie et décrémente le stock.

Les produits utilisés dans l’historique sont **archivés**, pas supprimés.

## 4.2 Catalogue de démarrage

Un catalogue facultatif sera proposé à l’inscription, sans prix prédéfinis.

| Catégorie | Exemples |
|---|---|
| Produits de base | 🍚 Riz · 🌾 Farine · 🍬 Sucre · 🛢️ Huile · 🍝 Pâtes · 🧂 Sel |
| Thé et petit-déjeuner | 🍵 Thé vert · ☕ Café · 🥛 Lait · 🥖 Pain · 🍪 Biscuits · 🧀 Fromage · 🌴 Dattes |
| Boissons et frais | 💧 Eau · 🥤 Soda · 🧃 Jus · 🧊 Glace · 🥚 Œufs |
| Fruits, légumes et condiments | 🧅 Oignons · 🥔 Pommes de terre · 🍌 Bananes · 🥕 Carottes · 🧄 Ail · 🌶️ Piment · 🥫 Tomate · 🥜 Arachides |
| Hygiène et entretien | 🧼 Savon · 🧺 Lessive · 🧴 Shampooing · 🪥 Dentifrice · 🧻 Papier toilette · 🧽 Éponge · 🪒 Rasoir |
| Maison et énergie | 💡 Ampoule · 🔋 Piles · 🔌 Matériel électrique · 🕯️ Bougies · 🔥 Gaz · 🪵 Charbon · 🪣 Seau · 🧹 Balai |
| Téléphone et services | 📱 Crédit téléphonique · 💳 Carte SIM ou recharge |

Principes :

- un seul emoji par produit ;
- le nom reste toujours visible ;
- noms français et arabes dans le catalogue de départ ;
- aucun prix imposé ;
- produits modifiables ou archivables ;
- favoris accessibles en premier.

---

# 5. Clients, crédits, prêts et dettes

## 5.1 Création d’un client

Formulaire minimal :

- **Nom** — obligatoire ;
- **Téléphone** — facultatif ;
- **Dette actuelle** — facultative.

La dette actuelle permet de transférer le solde du carnet papier. Elle est enregistrée comme **dette initiale**, sans augmenter les ventes ou les bénéfices.

## 5.2 Fiche client

La fiche présente :

- le nom ;
- le téléphone ;
- le **reste à récupérer** ;
- deux actions principales :
  - **Encaisser**
  - **Nouveau prêt**
- l’historique chronologique.

## 5.3 Types de créance

| Opération | Dette | Ventes | Stock |
|---|---:|---:|---:|
| Vente à crédit | Augmente | Compte comme une vente | Diminue si suivi |
| Prêt d’argent | Augmente | Ne compte pas comme une vente | Aucun effet |
| Dette initiale | Augmente | Ne compte pas comme une vente | Aucun effet |
| Remboursement | Diminue | Ne crée pas une nouvelle vente | Aucun effet |

Le remboursement du principal d’un prêt n’est pas un bénéfice.

## 5.4 Remboursement

Le bouton **Encaisser** ouvre un grand clavier numérique.

Règles :

- montant strictement positif ;
- paiement appliqué à la créance la plus ancienne par défaut ;
- possibilité de choisir une autre créance ;
- refus ou traitement explicite d’un montant supérieur au solde ;
- mise à jour atomique du paiement, des créances et du solde ;
- historique conservé.

---

# 6. Rapports boutiquier

Les rapports utilisent des termes simples :

- **Ventes**
- **Argent reçu des ventes**
- **Prêts accordés**
- **Remboursements reçus**
- **Reste à récupérer**
- **Bénéfice connu**

Périodes :

- aujourd’hui ;
- cette semaine ;
- ce mois ;
- période personnalisée.

Le bénéfice est calculé à partir des prix d’achat et de vente enregistrés **au moment de chaque vente**. Modifier un produit ne change donc plus les marges historiques.

Les ventes sans prix d’achat sont exclues du bénéfice, avec une explication discrète.

---

# 7. Design et expérience utilisateur

## 7.1 Direction visuelle

Interface minimaliste, claire et tactile.

| Rôle | Couleur |
|---|---|
| Fond | `#F5F7F5` |
| Surfaces | `#FFFFFF` |
| Texte principal | `#17231D` |
| Texte secondaire | `#66736B` |
| Action principale | `#087A55` |
| Bordures | `#DDE4DF` |

- Pas de dégradés ou de glassmorphism.
- Bordures fines et ombres très discrètes.
- Rouge réservé aux dettes et erreurs.
- Le **ticket de caisse** est l’élément visuel distinctif.
- Les tokens existants de Tailwind sont adaptés plutôt que dupliqués.

## 7.2 Typographie

- **Geist Sans** pour le français et les actions.
- **Noto Sans Arabic** pour l’arabe.
- **Geist Mono** pour les montants et totaux.

## 7.3 Tactile et accessibilité

- Zones tactiles de 48 à 56 px minimum.
- Aucun geste caché obligatoire.
- Boutons importants accompagnés de texte.
- Grand clavier numérique pour les montants.
- Zoom navigateur autorisé.
- Navigation clavier et focus visible.
- Contrastes AA.
- Respect de `prefers-reduced-motion`.
- Vraie prise en charge RTL.
- Vérification à 375, 768 et 1280 px.
- Aucun défilement horizontal.

Tous les écrans distants ont des états explicites :

- chargement ;
- erreur avec **Réessayer** ;
- liste vide avec action suivante.

---

# 8. Architecture technique

## 8.1 Choix général

- **Next.js/React** pour l’interface.
- **TypeScript strict**.
- **Tailwind CSS** pour les styles.
- **Supabase Auth** pour les comptes.
- **Supabase/PostgreSQL** comme unique source de vérité.
- **Vercel** pour l’hébergement Next.js et les routes admin.
- Application installable en PWA, mais cache limité aux ressources statiques.

## 8.2 Flux

```text
Application boutiquier
        │
        ├── Next.js / Vercel : interface et ressources statiques
        │
        └── Accès direct à Supabase
              ├── Auth
              ├── CRUD avec RLS
              └── RPC pour les opérations financières

Administration
        │
        └── Routes serveur Next.js
              ├── vérification du rôle admin
              ├── lecture agrégée
              ├── exports CSV
              └── journal d’audit
```

Les opérations courantes du boutiquier accèdent directement à Supabase afin d’éviter un détour inutile par une fonction Vercel.

Les routes admin restantes seront placées près de Supabase. Si la région `eu-west-1` est confirmée, la cible Vercel sera `dub1`.

## 8.3 Ce qui est supprimé

- Dexie et IndexedDB comme seconde base métier.
- La synchronisation bidirectionnelle.
- Le pull périodique de toutes les tables.
- Les faux identifiants locaux envoyés à Supabase.
- Le stockage manuel des JWT et PIN.
- Le chiffrement applicatif maison.
- Le scoring et son API.
- Le cache des réponses API par le Service Worker.

Aucune donnée importante n’étant à conserver, une recréation propre du schéma est préférable à une migration complexe. Un export de précaution sera tout de même réalisé.

---

# 9. Modèle de données

## Tables principales

### `boutiques`

Profil associé directement à l’identifiant UUID Supabase Auth.

### `categories`

Catégories propres à chaque boutique, avec traduction et emoji.

### `produits`

Nom, catégorie, prix, coût facultatif, unité, stock facultatif, favori et archivage.

### `clients`

Nom, téléphone facultatif et archivage. Le solde n’est pas modifié manuellement : il résulte des créances et remboursements.

### `ventes`

- boutique ;
- date ;
- total ;
- montant payé initialement ;
- clé d’idempotence.

### `lignes_ventes`

- produit facultatif ;
- description ;
- quantité ;
- unité ;
- prix de vente historique ;
- prix d’achat historique facultatif ;
- total de la ligne ;
- indicateur de vente libre.

### `creances`

- client ;
- type : `vente`, `pret` ou `dette_initiale` ;
- vente associée facultative ;
- montant initial ;
- montant restant ;
- date ;
- note ;
- statut ouvert ou soldé.

### `remboursements`

En-tête d’un remboursement reçu d’un client.

### `affectations_remboursements`

Montant affecté à chaque créance, permettant les remboursements partiels et l’historique exact.

### `journal_admin`

Trace des consultations sensibles et exports administrateurs.

---

# 10. Règles backend

Les règles financières sont appliquées côté PostgreSQL, pas seulement dans l’interface.

## `enregistrer_vente`

Dans une seule transaction :

1. valider les lignes et montants ;
2. recalculer le total côté serveur ;
3. vérifier les produits et leur propriétaire ;
4. contrôler le stock ;
5. créer la vente et ses lignes ;
6. décrémenter le stock ;
7. enregistrer le paiement initial ;
8. créer la créance si nécessaire ;
9. garantir l’idempotence.

## `enregistrer_pret`

Crée une créance de type `pret`, sans vente et sans stock.

## `enregistrer_remboursement`

Dans une seule transaction :

1. valider le montant ;
2. verrouiller les créances concernées ;
3. affecter le remboursement ;
4. empêcher un solde négatif ;
5. créer l’historique ;
6. garantir l’idempotence.

---

# 11. Sécurité et confidentialité

## Boutiques

- RLS sur toutes les tables exposées.
- `boutique_id = auth.uid()` pour chaque ligne.
- Politiques séparées pour lecture, création, modification et suppression.
- Tests explicites avec deux boutiques.
- Aucun accès `service_role` depuis le navigateur.
- Aucun PIN ou token stocké manuellement en clair.
- Limitation des tentatives de connexion.
- Validation des entrées côté interface et côté base.

## Admin

- Rôle lu depuis `app_metadata`.
- Vérification du rôle sur chaque route admin.
- `service_role` uniquement côté serveur.
- Lecture seule dans la V1.
- Journalisation des exports.
- Réponses privées avec `Cache-Control: private, no-store`.

## Future exploitation des données

Aucun partage avec des tiers dans la V1.

Avant tout scoring ou partage futur :

- information appropriée des utilisateurs ;
- consentement ou base d’utilisation adaptée ;
- pseudonymisation ou anonymisation ;
- séparation entre données de fonctionnement et jeux d’analyse.

---

# 12. Dashboard administrateur

## Indicateurs

- Nombre de boutiques.
- Boutiques actives sur 7 et 30 jours.
- Nombre de ventes.
- Montant des ventes.
- Prêts accordés.
- Remboursements reçus.
- Créances restantes.

## Tableau des boutiques

- Nom d’utilisateur.
- Date d’inscription.
- Dernière activité.
- Nombre de produits.
- Nombre de clients.
- Nombre de ventes.
- Total des ventes.
- Dettes en cours.

Fonctions :

- recherche ;
- filtres par activité et période ;
- tri ;
- pagination serveur ;
- détail d’une boutique.

Une boutique est active si elle a enregistré une vente, un prêt ou un remboursement sur la période.

---

# 13. Exports CSV

Exports globaux ou limités à une boutique et une période :

- `boutiques.csv`
- `produits.csv`
- `clients.csv`
- `ventes.csv`
- `lignes_ventes.csv`
- `creances.csv`
- `remboursements.csv`

Caractéristiques :

- UTF-8 ;
- dates ISO ;
- nombres bruts avec `.` décimal ;
- identifiants stables pour croiser les fichiers ;
- protection contre l’injection de formules CSV ;
- génération côté serveur ;
- aucune mise en cache ;
- export paginé ou borné pour éviter de charger toute la base.

Deux modes :

1. **Analyse** — données pseudonymisées, sans noms ni téléphones.
2. **Complet** — réservé à l’admin, avec confirmation et journalisation.

Pas de ZIP ni de système d’export asynchrone dans la première version.

---

# 14. Latence et hors ligne

## Version initiale

- Une seule requête RPC par opération financière.
- Aucun polling de synchronisation.
- Historiques paginés.
- Agrégations réalisées en SQL.
- Catalogue et favoris chargés de façon bornée.
- Cache uniquement pour les ressources statiques.
- Aucune fausse confirmation sans réponse du serveur.

## Hors ligne ultérieur

Seulement après mesure de la version en ligne :

- consultation de l’interface et du catalogue ;
- brouillons de ventes ;
- éventuellement file d’attente unidirectionnelle avec statut **en attente**.

Pas de retour à une synchronisation bidirectionnelle complète.

---

# 15. Étapes de réalisation

Chaque étape utilise une branche, une PR GitHub et une Preview Vercel. Aucune écriture directe sur `master`.

| Étape | Branche indicative | Résultat |
|---:|---|---|
| **1** | `chore/v2-foundation` | Nettoyage, suppression du scoring et de l’ancien moteur, dépendances corrigées, CI |
| **2** | `feat/database-core` | Nouveau schéma, RLS, RPC et tests financiers sur environnement Supabase de test |
| **3** | `feat/design-system` | Tokens, navigation, composants tactiles, clavier numérique, ticket et responsive |
| **4** | `feat/catalog-products` | Produits, catégories, emojis, favoris, stock facultatif et catalogue mauritanien |
| **5** | `feat/point-of-sale` | Ticket, montant libre, paiement, monnaie, crédit et idempotence |
| **6** | `feat/clients-receivables` | Clients, dette initiale, prêts et remboursements |
| **7** | `feat/shop-reports` | Rapports simples et marges historiques |
| **8** | `feat/admin-dashboard` | Dashboard admin en lecture seule |
| **9** | `feat/admin-csv-export` | Exports CSV, pseudonymisation et journal d’audit |
| **10** | `chore/delivery-hardening` | Tests complets, nettoyage, documentation et déploiement |

Les migrations Supabase de production et le déploiement final nécessitent une validation explicite.

---

# 16. Vérifications obligatoires

## Métier

- Vente comptant.
- Vente à crédit avec acompte.
- Ticket mélangeant produits et montant libre.
- Produit au poids ou au volume.
- Monnaie à rendre.
- Stock insuffisant avec annulation complète.
- Double toucher sans doublon.
- Prêt exclu des ventes.
- Dette initiale exclue des ventes.
- Remboursement partiel correctement affecté.
- Modification d’un prix sans changement de l’historique.

## Sécurité

- Une boutique ne peut pas lire ou modifier une autre boutique.
- Un boutiquier ne peut pas accéder à l’admin.
- Un export non authentifié est refusé.
- Les formules CSV sont neutralisées.
- Aucun secret ou PIN n’apparaît dans le code ou les logs.

## Interface

- Tests à 375, 768 et 1280 px.
- Navigation tactile et clavier.
- Français et arabe RTL.
- Console sans erreur.
- Chargement, erreur et vide sur chaque écran.
- Tests de perte réseau et de nouvelle tentative.

## Projet

- Typecheck.
- ESLint.
- Tests unitaires et d’intégration.
- Build Next.js.
- Semgrep.
- `EXPLAIN ANALYZE` des requêtes principales.
- Playwright avec captures mobile et desktop.

---

# 17. Critères de lancement

La V1 est prête lorsque :

- une première vente libre est possible sans configuration ;
- une vente normale se termine en trois actions ;
- un utilisateur non technique comprend les boutons sans formation ;
- les dettes papier peuvent être reprises avec **Dette actuelle** ;
- prêts, ventes à crédit et remboursements produisent des totaux exacts ;
- aucun double enregistrement n’est possible après retry ;
- l’application est confortable sur téléphone tactile ;
- le dashboard admin permet de suivre les boutiques ;
- les CSV sont directement exploitables dans Python/R ;
- tous les contrôles automatiques et le pilote utilisateur sont validés.

Un petit pilote auprès de quelques boutiquiers devra précéder l’ouverture plus large.

---

## Hors périmètre volontaire de la V1

- Scoring et analyse de risque.
- Partage de données avec des tiers.
- Import CSV.
- Codes-barres.
- Impression de reçus.
- Multi-caisses et multi-boutiques.
- Comptabilité avancée.
- Synchronisation hors ligne complète.

**Décision finale : construire d’abord un outil de caisse et de carnet de crédit simple, fiable et réellement adopté. La valeur analytique des données viendra ensuite, sans jamais compromettre l’utilité ni la confidentialité du produit boutiquier.**

# Guide CI/CD : GitHub Actions + Snowflake

## 1. Relier un workspace Snowflake au dépôt (OAuth, sans jeton personnel)

1. Exécuter `amorcage/03_integration_git_workspace.sql` (remplacer `MON_COMPTE`). La clause
   `API_USER_AUTHENTICATION = (TYPE = SNOWFLAKE_GITHUB_APP)` active OAuth2 ; sans elle, le formulaire
   du workspace ne propose que « Personal access token » ou « Public repository ».
2. *Workspaces > Create > From Git repository* : URL du dépôt, intégration `HELIORA_GITHUB`, connexion GitHub.
3. Clone refusé ? Dans GitHub : *Settings > Applications > Snowflake > Configure > Repository access*, ajouter le dépôt.

> **Piège :** l'application GitHub de Snowflake n'a pas la permission « Workflows ». Un push depuis le
> workspace qui modifie `.github/workflows/` est **rejeté**. Ces fichiers se modifient depuis GitHub
> (ou en local), puis on fait **Pull** dans le workspace.

## 2. Identités OIDC

GitHub remet à chaque job un jeton signé. Snowflake l'accepte si le **sujet** correspond exactement à
celui déclaré sur l'utilisateur de service. Il contient les identifiants **numériques** :

```
repo:<compte>@<id_compte>/<depot>@<id_depot>:environment:HELIORA_PROD
```

- `id_compte` : champ `id` de `https://api.github.com/users/<compte>`
- `id_depot` : champ `id` de `https://api.github.com/repos/<compte>/<depot>`

Le plus simple : lancer le workflow 10, qui échoue en affichant le sujet exact, puis le recopier :

```sql
ALTER USER SVC_HELIORA_PROD SET WORKLOAD_IDENTITY = (
  TYPE = OIDC
  ISSUER = 'https://token.actions.githubusercontent.com'
  SUBJECT = 'repo:...:environment:HELIORA_PROD');
```

## 3. Configuration du dépôt (Settings)

| Élément | Valeur |
|---|---|
| Variable de dépôt `SNOWFLAKE_ACCOUNT` | identifiant du compte (`ORG-COMPTE`) |
| Variable de dépôt `HELIORA_CI_ACTIVE` | `true` une fois tout configuré |
| Variable de dépôt `PROD_ALIMENTEE` | `true` après le premier chargement PROD |
| Environnement `HELIORA_STAGE` | variable `SNOWFLAKE_USER` = `SVC_HELIORA_STAGE` |
| Environnement `HELIORA_PROD` | variable `SNOWFLAKE_USER` = `SVC_HELIORA_PROD` |
| Environnement `HELIORA_APPROBATION` | *Required reviewers* (dépôt public, ou offre payante pour un privé) |
| Protection de `main` | exiger le check « Déployer et tester sur STAGE » |

## 4. Détail des workflows

**Communs aux quatre :** `permissions: id-token: write` (demande du jeton OIDC),
`snowflakedb/snowflake-actions@v3` avec `use-oidc: true`, et `-x` sur chaque commande `snow`
(connexion temporaire construite à partir des variables `SNOWFLAKE_*`).

**20 - Valider la pull request**
- `hygiene` : pas d'artefact commité, YAML valides, `profiles.yml` sans secret.
- `stage` : plan puis **deploy DCM STAGE**, lot initial, `snow dbt deploy`, build, lot complémentaire,
  build, contrôles. STAGE est donc toujours prêt : plus d'erreur « schéma STAGE introuvable ».
- `plan-prod` : ce que la fusion changera en PROD, sans rien appliquer.
- `concurrency: heliora-stage` : deux PR ne déploient jamais STAGE en même temps.

**30 - Déployer la production** : déclenché par la **fusion** (push sur main) si un chemin utile
change. Plan et deploy DCM, `snow dbt deploy`, `snow dbt execute ... build --target prod`. Un test
Silver en échec arrête la Gold : la PROD garde sa dernière version saine.

**40 - Surveillance nocturne** : `dbt source freshness`, `dbt test`, et `snow dcm plan` pour
**détecter une dérive** (une modification faite à la main en PROD).

### Pourquoi `--role` et `--warehouse` sur `snow dbt deploy` ?

Ce n'est pas redondant avec `profiles.yml` : la commande s'exécute hors de toute worksheet et doit
**créer l'objet DBT PROJECT** avant même que dbt lise son profil.

## 5. Le cycle d'une modification

| # | Où | Action | Déclenche |
|---|---|---|---|
| 1 | Workspace | Créer la branche `feature-...` | rien |
| 2 | Workspace | Modifier, tester en DEV | rien |
| 3 | Workspace | Commit, Push | rien (pas de PR) |
| 4 | GitHub | *Compare & pull request*, **Create pull request** | workflow 20 |
| 5 | Workspace | Correction, Commit, Push | workflow 20 (`synchronize`) |
| 6 | GitHub | Lire le plan PROD, **Merge pull request** | workflow 30 |
| 7 | Workspace | Revenir sur main, **Pull** | rien |

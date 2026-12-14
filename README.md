# HÉLIORA 2/3 · CI/CD Snowflake avec GitHub Actions

![Snowflake](https://img.shields.io/badge/Snowflake-DCM%20%2B%20dbt-29B5E8?logo=snowflake&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-OIDC-2088FF?logo=githubactions&logoColor=white)
![Sans secret](https://img.shields.io/badge/secrets-aucun-2E7D32)

Le projet [heliora-1-dcm-manuel](https://github.com/andrecarol/heliora-1-dcm-manuel), **industrialisé** :
les déploiements STAGE et PROD ne se font plus à la main mais par **GitHub Actions**, avec une
authentification **OIDC** (aucun mot de passe, aucun jeton stocké dans GitHub).

## La série HÉLIORA

| Dépôt | Étape | Ce qu'il ajoute |
|---|---|---|
| [heliora-1-dcm-manuel](https://github.com/andrecarol/heliora-1-dcm-manuel) | 1 | Socle DCM + dbt, déployé à la main dans DEV, STAGE, PROD |
| [heliora-2-github-actions](https://github.com/andrecarol/heliora-2-github-actions) | 2 | CI/CD : STAGE par pull request, PROD par fusion, surveillance nocturne |
| [heliora-3-vue-semantique](https://github.com/andrecarol/heliora-3-vue-semantique) | 3 | Vue sémantique RH, interrogeable en SQL et avec Cortex Analyst |

## Le cycle de vie d'une modification

```mermaid
flowchart LR
    A[Branche feature<br/>tests en DEV] -->|push| B[Pull request]
    B -->|workflow 20| C[STAGE déployé<br/>et testé]
    B -->|workflow 20| D[Plan DCM PROD<br/>à relire]
    C --> E{Fusion dans main}
    D --> E
    E -->|workflow 30| F[Approbation]
    F --> G[PROD : DCM puis dbt]
    G --> H[Contrôles de fumée]
    N[Chaque nuit] -->|workflow 40| P[Fraîcheur, tests,<br/>détection de dérive]
```

**Créer** la pull request valide (STAGE). **Fusionner** la pull request déploie (PROD).

## Les quatre workflows

| Fichier | Déclencheur | Rôle |
|---|---|---|
| [`10_verifier_connexion.yml`](.github/workflows/10_verifier_connexion.yml) | manuel | Teste OIDC et lance un plan DCM, sans rien modifier |
| [`20_valider_pull_request.yml`](.github/workflows/20_valider_pull_request.yml) | pull request vers main | Hygiène du dépôt, **déploiement et tests STAGE**, plan PROD |
| [`30_deployer_production.yml`](.github/workflows/30_deployer_production.yml) | fusion dans main, manuel | Approbation, DCM puis dbt en PROD, contrôles |
| [`40_surveillance_nocturne.yml`](.github/workflows/40_surveillance_nocturne.yml) | chaque nuit, manuel | Fraîcheur des sources, tests, **détection de dérive** |

> **Garde-fou :** tant que la variable de dépôt `HELIORA_CI_ACTIVE` ne vaut pas `true`, les jobs qui
> se connectent à Snowflake sont **ignorés** au lieu d'échouer. On l'active une fois la configuration terminée.

## Nouveautés par rapport à l'étape 1

| Fichier | Rôle |
|---|---|
| `.github/workflows/*.yml` | Les quatre workflows |
| `.github/pull_request_template.md` | Case « j'ai lu le plan DCM PROD » |
| `amorcage/02_identites_github_oidc.sql` | Utilisateurs de service `SVC_HELIORA_STAGE` et `SVC_HELIORA_PROD` (OIDC) |
| `amorcage/03_integration_git_workspace.sql` | Workspace Snowflake relié au dépôt, en OAuth2 |
| `controles/30_controles_ci.sql` | Assertions SQL exécutées par la CI |
| `donnees_demo/*.sql` | Le suffixe d'environnement vient de `snow sql -D "suffixe=_STAGE"` |

## Mise en route

Le guide complet est dans [`docs/cicd-github-actions.md`](docs/cicd-github-actions.md). En résumé :

1. Déployer l'étape 1 (amorçage, DCM DEV).
2. Exécuter `amorcage/02_identites_github_oidc.sql` avec le **sujet OIDC** de ce dépôt.
3. Créer les environnements GitHub `HELIORA_STAGE`, `HELIORA_PROD`, `HELIORA_APPROBATION` et les variables.
4. Lancer le workflow **10** pour valider la connexion.
5. Mettre `HELIORA_CI_ACTIVE` à `true`, puis lancer le workflow **30** à la main, case « charger_demo » cochée.

Contexte métier et résultats attendus : [`docs/contexte-metier.md`](docs/contexte-metier.md).

## Auteur

**André KONGA**, Senior Data Engineer (SnowPro Core, SnowPro Specialty Gen AI).

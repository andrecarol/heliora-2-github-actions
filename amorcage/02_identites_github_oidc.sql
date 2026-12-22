-- =====================================================================
-- amorcage/02_identites_github_oidc.sql
-- ---------------------------------------------------------------------
-- A EXÉCUTER UNE FOIS avec ACCOUNTADMIN, après 00_amorcage_compte.sql.
--
-- Rôle : créer DEUX utilisateurs de service qui se connectent SANS
-- MOT DE PASSE ni secret stocké dans GitHub, grâce à OIDC :
--   SVC_HELIORA_STAGE : environnement GitHub HELIORA_STAGE (workflow 20)
--   SVC_HELIORA_PROD  : environnement GitHub HELIORA_PROD  (workflows 20, 30, 40)
--
-- Principe : à chaque exécution, GitHub remet au job un jeton signé qui
-- décrit son origine. Snowflake n'accepte la connexion que si l'émetteur
-- (ISSUER) et le sujet (SUBJECT) correspondent EXACTEMENT.
--
-- FORMAT DU SUJET : il contient les identifiants NUMÉRIQUES du compte
-- GitHub et du dépôt (piège classique : on écrit seulement les noms) :
--     repo:<compte>@<id_compte>/<depot>@<id_depot>:environment:<ENV>
-- Obtenir les identifiants :
--     https://api.github.com/users/<compte>          -> champ "id"
--     https://api.github.com/repos/<compte>/<depot>  -> champ "id"
-- Ou lancer le workflow 10 : le sujet exact s'affiche dans l'erreur.
-- Un nouveau dépôt = un nouvel identifiant = un sujet à mettre à jour.
-- =====================================================================
USE ROLE ACCOUNTADMIN;

CREATE USER IF NOT EXISTS SVC_HELIORA_STAGE
  TYPE = SERVICE                               -- compte technique : pas de mot de passe, pas d'interface
  DEFAULT_ROLE = HELIORA_DCM_STAGE_OWNER       -- rôle de snow dcm plan/deploy
  DEFAULT_WAREHOUSE = HELIORA_WH_ADMIN
  COMMENT = 'GitHub Actions - environnement HELIORA_STAGE'
  WORKLOAD_IDENTITY = (
    TYPE = OIDC
    ISSUER = 'https://token.actions.githubusercontent.com'
    SUBJECT = 'repo:andrecarol@29734166/heliora-2-github-actions@1496357349:environment:HELIORA_STAGE'   -- A REMPLACER
  );
GRANT ROLE HELIORA_DCM_STAGE_OWNER TO USER SVC_HELIORA_STAGE;   -- DCM
GRANT ROLE HELIORA_CHARGEMENT      TO USER SVC_HELIORA_STAGE;   -- données de démo
GRANT ROLE HELIORA_TRANSFORMATION  TO USER SVC_HELIORA_STAGE;   -- dbt
GRANT ROLE HELIORA_LECTEUR_METIER  TO USER SVC_HELIORA_STAGE;   -- contrôle du masquage

CREATE USER IF NOT EXISTS SVC_HELIORA_PROD
  TYPE = SERVICE
  DEFAULT_ROLE = HELIORA_DCM_PROD_OWNER
  DEFAULT_WAREHOUSE = HELIORA_WH_ADMIN
  COMMENT = 'GitHub Actions - environnement HELIORA_PROD'
  WORKLOAD_IDENTITY = (
    TYPE = OIDC
    ISSUER = 'https://token.actions.githubusercontent.com'
    SUBJECT = 'repo:andrecarol@29734166/heliora-2-github-actions@1496357349:environment:HELIORA_PROD'    -- A REMPLACER
  );
GRANT ROLE HELIORA_DCM_PROD_OWNER  TO USER SVC_HELIORA_PROD;
GRANT ROLE HELIORA_CHARGEMENT      TO USER SVC_HELIORA_PROD;
GRANT ROLE HELIORA_TRANSFORMATION  TO USER SVC_HELIORA_PROD;
GRANT ROLE HELIORA_LECTEUR_METIER  TO USER SVC_HELIORA_PROD;

-- Corriger un sujet SANS recréer l'utilisateur (ses rôles sont conservés) :
-- ALTER USER SVC_HELIORA_PROD SET WORKLOAD_IDENTITY = (
--   TYPE = OIDC
--   ISSUER = 'https://token.actions.githubusercontent.com'
--   SUBJECT = 'repo:...:environment:HELIORA_PROD'
-- );

SHOW USER WORKLOAD IDENTITY AUTHENTICATION METHODS FOR USER SVC_HELIORA_STAGE;
SHOW USER WORKLOAD IDENTITY AUTHENTICATION METHODS FOR USER SVC_HELIORA_PROD;



GRANT ROLE HELIORA_LECTEUR_RH TO USER SVC_HELIORA_STAGE;
GRANT ROLE HELIORA_LECTEUR_RH TO USER SVC_HELIORA_PROD;
-- =====================================================================
-- amorcage/03_integration_git_workspace.sql
-- ---------------------------------------------------------------------
-- Rôle : permettre de créer un WORKSPACE Snowflake relié au dépôt GitHub
-- (Workspaces > Create > From Git repository).
--
-- Authentification retenue : OAuth2 via l'application GitHub de
-- Snowflake (aucun jeton personnel à créer ni à renouveler).
--   * Sans API_USER_AUTHENTICATION, le formulaire du workspace ne propose
--     que "Personal access token" ou "Public repository".
--   * Après connexion, autoriser le dépôt dans la configuration de
--     l'application GitHub "Snowflake" (Repository access), sinon le
--     clone est refusé.
--   * Limite connue : cette application n'a PAS la permission
--     "Workflows". Un push qui contient .github/workflows/ est rejeté
--     depuis le workspace : ajoute ou modifie ces fichiers depuis
--     l'interface GitHub (ou en local), jamais depuis le workspace.
-- =====================================================================
USE ROLE ACCOUNTADMIN;

--CREATE OR REPLACE API INTEGRATION HELIORA_GITHUB
  --API_PROVIDER = git_https_api
  --API_ALLOWED_PREFIXES = ('https://github.com/MON_COMPTE')   -- A REMPLACER
  --API_USER_AUTHENTICATION = (TYPE = SNOWFLAKE_GITHUB_APP)    -- OAuth2
  --ENABLED = TRUE
  --COMMENT = 'Workspaces Git du projet HELIORA';

-- Les rôles qui créent des workspaces doivent pouvoir utiliser l'intégration.
GRANT USAGE ON INTEGRATION HELIORA_GITHUB TO ROLE HELIORA_TRANSFORMATION;
GRANT USAGE ON INTEGRATION HELIORA_GITHUB TO ROLE HELIORA_DCM_DEV_OWNER;

DESCRIBE INTEGRATION HELIORA_GITHUB;

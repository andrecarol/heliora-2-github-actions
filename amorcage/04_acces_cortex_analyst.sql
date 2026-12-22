-- =====================================================================
-- amorcage/04_acces_cortex_analyst.sql            [NOUVEAU - ÉTAPE 3]
-- ---------------------------------------------------------------------
-- Rôle : permettre aux lecteurs d'interroger la vue sémantique en
-- langage naturel avec Cortex Analyst (Snowsight > AI & ML > Cortex Analyst).
-- Par défaut, le rôle de base SNOWFLAKE.CORTEX_USER est accordé à PUBLIC ;
-- si ton administrateur l'a retiré, ce script le redonne aux lecteurs.
-- =====================================================================
USE ROLE ACCOUNTADMIN;
GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE HELIORA_LECTEUR_RH;
GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE HELIORA_LECTEUR_METIER;

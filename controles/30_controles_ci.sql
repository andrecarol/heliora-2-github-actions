-- =====================================================================
-- controles/30_controles_ci.sql
-- ---------------------------------------------------------------------
-- Contrôles de "fumée" exécutés par GitHub Actions après dbt build :
--     snow sql -f controles/30_controles_ci.sql -D "suffixe=_STAGE" -x
--
-- Astuce d'assertion en SQL pur : 1 / IFF(condition, 1, 0).
-- Si la condition est fausse -> division par zéro -> la requête échoue
-- -> snow sql renvoie une erreur -> l'étape GitHub passe au rouge.
-- Les tests dbt contrôlent la qualité ; ici on vérifie que chaque
-- couche est alimentée et que la sécurité fonctionne.
-- =====================================================================
SET SUFFIXE = '<% suffixe %>';
USE ROLE HELIORA_TRANSFORMATION;
SET NOM_WH = 'HELIORA_WH_DBT' || $SUFFIXE;
USE WAREHOUSE IDENTIFIER($NOM_WH);
SET NOM_DB = 'HELIORA' || $SUFFIXE;
USE DATABASE IDENTIFIER($NOM_DB);

-- Bronze alimenté
SELECT 1 / IFF(COUNT(*) > 0, 1, 0) AS controle_bronze FROM BRONZE.RAW_SIRH_COLLABORATEURS;

-- Gold : le fait mensuel couvre le mois en cours
SELECT 1 / IFF(COUNT(*) > 0, 1, 0) AS controle_effectif_mois_courant
FROM GOLD.FCT_EFFECTIF_MENSUEL WHERE mois = DATE_TRUNC(MONTH, CURRENT_DATE());

-- Aucune ligne de fait sans version SCD2 (jointure point-in-time saine)
SELECT 1 / IFF(COUNT(*) = 0, 1, 0) AS controle_point_in_time
FROM GOLD.FCT_EFFECTIF_MENSUEL WHERE collaborateur_sk IS NULL;

-- L'objet DBT PROJECT est bien déployé dans cet environnement
SHOW DBT PROJECTS IN SCHEMA DBT_PROJETS;
SELECT 1 / IFF(COUNT(*) = 1, 1, 0) AS controle_objet_dbt FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

-- Sécurité : avec le rôle métier, la masse salariale est masquée (NULL)
-- USE SECONDARY ROLES NONE : la politique de masquage utilise
-- IS_ROLE_IN_SESSION(), qui compte aussi les rôles SECONDAIRES. Le compte
-- de service a aussi HELIORA_TRANSFORMATION (autorisé à voir les salaires) :
-- sans cette ligne, le contrôle verrait les salaires en clair.
USE ROLE HELIORA_LECTEUR_METIER;
USE SECONDARY ROLES NONE;
SET NOM_WH = 'HELIORA_WH_ANALYSE' || $SUFFIXE;
USE WAREHOUSE IDENTIFIER($NOM_WH);
SELECT 1 / IFF(SUM(salaire_mensuel_brut) IS NULL, 1, 0) AS controle_masquage
FROM GOLD.FCT_EFFECTIF_MENSUEL;


-- [ÉTAPE 3] La vue sémantique existe et répond, avec le rôle des analystes RH
USE ROLE HELIORA_LECTEUR_RH;
USE SECONDARY ROLES NONE;
SELECT 1 / IFF(COUNT(*) > 0, 1, 0) AS controle_vue_semantique
FROM SEMANTIC_VIEW(SEMANTIQUE.SV_RH_HELIORA DIMENSIONS agences.agence METRICS effectif.effectif_fin_de_mois);
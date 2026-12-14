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
USE WAREHOUSE IDENTIFIER('HELIORA_WH_DBT' || $SUFFIXE);
USE DATABASE IDENTIFIER('HELIORA' || $SUFFIXE);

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
USE ROLE HELIORA_LECTEUR_METIER;
USE WAREHOUSE IDENTIFIER('HELIORA_WH_ANALYSE' || $SUFFIXE);
SELECT 1 / IFF(SUM(salaire_mensuel_brut) IS NULL, 1, 0) AS controle_masquage
FROM GOLD.FCT_EFFECTIF_MENSUEL;

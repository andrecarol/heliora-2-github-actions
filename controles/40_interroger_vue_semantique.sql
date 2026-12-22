-- =====================================================================
-- controles/40_interroger_vue_semantique.sql                [ÉTAPE 3]
-- ---------------------------------------------------------------------
-- Interroger la vue sémantique EN SQL, comme le ferait un outil BI.
-- Chaque requête répond à une question RH réelle. On n'écrit ni
-- jointure, ni GROUP BY : la vue sémantique les génère.
-- Les mêmes questions peuvent être posées en français à Cortex Analyst
-- (Snowsight > AI & ML > Cortex Analyst > SV_RH_HELIORA).
-- =====================================================================
SET SUFFIXE = '_DEV';
USE ROLE HELIORA_LECTEUR_RH;
SET NOM_WH = 'HELIORA_WH_ANALYSE' || $SUFFIXE;
USE WAREHOUSE IDENTIFIER($NOM_WH);
SET NOM_DB = 'HELIORA' || $SUFFIXE;
USE DATABASE IDENTIFIER($NOM_DB);
USE SCHEMA SEMANTIQUE;

-- 0. Découvrir la vue : tables, dimensions, métriques, synonymes
SHOW SEMANTIC VIEWS;
DESCRIBE SEMANTIC VIEW SV_RH_HELIORA;

-- Q1. « Quel est l'effectif par agence à fin octobre 2026 ? »
SELECT * FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence
    METRICS effectif.effectif_fin_de_mois
    WHERE calendrier.mois = '2026-10-01'
) ORDER BY agence;

-- Q2. « Quel a été le taux de turnover par agence en 2025 ? »
SELECT agence, sorties, ROUND(effectif_moyen, 1) AS effectif_moyen, ROUND(100 * taux_turnover, 1) AS turnover_pct
FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence
    METRICS effectif.sorties, effectif.effectif_moyen, effectif.taux_turnover
    WHERE calendrier.annee = 2025
) ORDER BY turnover_pct DESC;

-- Q3. « Évolution mensuelle des embauches et des départs en 2026 »
SELECT * FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS calendrier.mois
    METRICS effectif.embauches, effectif.sorties
    WHERE calendrier.annee = 2026
) ORDER BY mois;

-- Q4. « Taux d'absentéisme par agence et par trimestre » (métrique DÉRIVÉE :
--      absences / effectif, deux faits différents)
SELECT agence, annee, trimestre, ROUND(100 * taux_absenteisme, 2) AS absenteisme_pct
FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence, calendrier.annee, calendrier.trimestre
    METRICS taux_absenteisme
) ORDER BY agence, annee, trimestre;

-- Q5. « Combien d'habilitations obligatoires sont expirées ou à renouveler, par agence ? »
SELECT * FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence, habilitations.habilitation
    METRICS habilitations.habilitations_expirees, habilitations.habilitations_a_renouveler
) ORDER BY agence;

-- Q6. « Productivité : kWc installés par salarié et par agence en 2026 »
SELECT * FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence
    METRICS chantiers.kwc_installes, effectif.effectif_moyen, kwc_par_salarie
    WHERE calendrier.annee = 2026
) ORDER BY kwc_par_salarie DESC;

-- Q7. Masquage : la même question, posée par le rôle métier.
--     La masse salariale revient à NULL : la vue sémantique respecte la
--     politique de masquage posée sur la table Gold.
USE ROLE HELIORA_LECTEUR_METIER;
USE SECONDARY ROLES NONE;   -- sinon tes autres rôles (secondaires) voient les salaires
SELECT * FROM SEMANTIC_VIEW(
    SV_RH_HELIORA
    DIMENSIONS agences.agence
    METRICS effectif.masse_salariale
    WHERE calendrier.mois = '2026-10-01'
);

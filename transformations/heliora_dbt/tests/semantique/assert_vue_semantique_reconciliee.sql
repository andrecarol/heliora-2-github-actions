-- =====================================================================
-- Test SINGULIER de RÉCONCILIATION de la vue sémantique     [ÉTAPE 3]
-- ---------------------------------------------------------------------
-- Interroge la vue sémantique comme le ferait la BI, puis compare au
-- même calcul écrit directement sur les tables Gold. Toute différence
-- (relation mal déclarée, métrique mal écrite) fait échouer le build.
--
-- SEMANTIC_VIEW( vue DIMENSIONS ... METRICS ... ) : Snowflake génère
-- lui-même les jointures et les agrégations. Ici, deux métriques de
-- deux faits DIFFÉRENTS (chantiers, effectif) sur la dimension conforme
-- agences.agence.
-- EQUAL_NULL compare en considérant NULL = NULL.
-- =====================================================================
WITH par_la_vue AS (
    SELECT *
    FROM SEMANTIC_VIEW(
        {{ ref('sv_rh_heliora') }}
        DIMENSIONS agences.agence
        METRICS chantiers.kwc_installes, effectif.embauches
    )
),
kwc_direct AS (
    SELECT a.agence_nom AS agence, SUM(c.puissance_kwc) AS kwc_installes
    FROM {{ ref('fct_chantier') }} AS c
    JOIN {{ ref('dim_agence') }} AS a ON a.agence_code = c.agence_code
    GROUP BY a.agence_nom
),
embauches_direct AS (
    SELECT a.agence_nom AS agence, COUNT_IF(e.est_entree_mois) AS embauches
    FROM {{ ref('fct_effectif_mensuel') }} AS e
    JOIN {{ ref('dim_agence') }} AS a ON a.agence_code = e.agence_code
    GROUP BY a.agence_nom
),
en_direct AS (
    SELECT COALESCE(k.agence, m.agence) AS agence, k.kwc_installes, m.embauches
    FROM kwc_direct AS k
    FULL OUTER JOIN embauches_direct AS m ON m.agence = k.agence
)
SELECT
    COALESCE(v.agence, d.agence) AS agence,
    v.kwc_installes AS kwc_vue,       d.kwc_installes AS kwc_direct,
    v.embauches     AS embauches_vue, d.embauches     AS embauches_direct
FROM par_la_vue AS v
FULL OUTER JOIN en_direct AS d ON d.agence = v.agence
WHERE NOT EQUAL_NULL(v.kwc_installes, d.kwc_installes)
   OR NOT EQUAL_NULL(v.embauches, d.embauches)

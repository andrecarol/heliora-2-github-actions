-- =====================================================================
-- 60_semantique / couche_semantique.sql          [NOUVEAU - ÉTAPE 3]
-- ---------------------------------------------------------------------
-- Rôle : préparer le terrain de la VUE SÉMANTIQUE, créée ensuite par dbt.
--   * un schéma dédié SEMANTIQUE ;
--   * le droit CREATE SEMANTIC VIEW pour dbt (rôle de base TRANSFORMATEUR) ;
--   * USAGE pour les lecteurs (le SELECT sur la vue est donné par un
--     post-hook dbt, car la vue est recréée à chaque build).
--
-- Leçon retenue : sans ce fichier déployé DANS L'ENVIRONNEMENT VISÉ, dbt
-- échoue avec "Insufficient privileges ... must have CREATE SEMANTIC VIEW".
-- Le même message apparaît si le bloc "semantique:" manque dans
-- dbt_project.yml : la vue part alors dans le schéma par défaut (SILVER).
-- =====================================================================

DEFINE SCHEMA {{ schema('SEMANTIQUE') }}
  COMMENT = 'Vues semantiques : vocabulaire metier RH et activite, pour la BI et Cortex Analyst';

GRANT USAGE ON SCHEMA {{ schema('SEMANTIQUE') }} TO DATABASE ROLE {{ role_base('TRANSFORMATEUR') }};
GRANT CREATE SEMANTIC VIEW ON SCHEMA {{ schema('SEMANTIQUE') }} TO DATABASE ROLE {{ role_base('TRANSFORMATEUR') }};

GRANT USAGE ON SCHEMA {{ schema('SEMANTIQUE') }} TO DATABASE ROLE {{ role_base('LECTEUR') }};

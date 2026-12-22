-- =====================================================================
-- SEMANTIQUE : sv_rh_heliora  (Snowflake Semantic View)       [ÉTAPE 3]
-- ---------------------------------------------------------------------
-- Une vue sémantique ne stocke AUCUNE donnée. Elle décrit, une seule
-- fois, le VOCABULAIRE MÉTIER au-dessus des tables Gold :
--   TABLES        tables logiques et leur clé primaire (= leur grain)
--   RELATIONSHIPS comment les joindre (faits -> dimensions conformes)
--   FACTS         valeurs ligne à ligne réutilisables
--   DIMENSIONS    axes d'analyse (regrouper, filtrer)
--   METRICS       indicateurs : la formule validée avec la DRH
-- Snowflake génère ensuite le SQL (jointures, agrégations) pour chaque
-- question : en SQL (SEMANTIC_VIEW), dans un outil BI, ou en langage
-- naturel avec Cortex Analyst.
--
-- Règles de syntaxe : ordre des clauses imposé ; WITH SYNONYMS après
-- "AS expression" ; COMMENT en dernier ; colonnes notées alias.colonne ;
-- pas d'apostrophe dans les textes (on écrit "d effectif").
-- =====================================================================
{{ config(
    post_hook = [
      "GRANT SELECT ON SEMANTIC VIEW {{ this }} TO ROLE HELIORA_LECTEUR_RH",
      "GRANT SELECT ON SEMANTIC VIEW {{ this }} TO ROLE HELIORA_LECTEUR_METIER"
    ]
) }}

TABLES (
  -- Dimensions conformes, partagées par plusieurs faits
  calendrier AS {{ ref('dim_mois') }}
    PRIMARY KEY (mois)
    WITH SYNONYMS ('periode', 'date')
    COMMENT = 'Un mois calendaire',
  agences AS {{ ref('dim_agence') }}
    PRIMARY KEY (agence_code)
    WITH SYNONYMS ('sites', 'implantations')
    COMMENT = 'Les agences HELIORA',
  postes AS {{ ref('dim_poste') }}
    PRIMARY KEY (poste_code)
    WITH SYNONYMS ('fonctions', 'metiers')
    COMMENT = 'Les postes et leur famille',

  -- Faits (le grain est donné par la clé primaire, parfois composée)
  effectif AS {{ ref('fct_effectif_mensuel') }}
    PRIMARY KEY (matricule, mois)
    WITH SYNONYMS ('effectifs', 'personnel', 'salaries')
    COMMENT = 'Photo mensuelle : une ligne par collaborateur et par mois de presence',
  absences AS {{ ref('fct_absence_mensuelle') }}
    PRIMARY KEY (absence_id, mois)
    WITH SYNONYMS ('arrets', 'conges')
    COMMENT = 'Jours d absence, ventiles par mois',
  chantiers AS {{ ref('fct_chantier') }}
    PRIMARY KEY (chantier_id)
    WITH SYNONYMS ('installations', 'poses')
    COMMENT = 'Chantiers photovoltaiques termines',
  habilitations AS {{ ref('fct_habilitation') }}
    PRIMARY KEY (matricule, habilitation_code)
    WITH SYNONYMS ('certifications', 'qualifications')
    COMMENT = 'Habilitations de securite des collaborateurs et leur statut'
)

RELATIONSHIPS (
  -- Plusieurs lignes de fait -> une ligne de dimension (N -> 1).
  -- Grâce aux dimensions conformes "calendrier" et "agences", on peut
  -- croiser des métriques de faits DIFFÉRENTS sur un même axe.
  effectif_mois        AS effectif (mois) REFERENCES calendrier,
  effectif_agence      AS effectif (agence_code) REFERENCES agences,
  effectif_poste       AS effectif (poste_code) REFERENCES postes,
  absences_mois        AS absences (mois) REFERENCES calendrier,
  absences_agence      AS absences (agence_code) REFERENCES agences,
  chantiers_mois       AS chantiers (mois) REFERENCES calendrier,
  chantiers_agence     AS chantiers (agence_code) REFERENCES agences,
  habilitations_agence AS habilitations (agence_code) REFERENCES agences,
  habilitations_poste  AS habilitations (poste_code) REFERENCES postes
)

FACTS (
  effectif.anciennete AS effectif.anciennete_mois
    COMMENT = 'Anciennete en mois a la fin du mois (ou au jour de sortie)',
  effectif.salaire_mensuel AS effectif.salaire_mensuel_brut
    COMMENT = 'Salaire brut mensuel en euros. NULL pour les roles sans acces aux salaires',
  effectif.jours_ouvres AS effectif.jours_ouvres_mois
    COMMENT = 'Jours ouvres du mois',
  absences.jours_absents AS absences.jours_ouvres_absents
    COMMENT = 'Jours ouvres d absence dans le mois',
  chantiers.puissance AS chantiers.puissance_kwc
    COMMENT = 'Puissance installee en kWc',
  chantiers.montant AS chantiers.montant_ht
    COMMENT = 'Montant facture hors taxes en euros'
)

DIMENSIONS (
  calendrier.mois AS calendrier.mois
    WITH SYNONYMS ('mois', 'periode mensuelle')
    COMMENT = 'Premier jour du mois',
  calendrier.annee AS calendrier.annee
    WITH SYNONYMS ('annee', 'exercice'),
  calendrier.trimestre AS calendrier.trimestre,
  agences.agence AS agences.agence_nom
    WITH SYNONYMS ('agence', 'site', 'ville')
    COMMENT = 'Nom de l agence',
  agences.region AS agences.region,
  postes.poste AS postes.poste_libelle
    WITH SYNONYMS ('poste', 'fonction', 'metier'),
  postes.famille_poste AS postes.famille_poste
    WITH SYNONYMS ('famille de poste', 'terrain ou support')
    COMMENT = 'TERRAIN, SUPPORT ou ENCADREMENT',
  effectif.type_contrat AS effectif.type_contrat
    WITH SYNONYMS ('contrat', 'type de contrat')
    COMMENT = 'CDI, CDD, ALTERNANCE ou INTERIM',
  effectif.motif_sortie AS effectif.motif_sortie
    WITH SYNONYMS ('motif de depart', 'raison du depart')
    COMMENT = 'DEMISSION, FIN_CDD, RUPTURE_CONVENTIONNELLE, LICENCIEMENT, RETRAITE',
  absences.motif_absence AS absences.motif
    WITH SYNONYMS ('type d absence', 'motif d absence')
    COMMENT = 'MALADIE, ACCIDENT_TRAVAIL, CONGES_PAYES ou FORMATION',
  chantiers.type_client AS chantiers.type_client
    WITH SYNONYMS ('segment client', 'particulier ou professionnel'),
  habilitations.habilitation AS habilitations.habilitation_libelle
    WITH SYNONYMS ('certification', 'habilitation'),
  habilitations.statut_habilitation AS habilitations.statut_habilitation
    COMMENT = 'EXPIREE, A_RENOUVELER (moins de 90 jours) ou VALIDE'
)

METRICS (
  -- ---------------------------------------------------------------
  -- Effectifs et mouvements (définitions validées avec la DRH)
  -- ---------------------------------------------------------------
  effectif.effectif_fin_de_mois AS COUNT_IF(effectif.est_present_fin_mois)
    WITH SYNONYMS ('effectif', 'headcount', 'nombre de salaries')
    COMMENT = 'Collaborateurs sous contrat le dernier jour du mois. A lire mois par mois : ne pas additionner plusieurs mois',
  effectif.effectif_moyen AS DIV0(COUNT_IF(effectif.est_present_fin_mois), COUNT(DISTINCT effectif.mois))
    WITH SYNONYMS ('effectif moyen')
    COMMENT = 'Moyenne des effectifs de fin de mois sur la periode demandee',
  effectif.embauches AS COUNT_IF(effectif.est_entree_mois)
    WITH SYNONYMS ('recrutements', 'entrees', 'arrivees')
    COMMENT = 'Collaborateurs dont la date d entree tombe dans la periode',
  effectif.sorties AS COUNT_IF(effectif.est_sortie_mois)
    WITH SYNONYMS ('departs')
    COMMENT = 'Collaborateurs dont la date de sortie tombe dans la periode',
  effectif.demissions AS COUNT_IF(effectif.est_sortie_mois AND effectif.motif_sortie = 'DEMISSION')
    WITH SYNONYMS ('departs volontaires'),
  effectif.taux_turnover AS DIV0(COUNT_IF(effectif.est_sortie_mois),
                                 DIV0(COUNT_IF(effectif.est_present_fin_mois), COUNT(DISTINCT effectif.mois)))
    WITH SYNONYMS ('turnover', 'taux de rotation', 'taux d attrition')
    COMMENT = 'Sorties de la periode divisees par l effectif moyen de la periode. Fraction entre 0 et 1',
  effectif.anciennete_moyenne_mois AS AVG(IFF(effectif.est_present_fin_mois, effectif.anciennete, NULL))
    WITH SYNONYMS ('anciennete moyenne')
    COMMENT = 'Anciennete moyenne des presents, en mois',
  effectif.masse_salariale AS SUM(effectif.salaire_mensuel)
    WITH SYNONYMS ('masse salariale', 'cout salarial')
    COMMENT = 'Somme des salaires bruts mensuels (euros). Visible uniquement par la RH',
  effectif.jours_ouvres_theoriques AS SUM(IFF(effectif.est_present_fin_mois, effectif.jours_ouvres, 0))
    COMMENT = 'Jours ouvres que les presents auraient du travailler',

  -- ---------------------------------------------------------------
  -- Absences
  -- ---------------------------------------------------------------
  absences.jours_absence AS SUM(absences.jours_absents)
    WITH SYNONYMS ('jours d absence'),
  absences.jours_absence_sante AS SUM(IFF(absences.est_absence_sante, absences.jours_absents, 0))
    WITH SYNONYMS ('jours d arret', 'jours de maladie')
    COMMENT = 'Jours ouvres d absence pour maladie ou accident du travail',
  absences.nb_absences AS COUNT(DISTINCT absences.absence_id)
    WITH SYNONYMS ('nombre d arrets'),

  -- ---------------------------------------------------------------
  -- Activité (chantiers)
  -- ---------------------------------------------------------------
  chantiers.nb_chantiers AS COUNT(chantiers.chantier_id)
    WITH SYNONYMS ('nombre d installations', 'nombre de chantiers'),
  chantiers.kwc_installes AS SUM(chantiers.puissance)
    WITH SYNONYMS ('puissance installee', 'kwc'),
  chantiers.chiffre_affaires_ht AS SUM(chantiers.montant)
    WITH SYNONYMS ('CA', 'chiffre d affaires'),

  -- ---------------------------------------------------------------
  -- Sécurité : habilitations des collaborateurs ACTIFS
  -- ---------------------------------------------------------------
  habilitations.habilitations_expirees AS COUNT_IF(habilitations.statut_habilitation = 'EXPIREE' AND habilitations.est_collaborateur_actif)
    WITH SYNONYMS ('certifications expirees'),
  habilitations.habilitations_a_renouveler AS COUNT_IF(habilitations.statut_habilitation = 'A_RENOUVELER' AND habilitations.est_collaborateur_actif)
    WITH SYNONYMS ('certifications a renouveler'),

  -- ---------------------------------------------------------------
  -- Métriques DÉRIVÉES : sans préfixe de table, elles combinent des
  -- métriques de tables différentes, alignées sur les dimensions
  -- conformes (mois, agence).
  -- ---------------------------------------------------------------
  taux_absenteisme AS DIV0(absences.jours_absence_sante, effectif.jours_ouvres_theoriques)
    WITH SYNONYMS ('absenteisme', 'taux d absenteisme')
    COMMENT = 'Jours ouvres d absence sante / jours ouvres theoriques des presents. Fraction',
  kwc_par_salarie AS DIV0(chantiers.kwc_installes, effectif.effectif_moyen)
    WITH SYNONYMS ('productivite', 'kwc par salarie')
    COMMENT = 'Puissance installee rapportee a l effectif moyen'
)

COMMENT = 'HELIORA - indicateurs RH (effectifs, turnover, absenteisme, habilitations) relies a l activite chantiers'

AI_SQL_GENERATION 'Les effectifs sont des photos de fin de mois : ne jamais additionner effectif_fin_de_mois sur plusieurs mois. Pour une annee ou un trimestre, utiliser effectif_moyen, ou filtrer sur le dernier mois de la periode. Les taux (turnover, absenteisme) sont des fractions : multiplier par 100 et arrondir a une decimale pour les afficher en pourcentage. Les montants sont en euros. Sans periode precisee, utiliser les 12 derniers mois complets.'

AI_QUESTION_CATEGORIZATION 'Refuser toute question qui demande le salaire, les absences ou le motif de depart d une personne nommee ou d un matricule : ce sont des donnees personnelles. Si une question parle d effectif sans preciser de periode, demander de preciser le mois ou l annee.'

{#
  =====================================================================
  Matérialisation personnalisée : vue_semantique          [ÉTAPE 3]
  ---------------------------------------------------------------------
  dbt sait créer des tables et des vues, pas des SEMANTIC VIEW. Une
  matérialisation est une macro spéciale, une sorte de FONCTION appelée
  par dbt pour chaque modèle "materialized='vue_semantique'".
  Elle reçoit le corps compilé du modèle ({{ sql }} : les ref() sont
  déjà remplacés par les noms complets) et exécute :
      CREATE OR REPLACE SEMANTIC VIEW <base>.SEMANTIQUE.<modèle> <corps>

  Pourquoi pas un package ? Il imposerait "dbt deps" (accès réseau
  sortant depuis Snowflake). Ces lignes suffisent et restent lisibles.
  =====================================================================
#}
{% materialization vue_semantique, adapter='snowflake' -%}

  {#-
    1. Adresse complète de l'objet : base et schéma de la cible, nom du
       fichier. type='view' car dbt ne connaît pas de type "semantic view" ;
       aucune requête n'est envoyée ici, c'est une simple "fiche d'adresse".
  -#}
  {%- set relation_cible = api.Relation.create(
        database=this.database,
        schema=this.schema,
        identifier=this.identifier,
        type='view') -%}

  {#-
    2. Pre-hooks. run_hooks n'exécute que les hooks dont l'attribut
       "transaction" correspond au paramètre :
         inside_transaction=False -> hooks marqués before_begin()
         inside_transaction=True  -> hooks ordinaires (valeur par défaut)
       Appeler les DEUX garantit qu'aucun hook n'est ignoré en silence.
       (Sur Snowflake, dbt travaille en autocommit : c'est un filtre de
       familles de hooks, pas une vraie transaction.)
  -#}
  {{ run_hooks(pre_hooks, inside_transaction=False) }}
  {{ run_hooks(pre_hooks, inside_transaction=True) }}

  {#- 3. Instruction principale, nommée "main" (visible dans les journaux) -#}
  {%- call statement('main') -%}
    CREATE OR REPLACE SEMANTIC VIEW {{ relation_cible }}
    {{ sql }}
  {%- endcall -%}

  {#-
    4. Post-hooks : les GRANT SELECT aux lecteurs (hooks ordinaires),
       puis d'éventuels hooks after_commit().
  -#}
  {{ run_hooks(post_hooks, inside_transaction=True) }}
  {{ run_hooks(post_hooks, inside_transaction=False) }}

  {#-
    5. Valeur de retour OBLIGATOIRE : la liste des objets créés. dbt met
       à jour son cache ; un ref('sv_rh_heliora') pointe ensuite dessus.
  -#}
  {{ return({'relations': [relation_cible]}) }}

{%- endmaterialization %}

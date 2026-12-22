# Modèle en étoile de LaboDW

Une ligne de `dbo.FAIT_EXAMEN` représente une demande d’examen. La clé primaire est `num_demande`. Le fait conserve le montant réellement facturé, le délai de rendu et deux indicateurs binaires, `resultat_anormal` et `dans_delai`.

```mermaid
erDiagram
    DIM_DATE ||--o{ FAIT_EXAMEN : "cle_date"
    DIM_EXAMEN ||--o{ FAIT_EXAMEN : "cle_examen"
    DIM_SERVICE ||--o{ FAIT_EXAMEN : "cle_service"
    DIM_PRIORITE ||--o{ FAIT_EXAMEN : "cle_priorite"
    FAIT_EXAMEN {
        string num_demande PK
        int cle_date FK
        int cle_examen FK
        int cle_service FK
        int cle_priorite FK
    }
```

| Dimension | Source | Utilisation |
| --- | --- | --- |
| `DIM_DATE` | Calendrier du bloc 2 | Analyser les examens par date de prélèvement, mois, trimestre et année. |
| `DIM_EXAMEN` | `stg.EXAMEN_REF` | Regrouper par examen ou famille. Le tarif du référentiel est distinct du montant facturé stocké dans le fait. |
| `DIM_SERVICE` | `stg.SERVICE` | Comparer les services demandeurs et leurs pôles. |
| `DIM_PRIORITE` | `stg.PRIORITE` | Filtrer par priorité et utiliser son seuil de rendu pour déterminer `dans_delai` au chargement. |

Chaque fait doit pointer vers une ligne de chaque dimension. Les codes d’examen, de service et de priorité absents de leur référentiel aboutissent au membre « Inconnu », de clé −1. Cette règle conserve la demande dans les agrégats. Le calendrier couvre les dates prévues par le sujet.

## Relecture d’Amal

Comparer le grain et les quatre relations au [bloc 1 du script SQL](../sql/02_LaboDW_alimentation.sql). Vérifier dans la vue Modèle de Power BI que la dimension est du côté « 1 » et le fait du côté « plusieurs ». Consigner les résultats dans [la tâche #1](https://github.com/amalechchaari2/S2_Laboratoire/issues/1).

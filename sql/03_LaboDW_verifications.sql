/* Contrôles en lecture seule à exécuter après le script 02 dans SSMS.
   Sur les données initiales, attendre 6 300 faits, 520 830 MAD et 25 services inconnus. */
USE LaboDW;
GO

SELECT COUNT_BIG(*) AS examens_charges,
       COALESCE(SUM(montant_mad), 0) AS total_facture_mad,
       COUNT_BIG(CASE WHEN cle_service = -1 THEN 1 END) AS services_inconnus
FROM dbo.FAIT_EXAMEN;

-- Attendu après le chargement : zéro demande absente, excédentaire ou dont le prix diffère.
WITH demandes_source AS (
    SELECT DISTINCT num_demande, montant_mad
    FROM stg.EXAMEN
)
SELECT COUNT_BIG(CASE WHEN fait.num_demande IS NULL THEN 1 END) AS demandes_absentes,
       COUNT_BIG(CASE WHEN source.num_demande IS NULL THEN 1 END) AS demandes_excedentaires,
       COUNT_BIG(CASE WHEN source.montant_mad <> fait.montant_mad THEN 1 END) AS montants_differents
FROM demandes_source AS source
FULL OUTER JOIN dbo.FAIT_EXAMEN AS fait
    ON fait.num_demande = source.num_demande;

-- Attendu : zéro écart entre le drapeau stocké et le seuil de la priorité.
SELECT COUNT_BIG(*) AS ecarts_indicateur_delai
FROM dbo.FAIT_EXAMEN AS fait
JOIN dbo.DIM_PRIORITE AS priorite ON priorite.cle_priorite = fait.cle_priorite
WHERE fait.dans_delai <>
      CASE WHEN fait.delai_rendu_h <= priorite.delai_cible_h THEN 1 ELSE 0 END;

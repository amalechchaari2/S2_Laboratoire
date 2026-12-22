/* =====================================================================
   M357 · S2 Laboratoire · Clinique Ennour
   Amal Ech-Chaari et Wissal Sendoussi
   Prérequis : exécuter 01_LaboDW_donnees.sql pour créer LaboDW et remplir stg.
   Grain : une ligne de dbo.FAIT_EXAMEN représente un examen demandé,
   identifié par stg.EXAMEN.num_demande.
   Exécuter le script entier pour reconstruire et contrôler l'entrepôt.
   Après création du modèle, les blocs 2 à 4 se relancent ensemble.
   ===================================================================== */
USE LaboDW;
GO

/* ---------- Bloc 0 · Profilage de la staging area ---------- */
-- 0a. Compter les demandes et repérer les identifiants répétés.
SELECT COUNT(*) AS nb_lignes,
       COUNT(DISTINCT num_demande) AS nb_identifiants,
       COUNT(*) - COUNT(DISTINCT num_demande) AS nb_lignes_en_trop
FROM stg.EXAMEN;

SELECT num_demande, COUNT(*) AS nb_occurrences
FROM stg.EXAMEN
GROUP BY num_demande
HAVING COUNT(*) > 1
ORDER BY num_demande;

-- Comparer ce total aux lignes en trop pour distinguer les doublons exacts.
SELECT COUNT(*) AS nb_lignes_distinctes
FROM (SELECT DISTINCT * FROM stg.EXAMEN) AS examens_distincts;

-- 0b. Codes sans correspondance, comptés sur l'extrait brut.
-- Un résultat vide signifie qu'aucun code n'est absent.
SELECT e.code_examen, COUNT(*) AS nb_lignes
FROM stg.EXAMEN AS e
LEFT JOIN stg.EXAMEN_REF AS r ON r.code_examen = e.code_examen
WHERE r.code_examen IS NULL
GROUP BY e.code_examen
ORDER BY e.code_examen;

SELECT e.code_service, COUNT(*) AS nb_lignes
FROM stg.EXAMEN AS e
LEFT JOIN stg.SERVICE AS s ON s.code_service = e.code_service
WHERE s.code_service IS NULL
GROUP BY e.code_service
ORDER BY e.code_service;

SELECT e.code_priorite, COUNT(*) AS nb_lignes
FROM stg.EXAMEN AS e
LEFT JOIN stg.PRIORITE AS p ON p.code_priorite = e.code_priorite
WHERE p.code_priorite IS NULL
GROUP BY e.code_priorite
ORDER BY e.code_priorite;

-- 0c. Étendue des mesures brutes. Convertir le BIT pour pouvoir l'agréger.
SELECT N'delai_rendu_h' AS mesure,
       MIN(delai_rendu_h) AS minimum,
       MAX(delai_rendu_h) AS maximum,
       AVG(delai_rendu_h) AS moyenne
FROM stg.EXAMEN
UNION ALL
SELECT N'resultat_anormal',
       MIN(CAST(resultat_anormal AS DECIMAL(8,2))),
       MAX(CAST(resultat_anormal AS DECIMAL(8,2))),
       AVG(CAST(resultat_anormal AS DECIMAL(8,2)))
FROM stg.EXAMEN
UNION ALL
SELECT N'montant_mad', MIN(montant_mad), MAX(montant_mad), AVG(montant_mad)
FROM stg.EXAMEN;

SELECT MIN(date_prelevement) AS premier_prelevement,
       MAX(date_prelevement) AS dernier_prelevement
FROM stg.EXAMEN;
GO

/* ---------- Bloc 1 · Créer le modèle en étoile (schéma dbo) ---------- */
-- Relancer ce bloc recrée les tables dbo et efface leur contenu.
-- Supprimer d'abord le fait, qui référence les dimensions.
IF DB_NAME() <> N'LaboDW'
    THROW 50001, N'Le bloc 1 doit être exécuté dans LaboDW.', 1;

DROP TABLE IF EXISTS dbo.FAIT_EXAMEN;
DROP TABLE IF EXISTS dbo.DIM_EXAMEN;
DROP TABLE IF EXISTS dbo.DIM_SERVICE;
DROP TABLE IF EXISTS dbo.DIM_PRIORITE;
DROP TABLE IF EXISTS dbo.DIM_DATE;
GO

IF DB_NAME() <> N'LaboDW'
    THROW 50001, N'Le bloc 1 doit être exécuté dans LaboDW.', 1;

-- 1a. Dimension date fournie par le squelette.
CREATE TABLE dbo.DIM_DATE (
    cle_date          INT          NOT NULL CONSTRAINT PK_DIM_DATE PRIMARY KEY,  -- 20250314
    date_complete     DATE         NOT NULL,
    jour              INT          NOT NULL,
    mois              INT          NOT NULL,
    libelle_mois      NVARCHAR(20) NOT NULL,
    trimestre         INT          NOT NULL,
    annee             INT          NOT NULL,
    num_jour_semaine  INT          NOT NULL,   -- 1 = lundi … 7 = dimanche
    jour_semaine      NVARCHAR(20) NOT NULL,
    est_week_end      BIT          NOT NULL
);

-- 1b. Une dimension par référentiel, avec une clé de substitution.
-- Un tarif ou un délai cible peut être NULL pour le futur membre « Inconnu ».
CREATE TABLE dbo.DIM_EXAMEN (
    cle_examen       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DIM_EXAMEN PRIMARY KEY,
    code_examen      VARCHAR(6)        NOT NULL CONSTRAINT UQ_DIM_EXAMEN_CODE UNIQUE,
    libelle          NVARCHAR(60)      NOT NULL,
    famille          NVARCHAR(30)      NOT NULL,
    lieu_realisation NVARCHAR(20)      NOT NULL,
    tarif_mad        DECIMAL(8,2)      NULL
);

CREATE TABLE dbo.DIM_SERVICE (
    cle_service  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DIM_SERVICE PRIMARY KEY,
    code_service VARCHAR(6)        NOT NULL CONSTRAINT UQ_DIM_SERVICE_CODE UNIQUE,
    libelle      NVARCHAR(40)      NOT NULL,
    pole         NVARCHAR(30)      NOT NULL
);

CREATE TABLE dbo.DIM_PRIORITE (
    cle_priorite  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DIM_PRIORITE PRIMARY KEY,
    code_priorite VARCHAR(4)        NOT NULL CONSTRAINT UQ_DIM_PRIORITE_CODE UNIQUE,
    libelle       NVARCHAR(20)      NOT NULL,
    delai_cible_h INT               NULL
);

-- 1c. La date du fait est la date de prélèvement.
-- Les indicateurs 0/1 sont numériques pour permettre leur somme dans Power BI.
-- dans_delai sera calculé au chargement à partir du seuil de la priorité.
CREATE TABLE dbo.FAIT_EXAMEN (
    num_demande      VARCHAR(12)   NOT NULL CONSTRAINT PK_FAIT_EXAMEN PRIMARY KEY,
    cle_date         INT           NOT NULL CONSTRAINT FK_FAIT_EXAMEN_DATE REFERENCES dbo.DIM_DATE (cle_date),
    cle_examen       INT           NOT NULL CONSTRAINT FK_FAIT_EXAMEN_EXAMEN REFERENCES dbo.DIM_EXAMEN (cle_examen),
    cle_service      INT           NOT NULL CONSTRAINT FK_FAIT_EXAMEN_SERVICE REFERENCES dbo.DIM_SERVICE (cle_service),
    cle_priorite     INT           NOT NULL CONSTRAINT FK_FAIT_EXAMEN_PRIORITE REFERENCES dbo.DIM_PRIORITE (cle_priorite),
    delai_rendu_h    DECIMAL(5,1)  NOT NULL,
    resultat_anormal TINYINT       NOT NULL CONSTRAINT CK_FAIT_EXAMEN_RESULTAT CHECK (resultat_anormal IN (0, 1)),
    montant_mad      DECIMAL(8,2)  NOT NULL,
    dans_delai       TINYINT       NOT NULL CONSTRAINT CK_FAIT_EXAMEN_DELAI CHECK (dans_delai IN (0, 1))
);
GO

/* ---------- Bloc 2 · Charger DIM_DATE ---------- */
-- Les blocs 2 à 4 partagent une transaction de chargement.
IF DB_NAME() <> N'LaboDW'
    THROW 50002, N'Le chargement doit être exécuté dans LaboDW.', 1;

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Les faits doivent être supprimés avant les dimensions qu'ils référencent.
    DELETE FROM dbo.FAIT_EXAMEN;
    DELETE FROM dbo.DIM_DATE;
    SET LANGUAGE French;

    -- Une ligne par jour du 2024-01-01 au 2025-12-31.
    WITH nombres AS (
        SELECT TOP (731) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
        FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
    ),
    jours AS (
        SELECT DATEADD(DAY, i, DATEFROMPARTS(2024, 1, 1)) AS d
        FROM nombres
    )
    INSERT INTO dbo.DIM_DATE (
        cle_date, date_complete, jour, mois, libelle_mois, trimestre,
        annee, num_jour_semaine, jour_semaine, est_week_end
    )
    SELECT CONVERT(INT, CONVERT(CHAR(8), d, 112)),
           d, DAY(d), MONTH(d), DATENAME(MONTH, d), DATEPART(QUARTER, d),
           YEAR(d), DATEDIFF(DAY, '19000101', d) % 7 + 1, DATENAME(WEEKDAY, d),
           CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 >= 5 THEN 1 ELSE 0 END
    FROM jours;

    /* ---------- Bloc 3 · Charger les référentiels et les membres Inconnu ---------- */
    DELETE FROM dbo.DIM_EXAMEN;
    DELETE FROM dbo.DIM_SERVICE;
    DELETE FROM dbo.DIM_PRIORITE;

    SET IDENTITY_INSERT dbo.DIM_EXAMEN ON;
    INSERT INTO dbo.DIM_EXAMEN (cle_examen, code_examen, libelle, famille, lieu_realisation, tarif_mad)
    VALUES (-1, '?', N'Inconnu', N'Inconnu', N'Inconnu', NULL);
    SET IDENTITY_INSERT dbo.DIM_EXAMEN OFF;

    INSERT INTO dbo.DIM_EXAMEN (code_examen, libelle, famille, lieu_realisation, tarif_mad)
    SELECT code_examen, libelle, famille, lieu_realisation, tarif_mad
    FROM stg.EXAMEN_REF;

    SET IDENTITY_INSERT dbo.DIM_SERVICE ON;
    INSERT INTO dbo.DIM_SERVICE (cle_service, code_service, libelle, pole)
    VALUES (-1, '?', N'Inconnu', N'Inconnu');
    SET IDENTITY_INSERT dbo.DIM_SERVICE OFF;

    INSERT INTO dbo.DIM_SERVICE (code_service, libelle, pole)
    SELECT code_service, libelle, pole
    FROM stg.SERVICE;

    SET IDENTITY_INSERT dbo.DIM_PRIORITE ON;
    INSERT INTO dbo.DIM_PRIORITE (cle_priorite, code_priorite, libelle, delai_cible_h)
    VALUES (-1, '?', N'Inconnu', NULL);
    SET IDENTITY_INSERT dbo.DIM_PRIORITE OFF;

    INSERT INTO dbo.DIM_PRIORITE (code_priorite, libelle, delai_cible_h)
    SELECT code_priorite, libelle, delai_cible_h
    FROM stg.PRIORITE;

    /* ---------- Bloc 4 · Charger les faits au grain de la demande ---------- */
    -- Le PK signale toute répétition de num_demande avec des valeurs différentes.
    -- Sans priorité connue, aucun délai cible ne peut être validé : dans_delai = 0.
    WITH source_distincte AS (
        SELECT DISTINCT num_demande, date_prelevement, code_examen, code_service,
               code_priorite, delai_rendu_h, resultat_anormal, montant_mad
        FROM stg.EXAMEN
    )
    INSERT INTO dbo.FAIT_EXAMEN (
        num_demande, cle_date, cle_examen, cle_service, cle_priorite,
        delai_rendu_h, resultat_anormal, montant_mad, dans_delai
    )
    SELECT e.num_demande,
           CONVERT(INT, CONVERT(CHAR(8), e.date_prelevement, 112)),
           COALESCE(dex.cle_examen, -1),
           COALESCE(ds.cle_service, -1),
           COALESCE(dp.cle_priorite, -1),
           e.delai_rendu_h,
           e.resultat_anormal,
           e.montant_mad,
           CASE WHEN e.delai_rendu_h <= dp.delai_cible_h THEN 1 ELSE 0 END
    FROM source_distincte AS e
    LEFT JOIN dbo.DIM_EXAMEN AS dex ON dex.code_examen = e.code_examen
    LEFT JOIN dbo.DIM_SERVICE AS ds ON ds.code_service = e.code_service
    LEFT JOIN dbo.DIM_PRIORITE AS dp ON dp.code_priorite = e.code_priorite;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* ---------- Bloc 5 · Contrôles du chargement (fiche de preuves, partie B) ---------- */
-- 5a. Identifiants présents plusieurs fois dans l'extrait brut.
SELECT num_demande, COUNT(*) AS nb_occurrences
FROM stg.EXAMEN
GROUP BY num_demande
HAVING COUNT(*) > 1
ORDER BY num_demande;

-- 5b. Volumes chargés et rattachements au membre Inconnu.
SELECT N'DIM_DATE' AS table_entrepot, COUNT(*) AS nb_lignes,
       CAST(NULL AS INT) AS nb_faits_inconnus
FROM dbo.DIM_DATE
UNION ALL
SELECT N'DIM_EXAMEN', (SELECT COUNT(*) FROM dbo.DIM_EXAMEN),
       (SELECT COUNT(*) FROM dbo.FAIT_EXAMEN WHERE cle_examen = -1)
UNION ALL
SELECT N'DIM_SERVICE', (SELECT COUNT(*) FROM dbo.DIM_SERVICE),
       (SELECT COUNT(*) FROM dbo.FAIT_EXAMEN WHERE cle_service = -1)
UNION ALL
SELECT N'DIM_PRIORITE', (SELECT COUNT(*) FROM dbo.DIM_PRIORITE),
       (SELECT COUNT(*) FROM dbo.FAIT_EXAMEN WHERE cle_priorite = -1)
UNION ALL
SELECT N'FAIT_EXAMEN', COUNT(*), NULL
FROM dbo.FAIT_EXAMEN;

-- 5c. Comparer les demandes distinctes et le montant facturé stocké dans l'extrait.
WITH source_distincte AS (
    SELECT DISTINCT num_demande, date_prelevement, code_examen, code_service,
           code_priorite, delai_rendu_h, resultat_anormal, montant_mad
    FROM stg.EXAMEN
)
SELECT N'Staging (sans doublon)' AS source, COUNT(*) AS nb_lignes,
       COALESCE(SUM(montant_mad), 0) AS total_montant_mad
FROM source_distincte
UNION ALL
SELECT N'Entrepôt', COUNT(*), COALESCE(SUM(montant_mad), 0)
FROM dbo.FAIT_EXAMEN;
GO

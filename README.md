# S2 Laboratoire

Projet M357 d’Amal Ech-Chaari, Wissal Sendoussi et Aya Abrihmati sur l’activité du laboratoire de la Clinique Ennour. Les données sont fictives et couvrent les années 2024 et 2025.

## Reproduire les résultats

1. Sur un poste Windows équipé de SQL Server et de SQL Server Management Studio, exécuter le [script 01](sujets/S2_Laboratoire/01_LaboDW_donnees.sql). Ce script recrée la base de projet `LaboDW`.
2. Exécuter le [script 02](sql/02_LaboDW_alimentation.sql) sur la même instance. Le bloc 5c doit afficher **6 300 examens et 520 830 MAD** pour le staging dédoublonné et pour l’entrepôt.
3. Ouvrir le [rapport Power BI](powerbi/S2_Laboratoire.pbix) dans Power BI Desktop. Pour actualiser les données sur un autre poste, adapter le paramètre `ServeurLabo` au nom de l’instance SQL.

## Répartition du travail

| Membre | Responsabilité | Suivi |
| --- | --- | --- |
| Amal Ech-Chaari | [Modélisation en étoile et grain de la table de faits](docs/modele-etoile.md) | [Tâche 1](https://github.com/amalechchaari2/S2_Laboratoire/issues/1) |
| Wissal Sendoussi | [Profilage, chargement SQL et contrôles](sql/03_LaboDW_verifications.sql) | [Tâche 2](https://github.com/amalechchaari2/S2_Laboratoire/issues/2) |
| Aya Abrihmati | [Restitution, indicateurs et vérifications Power BI](docs/verification-power-bi.md) | [Tâche 3](https://github.com/amalechchaari2/S2_Laboratoire/issues/3) |

## Documents

- [Fiche de preuves](livrables_S2/fiche_preuves.pdf)
- [Présentation de soutenance](presentation/soutenance/presentation.pdf)
- [Présentation détaillée](presentation/version_longue/S2_Laboratoire_Presentation_Detaillee.pdf)
- [Guide de manipulation](presentation/version_longue/Guide_Amal_S2_Laboratoire.pdf)

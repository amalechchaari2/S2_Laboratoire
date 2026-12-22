# Vérifier le rapport Power BI S2 Laboratoire

Ouvrir [S2_Laboratoire.pbix](../powerbi/S2_Laboratoire.pbix) dans Power BI Desktop. Vérifier que le paramètre `ServeurLabo` pointe vers l’instance SQL chargée, puis actualiser le rapport. Les chiffres ci-dessous sont les attendus du jeu de données initial. Consigner les résultats réellement observés dans [la tâche #3](https://github.com/amalechchaari2/S2_Laboratoire/issues/3).

| Vérification | Résultat de référence |
| --- | --- |
| Année et Priorité sur Tout | 6 300 examens, 520 830 MAD, 10,48 h, 83,48 % dans le délai, 23,70 % de résultats anormaux |
| Année 2024, Priorité sur Tout | 3 000 examens et 248 280 MAD |
| Année 2025, Priorité sur Tout | 3 300 examens et 272 550 MAD |
| Familles, tous filtres sur Tout | Microbiologie en tête des retards avec 71,52 % |
| Services, tous filtres sur Tout | Urgences en tête du taux d’anomalies avec 29,03 % |
| Tableau TSH, tous filtres sur Tout | 29,98 h et 30,87 % avant le passage en interne. 5,64 h et 91,00 % depuis le 1er juin 2025. |

Si les cartes divergent des chiffres SQL, remettre les filtres sur Tout, vérifier `ServeurLabo` et actualiser le rapport. Si un écart subsiste, noter le filtre actif, la valeur attendue et la valeur observée. Revenir à l’affichage complet après les essais.

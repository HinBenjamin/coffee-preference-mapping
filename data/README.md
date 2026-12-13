# Données — préférence consommateur pour le café noir

## Source

- Jeu de données : « Consumer preference data for black coffee »
- Auteurs : William Ristenpart, Andrew R. Cotter, Jean-Xavier Guinard (UC Davis)
- Zenodo : record [7542610](https://zenodo.org/records/7542610)
- DOI : [10.25338/B8993H](https://doi.org/10.25338/B8993H)
- Licence : **CC0 1.0** (domaine public)

Fichier `raw/cotter_dataset.csv`, **non modifié** (3 186 lignes × 48 colonnes,
0 valeur manquante).

## Plan expérimental

118 consommateurs ont évalué 27 cafés (3 températures × 3 TDS × 3 taux
d'extraction), soit 3 186 dégustations. Chaque paire (juge, café) apparaît une
seule fois. Les identifiants personnels ont été supprimés par les auteurs.

## Publications associées

- Cotter, A. R., Batali, M. E., Ristenpart, W. D., & Guinard, J.-X. (2021).
  Consumer preferences for black coffee are spread over a wide range of brew
  strengths and extraction yields. *Journal of Food Science*, 86(1), 194–205.
  <https://doi.org/10.1111/1750-3841.15561>.
- Ristenpart, W. D., Cotter, A. R., & Guinard, J.-X. (2022). Impact of beverage
  temperature on consumer preferences for black coffee. *Scientific Reports*,
  12, 20621. <https://doi.org/10.1038/s41598-022-23904-4>.

## Dictionnaire des variables

| Variable | Description |
|---|---|
| `Judge` | Identifiant du consommateur (1–118) |
| `Cluster` | Segment de préférence publié (1 ou 2) |
| `Week` | Semaine de dégustation (1–3) |
| `Session Number` | Session de dégustation (1–18) |
| `Position` | Ordre de dégustation dans la session (1–10) |
| `Brew` | Condition cible `température-TDS-extraction`, ex. `87-1.0-16` |
| `Temp.x`, `TDS.x`, `PE.x` | Niveaux cibles (low/medium/high) |
| `Dose` | Masse de café moulu (g) |
| `Setting`, `Grind` | Réglages machine et broyeur |
| `Empty Carafe`, `Full Carafe`, `Brew Mass` | Masses (g) |
| `TDS__1` | Solides dissous mesurés (%) |
| `Percent Extraction` | Taux d'extraction calculé (%) |
| `pH` | pH de la boisson |
| `Initial NaOH`, `Final NaOH`, `Titration pH`, `Volume` | Titrage de l'acidité ; `Volume` = acidité titrable (mL) |
| `Brew Temperature`, `Pour Temp`, `90Sec Temp` | Températures mesurées (°C) |
| `Liking` | Appréciation hédonique (1–9) |
| `Temp` | Adéquation de la température, échelle JAR (1–5) |
| `Flavor.intensity`, `Acidity`, `Mouthfeel` | Adéquation JAR (1–5) |
| `Tea.floral` … `Rubber` | 17 attributs CATA binaires (0/1) |
| `Purchase.intent` | Intention d'achat (1–5) |

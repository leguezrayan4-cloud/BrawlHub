# BrawlHub — Changelog v2.0

## Nouvelles fonctionnalités

### 1 · Notifications (points 1, 2, nouveaux brawlers)
- **Réglages › Alertes › Notifications** : 3 interrupteurs indépendants
  - Changements de trophées (total + top 3 brawlers)
  - Nouvelles mises à jour de jeu
  - Nouveaux brawlers
- Vérifié à l'ouverture de l'app, au plus toutes les 10 minutes
- Jamais de spam : une alerte par changement détecté, pas par partie

### 3 · Graphique d'évolution des trophées
- Carte « Évolution des trophées » dans le profil joueur (déjà présente, améliorée)

### 5 · Recherche dans les Star Powers et Gadgets
- La barre de recherche de la liste brawlers cherche aussi dans les noms de Star Powers, Gadgets et Hypercharges

### 6 · Filtre par rareté
- Menu filtre : nouveau Picker « Rareté » (Common → Legendary, dans le bon ordre)

### 7 · Tri par trophées
- Nouveau tri « Trophées » (trophées du joueur connecté, du plus haut au plus bas)

### 8 · Favoris
- Toujours présents (étoile sur les cartes + filtre « Favoris seulement »)

### 9 · Comparaison de deux brawlers
- Action **Comparer** dans la barre d'outils de l'écran Brawlers, ouverte dans une feuille dédiée
- Sélection de deux brawlers, comparaison rareté / classe / star powers / gadgets / hypercharges / skins

### 10 · Widget iPhone
- Target `BrawlHubWidget` à ajouter dans Xcode (File › New › Target › Widget Extension)
- Affiche ton brawler le plus haut + ses trophées
- Rafraîchissement toutes les heures

### 11 · Thème clair / sombre / système
- Déjà présent dans Réglages › Affichage

### 12 · Langue anglaise
- En cours : app entièrement en français pour l'instant, préparation de la localisation planifiée

### 13 · Partage d'une fiche brawler
- Bouton « Partager » (↑) dans la barre de navigation de chaque fiche brawler
- Génère une image avec le nom, l'icône et tes trophées

### 14 · Historique des tags consultés
- Chips « Tags récents » au-dessus de la recherche dans l'onglet Joueur
- Réglages › Joueurs › Tags récents : liste complète, suppression individuelle ou totale

### 15 · Pull-to-refresh + date de mise à jour
- Pull-to-refresh sur le profil joueur
- Affichage de la date de dernière mise à jour au-dessus du profil

### 16 · Vider le cache
- Réglages › Données › « Vider le cache et recharger »

### 17 · Durée depuis la dernière MAJ
- Affiché dans la liste brawlers, le profil joueur et Réglages

### 18 · Accessibilité
- `.accessibilityElement(children: .combine)` sur les cartes brawlers et les tuiles de stats
- `.accessibilityLabel` descriptif sur toutes les cartes
- `.minimumScaleFactor` pour le Dynamic Type dans les cartes

### 20 · Corrections IA
- **Effet de frappe** : la réponse apparaît caractère par caractère (10 ms/car)
- **Historique complet** : les 20 derniers tours sont envoyés à l'API (pas seulement le dernier message)
- Bouton Stop annule le streaming en cours

### 21 · Navigation et barre du bas
- Les cinq onglets persistants sont **Brawlers**, **Modes**, **Mises à jour**, **IA** et **Réglages**
- La barre du bas garde un fond visible pour éviter que les cartes défilantes passent visuellement dessous
- **Comparer** reste accessible depuis Brawlers sans prendre une place permanente dans la navigation

## Fichiers modifiés ou créés
| Fichier | Statut |
|---|---|
| `BrawlHub/BrawlerListView.swift` | Modifié (rareté, trophées, recherche abilities) |
| `BrawlHub/BrawlerDetailView.swift` | Modifié (partage, accessibilité) |
| `BrawlHub/BrawlerCompareView.swift` | **Nouveau** |
| `BrawlHub/AIView.swift` | Modifié (streaming, historique complet) |
| `BrawlHub/PlayerView.swift` | Modifié (historique tags, pull-to-refresh, date MAJ) |
| `BrawlHub/ProfileHubView.swift` | Modifié (TagHistoryView, notifications 3 catégories) |
| `BrawlHub/MainTabView.swift` | Modifié (onglet Comparer ajouté) |
| `BrawlHub/TagHistory.swift` | **Nouveau** |
| `BrawlHubWidget/BrawlWidget.swift` | **Nouveau** (target séparée) |
| `project.yml` | Modifié (BrawlHubWidget target) |

## Instructions d'installation du Widget
1. Dans Xcode, **File › New › Target › Widget Extension**
2. Nom : `BrawlHubWidget`, cocher « Include Configuration Intent »
3. Remplacer le contenu généré par `BrawlHubWidget/BrawlWidget.swift`
4. Ajouter l'App Group `group.com.example.brawlhub` aux deux targets
5. Dans `BrawlHub`, stocker le tag dans `UserDefaults(suiteName: "group.com.example.brawlhub")`

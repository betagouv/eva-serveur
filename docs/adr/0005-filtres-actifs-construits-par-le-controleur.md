---
statut: accepté
tickets: EVA-1291
---

# Les filtres actifs d'une liste sont construits une fois, par le contrôleur

Une liste sortie d'ActiveAdmin ([ADR 0004](0004-sortir-d-activeadmin-page-par-page.md)) affiche ses filtres appliqués en tags (`FiltresListeComponent`) et, quand rien ne correspond, un message qui rappelle la recherche et les filtres : « Aucun résultat pour « saisie » », « … avec les filtres sélectionnés » ou « Aucun résultat pour les filtres sélectionnés ». Les tags et le message sont rendus par deux partials différentes, la barre de filtres et le tableau. Construire les tags demande des requêtes (libellé d'une structure, d'une campagne…) et, pour certaines listes, de ne lire que ce que le compte connecté a le droit de voir.

## Décision

- **Chaque ressource déclare une méthode `filtres_actifs` dans son `controller do`**, exposée en `helper_method` et mémorisée (`@filtres_actifs ||=`). Elle renvoie les tags construits par le `FiltresActifs` de la ressource, avec les relations restreintes par le contrôleur (`structures_filtrables`, `campagnes_accessibles`…). Les tags sont ainsi calculés une seule fois par requête et lus par les deux partials.
- **Le message se déduit des tags** : `FiltresListe::MessageAucunResultat.pour(filtres_actifs)`. Le tag de recherche porte la saisie (`Filtre#recherche`) ; la classe ne connaît ni les paramètres ni la construction des tags. Elle renvoie `nil` sans filtre, et le tableau garde alors son message générique.
- **`TableauComponent` reçoit un texte** (`message_aucun_resultat:`) et ne dépend pas de `FiltresListe`, pour rester utilisable par une liste sans filtres.

Pour brancher une nouvelle liste :

1. la méthode `filtres_actifs` dans le `controller do` de la ressource ;
2. `filtres_actifs: filtres_actifs` dans sa partial `_filtres` ;
3. le message passé au `TableauComponent` de sa partial `_tableau`, ou `filtres_actifs: filtres_actifs` passé à `admin/referentiels/_liste`, qui le calcule. `_liste` est partagée avec des référentiels sans filtres : les tags y sont une variable locale, vide par défaut.

## Options écartées

- **Un lambda passé à `liste_dsfr`** (`liste_dsfr filtres_actifs: ->(q) { … }`), évalué dans le contrôleur par le DSL : moins de lignes par ressource, mais on ne voit plus dans `app/admin/<ressource>.rb` ce qui est construit, ni avec quelles données.
- **Calculer le message dans `FiltresActifs`** : le tableau aurait eu besoin de l'objet entier et pas seulement des tags, ce qui obligeait à le faire circuler entre les partials et à déléguer `message_aucun_resultat` dans chaque `FiltresActifs` de ressource.
- **Construire les tags dans la partial `_filtres`**, comme avant : le tableau aurait dû les reconstruire, avec les mêmes requêtes une seconde fois.
- **Faire recevoir les tags à `TableauComponent`** pour qu'il calcule le message : toutes les vues s'écriraient pareil, mais le tableau dépendrait des filtres.

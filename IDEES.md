# Idées de nouvelles opérations — La Légion [FrenchPoint] Tanoa

Ce document propose cinq opérations à ajouter au catalogue actuel. Il ne modifie aucun code. Chaque idée a été pensée à partir de ce que le moteur de tâches fait déjà et des règles du projet.

## Base de l'analyse

**Opérations existantes :** Cargaison chimique, Documents secrets, HVT, DCA Tigris, Relais de transmission, Sauvetage d'otage. Elles reposent toutes sur le même schéma : atteindre un site, éliminer une garnison (`LL_fnc_spawnEnemyPatrols`), puis interagir avec un objet (`LL_fnc_taskActionRegister`).

**Mécaniques réutilisables :**
- Sites typés A (villages), B (littoral), C (jungle), D (infrastructures), E (complémentaire), choisis dynamiquement.
- Une tâche par objectif, avec succès ou échec géré par variables (`LL_g_taskInProgress`, etc.).
- Brouillage radio (`LL_Heli_Jammed`) qui coupe temporairement les appuis (drone, CAS).
- Appuis : CAS, drone, ravitaillement, extraction héliportée.
- Radio TTS avec sous-titres en 15 langues (`LL_fnc_radioMessage`).
- Échec immédiat si un civil est tué.
- Civils et ennemis parlent persan ; il n'y a aucune femme dans le mod.
- Minuteries avec compte à rebours (utilisées par le Tigris).

**Contraintes à respecter :** aucun mod tiers autre qu'OFrP (pas de CUP), ACE3 facultatif, pas de respawn, textes ajoutés dans les XML source puis `compile_stringtable.py`.

---

## 1. Convoi de contrebande (embuscade routière)

**Famille de site :** D (infrastructures), avec une route entre deux sites.
**Type :** Interception et destruction.

**Scénario :** le renseignement signale un convoi du Syndikat (2 ou 3 camions escortés par un véhicule armé) qui transporte des armes lourdes d'un dépôt vers la côte. La Légion doit l'arrêter avant qu'il n'atteigne le port.

**Déroulement :**
1. Le convoi démarre à une position éloignée et suit un trajet de waypoints sur route. Le drone peut le suivre : c'est une bonne raison d'utiliser l'appui de surveillance.
2. L'équipe choisit son point d'embuscade, avec une marge de temps avant l'arrivée du convoi.
3. Il faut immobiliser le véhicule de tête sans détruire les camions de cargaison, qui contiennent l'objectif : sécuriser ou détruire les caisses.
4. Le convoi essaie de forcer le passage. S'il atteint le port, la mission est un échec.

**Mise en œuvre :**
- Réutilise `LL_fnc_findVehicleSpot`, le système d'une tâche par camion et les patrouilles existantes.
- Nouveauté : mouvement de convoi, état « arrêté » ou « en fuite », minuterie de type Tigris.
- Variante : un camion transporte des otages ou des civils, ce qui ajoute la règle « pas de victime civile ».

---

## 2. Chantier de contrebande côtier (opération portuaire)

**Famille de site :** B (littoral).
**Type :** Sabotage et saisie.

**Scénario :** un cargo de pêche sert à acheminer la cargaison du Syndikat. Une équipe de pêcheurs locaux (civils) travaille sur le quai, mêlée à des gardes armés.

**Déroulement :**
1. Approche discrète : l'ennemi est plus nombreux au quai qu'à l'intérieur des terres, et les civils compliquent les tirs.
2. Poser des charges sur les cuves de carburant et sur le bateau, avec la même mécanique que les radios du relais de transmission.
3. Un patrouilleur ennemi arrive en renfort si l'alerte est donnée.
4. Évacuation en hélicoptère ou par la route avant la détonation.

**Mise en œuvre :**
- Les charges et la minuterie existent déjà dans la tâche de transmission.
- Les civils sont gérés par `LL_fnc_ambientCivilians` ; il faudrait leur donner un comportement « s'enfuir » à la première rafale.
- Il faut vérifier que les bateaux sont bien placés sur l'eau (la protection anti-noyade existe).

---

## 3. Évacuation d'un village (protection de civils)

**Famille de site :** A (villages).
**Type :** Défense et escorte.

**Scénario :** un village de Tanoa est menacé par un raid de représailles du Syndikat. La Légion doit regrouper les habitants et les conduire vers un point d'évacuation avant l'arrivée des assaillants.

**Déroulement :**
1. Les civils se rassemblent à un point central quand l'escouade leur parle (action sur le chef du village).
2. Une vague d'ennemis approche par deux axes ; il faut les retarder ou les intercepter.
3. Les civils suivent l'escouade vers l'hélicoptère d'évacuation. Chaque victime pèse sur la note finale ; un seuil de morts entraîne l'échec.
4. Fin lorsque tous les survivants sont à bord, ou au bout d'un délai fixé.

**Mise en œuvre :**
- Plus ambitieuse : escorte de PNJ civils avec `doFollow` et points de regroupement.
- Cohérent avec le lore, puisque la protection des civils est déjà une règle centrale.
- Il faut décider de la règle d'échec : l'échec immédiat actuel est trop sévère pour une escorte, donc prévoir un compteur de pertes pour cette seule mission.

---

## 4. Brouilleur de commandement (guerre électronique)

**Famille de site :** C (jungle) ou D (infrastructures).
**Type :** Infiltration et neutralisation, avec appuis perturbés.

**Scénario :** le Syndikat déploie un brouilleur radio qui coupe les communications de l'escouade. Pendant toute l'opération, les appuis (CAS, drone, ravitaillement) sont indisponibles tant que le brouilleur n'est pas détruit.

**Déroulement :**
1. Dès le briefing, le QG annonce que les appuis sont brouillés (`LL_Heli_Jammed` est déjà utilisé pour le Tigris).
2. L'équipe doit trouver l'antenne dans la jungle, avec une garnison dispersée en petits postes qu'on ne peut pas voir depuis le ciel.
3. Détruire ou désactiver le brouilleur, puis les appuis redeviennent disponibles avec message radio TTS.
4. Variante : plusieurs antennes à neutraliser dans un ordre précis.

**Mise en œuvre :**
- Facile à ajouter : la mécanique de brouillage existe déjà, ainsi que les messages TTS `STR_LL_Heli_Action_Unjammed`.
- Très immersif, car il change la façon de jouer le reste de la mission, sans nouveau modèle ni mécanique lourde.

---

## 5. Nuit sans lune : fouille d'un laboratoire souterrain

**Famille de site :** D (infrastructures), de préférence sur un site avec bâtiments.
**Type :** Infiltration discrète et destruction.

**Scénario :** un laboratoire clandestin produit des précurseurs toxiques dans un grand bâtiment industriel. L'opération se déroule de nuit et exige la discrétion : le laboratoire déclenche une alarme générale s'il est détecté.

**Déroulement :**
1. Approche à pied sans véhicule bruyant (le véhicule est laissé à distance).
2. À l'intérieur, plusieurs postes de gardes, avec des points d'accès (portes déjà gérées par le système de portes automatiques).
3. Objectif en deux temps : photographier ou saisir un échantillon, puis détruire le stock (réutilise l'action de charge).
4. Si l'alarme est déclenchée, des renforts arrivent par la route et l'extraction doit se faire sous pression.

**Mise en œuvre :**
- S'appuie sur `LL_fnc_findIndoorSpot`, les patrouilles à plusieurs niveaux d'alerte (`SAFE` puis `AWARE`) et la tâche des documents.
- Nouveauté : un état « alerte générale » partagé par tous les groupes ennemis.
- La météo et l'heure peuvent être imposées par la tâche (nuit, pluie).

---

## Recommandation de priorité

| Priorité | Idée | Pourquoi |
|---|---|---|
| 1 | Brouilleur de commandement | Effort faible, réutilise le brouillage et le TTS, effet fort sur le jeu. |
| 2 | Chantier côtier | Réutilise les charges et les civils ; apporte la famille B, peu utilisée. |
| 3 | Laboratoire de nuit | Demande un état d'alerte commun, mais profite des systèmes existants. |
| 4 | Convoi de contrebande | Demande une IA de convoi à fiabiliser. |
| 5 | Évacuation de village | Plus complexe : escorte de civils et nouvelle règle d'échec. |

## Points à valider avant d'implémenter

- Chaque idée doit avoir des tests solo et COOP, avec et sans ACE3.
- Ajouter les textes dans les XML source, avec les 15 langues et `Original` en anglais.
- Vérifier que les classes utilisées (bateaux, véhicules, civils) existent dans Arma 3 de base ou dans OFrP.
- Respecter les règles de sélection de sites : familles distinctes, premier site à 950 m de la LZ.

# SolarClimat

Application iOS et iPadOS de visualisation des données climatiques, d'estimation de la production photovoltaïque, de calcul de rentabilité et d'analyse des détections de feux par satellite.

Projet universitaire — développement mobile, année 2026–2027.

**Binôme :** VU NGOC HAI — VU THE DUC

## 1. Fonctionnalités

SolarClimat propose quatre onglets partageant le même lieu sélectionné.

| Onglet | Fonctionnalités |
| --- | --- |
| Climat | Températures moyennes annuelles depuis 1981 jusqu'à la dernière année complète, graphique et estimation du réchauffement. |
| Solaire | Estimation de la production photovoltaïque annuelle et mensuelle à partir de NASA POWER, configuration de l'installation et simulation avancée PVGIS. |
| Rentabilité | Calcul du gain annuel, du temps de retour sur investissement et des gains cumulés à partir du prix de l'électricité et des paramètres de l'installation. |
| Incendies | Recherche de détections satellitaires autour d'un lieu sur une période donnée, carte, statistiques, histogramme journalier et filtres de confiance. |

Le lieu est sélectionné par recherche textuelle (adresse, ville ou pays), par appui long sur une carte ou à partir de la position de l'appareil, sous réserve d'autorisation. Le géocodage inverse permet d'associer un nom aux coordonnées sélectionnées sur la carte. Les favoris sont personnalisables, accessibles depuis le menu de navigation et conservés entre deux exécutions. Les recherches récentes facilitent la sélection d'un lieu déjà consulté.

### Fonctionnalités bonus réalisées

- Comparaison de deux lieux : réchauffement, production solaire et rentabilité, avec des hypothèses économiques et photovoltaïques communes.
- Simulation PVGIS tenant compte de l'orientation et de l'inclinaison des panneaux.
- Histogramme journalier des détections de feux.
- Filtrage des détections par niveau de confiance.
- Interface adaptative pour iPhone et iPad, en fonction de la largeur disponible.

## 2. Environnement de développement

| Élément | Configuration |
| --- | --- |
| Langage | Swift |
| Framework | SwiftUI |
| IDE | Xcode 27 |
| Version minimale d'iOS / iPadOS | 17.0 (iOS et iPadOS) |
| Architecture | MVVM (Model–View–ViewModel) |
| Plateformes | iPhone et iPad |
| Tests | XCTest, URLProtocol pour les réponses réseau simulées |

Le projet utilise les frameworks natifs Apple. Une connexion Internet est nécessaire pour consulter des données non présentes dans le cache et utiliser les services de géocodage.

## 3. Installation et lancement

### 3.1. Récupération du projet

Cloner le dépôt Git fourni avec le rendu, ou décompresser l'archive du projet. Ouvrir `SolarClimat.xcodeproj` dans Xcode, sélectionner le scheme `SolarClimat` et un simulateur iPhone ou iPad compatible avec le Deployment Target.

Pour exécuter l'application sur un appareil physique, configurer au besoin l'équipe de signature dans **Signing & Capabilities**.

### 3.2. Configuration de la clé NASA FIRMS

NASA POWER, PVGIS, Nominatim et les données publiques de la CRE ne nécessitent pas de clé pour les requêtes utilisées. NASA FIRMS nécessite une `MAP_KEY` gratuite.

1. Demander une clé personnelle sur le site [NASA FIRMS — MAP_KEY](https://firms.modaps.eosdis.nasa.gov/api/map_key/).
2. À côté de `Config.xcconfig`, copier `Secrets.example.xcconfig` vers `Secrets.xcconfig` :

   ```bash
   cp Secrets.example.xcconfig Secrets.xcconfig
   ```

3. Ouvrir `Secrets.xcconfig` et renseigner la clé reçue :

   ```xcconfig
   FIRMS_MAP_KEY = VOTRE_CLE_PERSONNELLE
   ```

4. Vérifier que les configurations de compilation Debug et Release utilisent `Config.xcconfig` et que la propriété `FIRMS_MAP_KEY` de l'Info.plist de la cible contient `$(FIRMS_MAP_KEY)`.

`Config.xcconfig` définit une valeur vide par défaut et inclut le fichier local s'il existe :

```xcconfig
FIRMS_MAP_KEY =
#include? "Secrets.xcconfig"
```

La clé est lue à l'exécution via `APIConfiguration`. Le fichier `Secrets.xcconfig` est exclu de Git par `.gitignore` et ne doit pas être ajouté à l'archive de rendu. Le fichier d'exemple ne contient aucune clé réelle. Sans clé valide, les autres onglets restent utilisables ; la recherche FIRMS nécessite une configuration correcte.

> Cette méthode évite de publier la clé dans le dépôt. Elle ne constitue pas un coffre-fort : la valeur est intégrée à la configuration de l'application compilée.

### 3.3. Compilation

- Sélectionner la cible et le simulateur dans Xcode.
- Compiler avec `⌘B` puis lancer avec `⌘R`.
- Autoriser la géolocalisation uniquement si l'on souhaite utiliser la position actuelle. La recherche manuelle reste disponible en cas de refus.
- Dans le simulateur, une position de test peut être définie depuis le menu **Features > Location**.

## 4. Architecture et organisation du code

Le projet suit une architecture MVVM. Les vues SwiftUI présentent les données et transmettent les actions de l'utilisateur aux ViewModels. Les ViewModels gèrent les états, coordonnent les services et appellent les fonctions de calcul. Les services isolent l'accès aux sources de données et renvoient des modèles typés.

```text
SolarClimat/
├── App/              État partagé (AppState)
├── Models/           Modèles métier et DTO
├── Views/            Écrans SwiftUI et composants réutilisables
├── ViewModels/       États observables et orchestration
├── Services/         Requêtes réseau, géocodage et caches
├── Calculations/     Calculs indépendants de l'interface et du réseau
└── Assets.xcassets/  Ressources graphiques
SolarClimatTests/    Tests unitaires
```

Ce schéma décrit les responsabilités des dossiers principaux ; les fichiers de configuration et les fichiers racine Xcode ne sont pas tous représentés.

### Principes techniques

- `@Observable`, `@State` et `@Environment` pour les états locaux et partagés. `AppState` conserve notamment le lieu, les favoris et les hypothèses communes aux écrans.
- `TabView` et `NavigationStack` pour la navigation ; `AdaptiveFeatureLayout`, `GeometryReader` et `AnyLayout` pour l'adaptation à la largeur.
- `URLSession`, `URLComponents` et `async/await` pour les appels HTTP ; `TaskGroup` pour les requêtes FIRMS parallèles par lots limités.
- `Codable` et `JSONDecoder` pour le JSON ; parseurs dédiés pour les CSV de la CRE et de FIRMS.
- Fonctions de calcul pures pour le climat, le solaire, la rentabilité et les statistiques de détection.
- États de chargement, de succès, d'erreur et d'absence de données ; possibilité de relancer les requêtes en cas d'échec.
- Injection de `URLSession` dans les services testés afin de substituer des réponses locales aux réponses réseau.
- `UserDefaults` pour les favoris, l'historique et les caches de données. Le cache solaire a une durée de validité de 30 jours et conserve jusqu'à dix entrées. La période climatique fait partie de la clé du cache climat. L'interface signale l'utilisation des données en cache.

## 5. Sources de données et frameworks

### API et sources externes

| Source | Données utilisées | Format / accès |
| --- | --- | --- |
| [NASA POWER](https://power.larc.nasa.gov/docs/services/api/) | Température à 2 m (`T2M`) et irradiation horizontale en conditions réelles (`ALLSKY_SFC_SW_DWN`) | JSON, sans clé |
| [NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/api/area/) | Détections de feux actifs, coordonnées, date, confiance, FRP | CSV, MAP_KEY |
| [CRE — historique des TRVE](https://www.cre.fr/documents/open-data/historique-des-tarifs-reglementes-de-vente-delectricite-pour-les-consommateurs-residentiels.html) | Tarifs réglementés de vente d'électricité, option Base | CSV, sans clé |
| [PVGIS — Commission européenne / JRC](https://joint-research-centre.ec.europa.eu/photovoltaic-geographical-information-system-pvgis/using-pvgis-5/api-non-interactive-service_en) | Production photovoltaïque tenant compte de l'orientation, de l'inclinaison et des pertes | JSON, API 5.3, sans clé |
| [Nominatim — OpenStreetMap](https://nominatim.org/release-docs/latest/api/Search/) | Recherche de lieux et conversion d'une adresse en coordonnées | JSON, sans clé |
| [Légifrance — arrêté du 1er juin 2026](https://www.legifrance.gouv.fr/eli/arrete/2026/6/1/ECOR2609281A/jo/texte) | Référence réglementaire du tarif de rachat du surplus | Texte réglementaire, valeur de référence dans le code |

La politique d'utilisation de [Nominatim](https://operations.osmfoundation.org/policies/nominatim/) impose notamment l'identification de l'application par le User-Agent et au maximum une requête par seconde. La recherche est déclenchée explicitement par l'utilisateur, et non à chaque caractère saisi. Les mentions d'attribution OpenStreetMap sont affichées pour la recherche de lieux. Le fond de carte provient d'Apple Maps via MapKit, qui affiche ses propres mentions légales.

### Frameworks Apple

| Framework | Rôle |
| --- | --- |
| SwiftUI et Observation | Interface, navigation, état observable |
| Foundation | HTTP, décodage, dates, persistance locale |
| Swift Charts (`Charts`) | Graphiques climatiques, solaires, financiers et histogrammes |
| MapKit et UIKit | Cartes, sélection par appui long, annotations |
| Core Location | Position de l'appareil et géocodage inverse |
| XCTest | Tests unitaires |

## 6. Modèles de calcul et hypothèses

### 6.1. Climat : évolution de la température

Le service NASA POWER utilise le paramètre `T2M`, en °C, via l'API mensuelle. La valeur annuelle fournie par l'API est utilisée pour chaque année de 1981 jusqu'à la dernière année civile complète (2025 lors du rendu de décembre 2026). Cette approche évite de télécharger plusieurs décennies de données quotidiennes.

Pour limiter l'influence d'une année atypique, la variation est définie par la différence entre les moyennes des dix dernières années et des dix premières années :

`T_début = (T₁₉₈₁ + T₁₉₈₂ + … + T₁₉₉₀) / 10`

`T_fin = (T_(Y−9) + … + T_Y) / 10`

`ΔT = T_fin − T_début`

`Y` désigne la dernière année complète. Une variation positive indique une hausse de la température moyenne entre les deux périodes ; une variation négative indique une baisse. Ce résultat est une mesure locale de variation, et non une pente de régression ou une estimation de causalité.

Les valeurs manquantes ou invalides sont contrôlées avant le calcul. Les périodes comparées sont affichées avec le résultat.

### 6.2. Solaire : production photovoltaïque avec NASA POWER

Le paramètre `ALLSKY_SFC_SW_DWN` représente l'irradiation solaire reçue sur une surface horizontale, en conditions atmosphériques réelles (y compris les nuages). L'API de climatologie mensuelle donne une moyenne journalière pour chaque mois, en kWh/m²/jour. Il s'agit d'une estimation fondée sur une climatologie et non d'une prévision de production pour une année précise.

**Puissance crête installée**

Pour une surface `S` en m² et un rendement de module `η` :

`P_crête = S × η × G_STC`

avec `G_STC = 1 kW/m²`, l'irradiance de référence aux conditions de test standard. La puissance en kWc peut aussi être saisie directement, sans recalcul à partir de la surface.

**Irradiation et production mensuelles**

Pour le mois `m`, de `d_m` jours, si `h_m` est l'irradiation journalière moyenne :

`H_m = h_m × d_m`

`E_m = (H_m / G_STC) × P_crête × PR`

`E_an = E₁ + E₂ + … + E₁₂`

`H_m` est exprimée en kWh/m²/mois et `E_m` en kWh/mois. Le Performance Ratio (`PR`) représente les pertes globales du système. La climatologie est ramenée à une année type de 365 jours, avec 28 jours en février.

| Hypothèse | Valeur par défaut |
| --- | --- |
| Surface de panneaux | 20 m² |
| Puissance crête équivalente | 4 kWc |
| Rendement du module | 20 % |
| Performance Ratio | 80 % |
| Irradiance de référence | 1 kW/m² |
| Plan des panneaux | Horizontal (modèle NASA POWER) |

Le rendement du module et le PR ont des rôles distincts : le premier convertit la surface en puissance crête ; le second réduit la production théorique pour tenir compte des pertes du système. Le rendement ne doit donc pas être appliqué une deuxième fois lorsque la puissance crête est déjà connue.

Le productible spécifique est calculé par `E_an / P_crête`, en kWh/kWc/an.

**Contrôle d'ordre de grandeur avec PVGIS**

Exemple de comparaison réalisé pendant le développement pour Paris (48,8566° N, 2,3522° E), une puissance de 4 kWc et un plan horizontal :

| Modèle | Production annuelle estimée |
| --- | ---: |
| NASA POWER, PR de 80 % | environ 3 872 kWh/an |
| PVGIS 5.3, pertes système de 14 % | environ 3 800 kWh/an |

L'écart relatif est d'environ 1,9 % par rapport à PVGIS. Il ne constitue pas une validation universelle : les périodes de référence, les modèles de rayonnement et les modèles de pertes diffèrent. Les valeurs sont des résultats d'exemple relevés pendant le développement et peuvent évoluer avec les données sources.

### 6.3. Simulation avancée PVGIS

La simulation avancée utilise l'endpoint `PVcalc` de PVGIS 5.3. L'utilisateur configure l'inclinaison (0 à 90°), l'orientation et les pertes système. La puissance est reprise de la configuration solaire principale.

Les hypothèses par défaut sont une inclinaison de 30°, une orientation sud, 14 % de pertes système, des modules en silicium cristallin et un montage ventilé (`mountingplace=free`). L'horizon est pris en compte. La convention d'azimut PVGIS est : sud = 0°, est = −90°, ouest = +90°, nord = 180°.

PVGIS renvoie notamment `E_m` et `E_y` (production mensuelle et annuelle) ainsi que `H(i)_m` et `H(i)_y` (irradiation dans le plan des modules). Les pertes sont déjà prises en compte par PVGIS : aucun PR supplémentaire n'est appliqué. Le calcul est lancé sur demande, et non à chaque changement de curseur.

Cette simulation est indépendante du modèle horizontal NASA POWER, qui reste la référence utilisée par les écrans Rentabilité et Comparaison.

### 6.4. Rentabilité : retour sur investissement

Le prix d'achat de l'électricité est récupéré dans le CSV Option Base de la CRE. Le parseur tient compte du séparateur de colonnes, des dates et du séparateur décimal français. Le service sélectionne le tarif applicable à la date courante pour la puissance souscrite de référence (6 kVA).

Le modèle ne considère que l'économie sur la part variable du prix de l'électricité ; l'abonnement n'est pas considéré comme une économie générée par les panneaux.

| Hypothèse économique | Valeur de référence |
| --- | --- |
| Coût de l'installation | 2 500 €/kWc (ordre de grandeur 2026 donné dans le sujet, modifiable via le devis) |
| Taux d'autoconsommation | 60 %, modifiable |
| Tarif de rachat du surplus | 0,011 €/kWh, référence au 5 juin 2026, modifiable |
| Prix de l'électricité achetée | Tarif CRE Option Base, récupéré à la date de la simulation |
| Horizon de la courbe des gains cumulés | 25 ans |

Le tarif du surplus est issu de la réforme de juin 2026 ([arrêté](https://www.legifrance.gouv.fr/eli/arrete/2026/6/1/ECOR2609281A/jo/texte), [explication IMEP-LAHC](https://www.imep-cnrs.com/autoconsommation-solaire-batterie/)). Il s'agit d'une valeur de référence pour une simulation, et non d'une garantie contractuelle : l'éligibilité, la date de raccordement et les conditions du contrat peuvent modifier le tarif applicable.

Soient `E` la production annuelle, `a` le taux d'autoconsommation compris entre 0 et 1, `p` le prix d'achat du kWh, `r` le prix de rachat du surplus et `C` le coût de l'installation :

`E_auto = a × E`

`E_surplus = (1 − a) × E`

`G_annuel = E_auto × p + E_surplus × r`

`T_retour = C / G_annuel` si `G_annuel > 0`.

Ici, le temps de retour simple est exprimé en années ; ce n'est pas un taux de rentabilité interne financier. Si le gain est nul, aucun temps de retour fini ne peut être calculé. Le coût estimé par défaut est `C = P_crête × 2 500`, remplacé par le devis lorsque l'utilisateur en renseigne un. La courbe de gains cumulés représente `n × G_annuel` pour l'année `n`, comparée au coût initial.

Le modèle est volontairement simplifié : production et prix constants, sans inflation, dégradation des modules, maintenance, financement, fiscalité ni aides. L'indexation éventuelle du contrat de rachat et sa durée réelle ne sont pas modélisées. Le tarif français est utilisé comme référence même lorsqu'un lieu à l'étranger est sélectionné. Les résultats constituent des estimations pédagogiques, pas des devis ou des prévisions financières.

### 6.5. Incendies : détections NASA FIRMS

La recherche repose sur l'API `area` de NASA FIRMS et les données VIIRS du satellite NOAA-20 (`VIIRS_NOAA20_NRT` et `VIIRS_NOAA20_SP`). L'utilisateur choisit une période et une distance autour d'un lieu.

**Zone géographique**

L'API attend un rectangle géographique `west,south,east,north`. Le calcul utilise un modèle sphérique terrestre de rayon moyen `R = 6 371 km`. La distance `d` est convertie en distance angulaire `δ = d/R`. La variation maximale de latitude vaut `δ` ; hors des pôles, la variation maximale de longitude est calculée en tenant compte de la latitude `φ` :

`Δλ = arcsin(sin(δ) / cos(φ))`

Les angles sont convertis en degrés pour l'API. Les cas de franchissement de l'antiméridien et de proximité d'un pôle sont traités séparément. La recherche porte sur le ou les rectangles englobants, et non sur un cercle géographique exact.

**Planification des requêtes**

- Les dates sont normalisées en UTC et la période est inclusive.
- L'endpoint `data_availability` indique les périodes disponibles pour chaque source.
- Les données d'archive SP sont privilégiées lorsqu'elles sont disponibles ; NRT est utilisé pour les dates plus récentes couvertes.
- La période est découpée en requêtes de cinq jours au maximum et des lots parallèles de trois requêtes limitent la concurrence réseau.
- Les données CSV sont converties en objets `FireDetection` typés ; les coordonnées, dates et valeurs numériques sont contrôlées.

**Statistiques et affichage**

Le nombre total de détections, le nombre par jour (jours sans détection inclus), le jour le plus actif, les niveaux de confiance et la puissance radiative maximale (FRP, en MW) sont calculés à partir des données récupérées. Le filtre de confiance recalcule les statistiques et l'échantillon cartographique.

Pour limiter la charge d'affichage, la carte présente au maximum 300 détections échantillonnées, tout en conservant la détection de FRP maximale lorsqu'elle est disponible. Les statistiques ne sont pas limitées à cet échantillon.

**Limites :** une détection correspond à une anomalie thermique (pixel chaud), et non nécessairement à un incendie distinct. Un incendie peut être détecté plusieurs fois ; certaines anomalies ne sont pas des feux de forêt. La couverture satellitaire et les conditions atmosphériques peuvent empêcher certaines observations. Une absence de détection ne garantit pas une absence d'incendie. L'application n'est pas un système d'alerte opérationnel.

## 7. Comparaison de deux lieux

Depuis le menu de navigation, l'utilisateur peut choisir deux lieux distincts par recherche textuelle, sur la carte ou à partir des favoris. Les résultats climatiques, solaires et économiques sont affichés côte à côte, avec la même période climatique, la même configuration solaire et les mêmes hypothèses tarifaires.

La comparaison conserve son état lors de la fermeture et de la réouverture de la feuille pendant une session de l'application. Un bouton d'actualisation permet de relancer les requêtes en ignorant les caches applicatifs concernés. La comparaison ne porte pas sur les détections de feux.

## 8. Tests et validation

Les tests unitaires sont regroupés dans la cible `SolarClimatTests`. Dans Xcode, les lancer avec **Product > Test** (`⌘U`). Les réponses réseau simulées via `URLProtocol` permettent de tester le décodage sans dépendre de la disponibilité des serveurs externes et sans consommer leurs quotas.

Les domaines testés comprennent les calculs climatiques, solaires et économiques, la lecture des réponses JSON et CSV, les rectangles de recherche, le découpage des périodes FIRMS, les statistiques et les filtres de détection, les sélections de comparaison et la réponse PVGIS.

**Résultat du dernier passage de tests :** 100 % des tests réussis, selon le résultat communiqué par le binôme le 10 décembre 2026.

### Vérifications manuelles avant le rendu

- Sélection d'un lieu par texte, carte et GPS ; refus d'autorisation GPS ; ajout, suppression et persistance des favoris.
- Navigation entre les quatre onglets et conservation du lieu.
- Cohérence des résultats climatiques, solaires et financiers ; saisie d'un devis et cas limites des paramètres.
- Recherche FIRMS sur plusieurs jours, absence de détections, filtres et clé absente ou invalide.
- Simulation PVGIS avec plusieurs orientations et inclinaisons ; modification de la puissance installée.
- Comparaison de deux lieux et actualisation des résultats.
- Affichage sur iPhone et iPad, rotation, erreurs réseau et relance, cache et attribution des sources.
- Compilation depuis une copie propre, avec une clé FIRMS fournie localement.

## 9. Limites et perspectives

SolarClimat s'appuie sur des données de modélisation et d'observation à distance ; les résultats ne remplacent pas une étude climatique locale, une étude de dimensionnement photovoltaïque, un devis professionnel ni un service d'alerte incendie.

La configuration solaire et les hypothèses économiques sont partagées pendant la session. Leur conservation entre deux exécutions n'est pas prévue dans cette version, contrairement aux favoris. La simulation PVGIS n'a pas de cache dédié. La recherche de détections sur les frontières d'un pays entier et le widget d'écran d'accueil WidgetKit restent des perspectives d'évolution et ne sont pas présentés comme des fonctionnalités réalisées.

## 10. Références complémentaires

- Sujet du projet de développement mobile, année 2026–2027 : exigences fonctionnelles, architecture MVVM et coût indicatif de 2 500 €/kWc en 2026.
- [NASA POWER — documentation](https://power.larc.nasa.gov/docs/)
- [NASA FIRMS — documentation de l'API area](https://firms.modaps.eosdis.nasa.gov/api/area/)
- [NASA FIRMS — disponibilité des données](https://firms.modaps.eosdis.nasa.gov/api/data_availability/)
- [PVGIS — simulateur](https://re.jrc.ec.europa.eu/pvg_tools/en/)
- [Photovoltaique.info — informations sur le photovoltaïque](https://www.photovoltaique.info/)
- [Apple Developer — SwiftUI](https://developer.apple.com/documentation/swiftui/), [Charts](https://developer.apple.com/documentation/charts/), [MapKit](https://developer.apple.com/documentation/mapkit/), [Core Location](https://developer.apple.com/documentation/corelocation/)

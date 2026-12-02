# Shadsun Gold Lens

**English** · [Français](#français)

A **World of Warcraft Forever** add-on (English and French interface) to make gold between vendors and auction houses, with a Windows desktop app that downloads the auction house prices.

Created by Shadsun (Tarak Ben Abda).

<p align="center"><img src="src/tools/prix_api/assets/logo.png" width="220" alt="Shadsun Gold Lens logo"></p>

## What the add-on does

- **Richer item tooltip**: vendor buy and sell prices, Alliance, Horde and neutral AH prices, sales per day and gap to market value, net profit, nearest vendor, quantity owned by your characters.
- **Opportunities**: Vendor » AH (buy from a vendor, resell at the AH), AH » Vendor, AH » AH, with suggested resale AH, profit per day and suggested quantity; columns of your choice.
- **Shopping lists**: progress, best price per AH, list cost, "where this character can buy" filter.
- **Auction house panel**: full or targeted scan. Buying always stays manual.
- **Language**: detected from the game client (French or English), switchable in Settings or with `/sgl lang en`.
- Works with Auctionator and TomTom, both optional.

## The desktop app

`ShadsunGoldLens.exe`:
- installs the add-on;
- updates the AH prices every hour, without a developer account thanks to Forever AH, or with your own Blizzard key;
- offers new add-on and app versions published here, installed in one click;
- follows the Windows display language (switchable from its header);
- has pages for the other Shadsun add-ons: install or update [Shadsun Quest Export](https://github.com/TarakBenAbda/Shadsun_Quest_Export) and its AI files, install or update [Shadsun Photo Mode](https://github.com/TarakBenAbda/Shadsun_Photo_Mode) and browse your latest photos with their captions.

## Installation

1. Download the latest version: **[releases page](https://github.com/TarakBenAbda/Shadsun_Gold_Lens/releases/latest)**.
   - `ShadsunGoldLens.exe`: the app, which also installs the add-on. The easiest option.
   - `Shadsun_Gold_Lens_vX.Y.Z_WoW_Forever.zip`: the add-on only, to unzip into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Windows may show "Windows protected your PC" because the exe is not signed: click **More info**, then **Run anyway**.
3. In game: `/sgl`, or the minimap button.

Documentation: [add-on](ShadsunGoldLens/README.md) · [app](src/tools/prix_api/README-APP.md) · [Blizzard key](src/tools/prix_api/GUIDE-API-EN.md) · [changelog](ShadsunGoldLens/CHANGELOG.md) (French).

Report a problem: open an [issue](https://github.com/TarakBenAbda/Shadsun_Gold_Lens/issues) with a screenshot and, if possible, the output of `/sgl diag`.

License: GPL v3. World of Warcraft is a trademark of Blizzard Entertainment. This project is neither affiliated with nor endorsed by Blizzard.

---

## Français

Add-on **World of Warcraft Forever** (interface en français et en anglais) pour gagner de l'or entre les marchands PNJ et les hôtels des ventes, accompagné d'une application de bureau Windows qui télécharge les prix des HDV.

Créé par Shadsun (Tarak Ben Abda).

<p align="center"><img src="src/tools/prix_api/assets/logo.png" width="220" alt="Logo Shadsun Gold Lens"></p>

## Ce que fait l'add-on

- **Infobulle enrichie** sur chaque objet :
  - achat et vente PNJ ;
  - prix des HDV Alliance, Horde et neutre ;
  - bénéfice net ;
  - marchand le plus proche ;
  - quantité possédée sur vos personnages.
- **Opportunités** : PNJ » HDV (acheter chez un marchand, revendre à l'HDV), HDV » PNJ, HDV » HDV.
- **Listes d'achat** : progression, meilleur prix par HDV, tri, filtre « là où ce personnage peut acheter ».
- **Panneau à l'hôtel des ventes** : scan complet ou ciblé. L'achat reste toujours manuel.
- **Langue** : détectée d'après le client du jeu (français ou anglais), modifiable dans les Paramètres ou avec `/sgl lang en`.
- Compatible avec Auctionator et TomTom, facultatifs.

## L'application de bureau

`ShadsunGoldLens.exe` :
- installe l'add-on ;
- met à jour les prix des HDV toutes les heures, sans compte développeur grâce à Forever AH, ou avec votre clé Blizzard ;
- propose les nouvelles versions de l'add-on et de l'application publiées ici ;
- suit la langue d'affichage de Windows (modifiable depuis son en-tête) ;
- a des pages pour les autres add-ons Shadsun : installer ou mettre à jour [Shadsun Quest Export](https://github.com/TarakBenAbda/Shadsun_Quest_Export) et ses fichiers pour l'IA, installer ou mettre à jour [Shadsun Photo Mode](https://github.com/TarakBenAbda/Shadsun_Photo_Mode) et parcourir ses dernières photos avec leur légende.

## Installation

1. Téléchargez la dernière version : **[page des versions](https://github.com/TarakBenAbda/Shadsun_Gold_Lens/releases/latest)**.
   - `ShadsunGoldLens.exe` : l'application, qui installe aussi l'add-on. C'est le plus simple. Au premier lancement, elle s'installe elle-même (raccourci « Shadsun Gold Lens » sur le Bureau) et se met ensuite à jour en un clic.
   - `Shadsun_Gold_Lens_vX.Y.Z_WoW_Forever.zip` : l'add-on seul, à décompresser dans `World of Warcraft\_forever_\Interface\AddOns\`.
2. Windows peut afficher « Windows a protégé votre ordinateur », car l'exe n'est pas signé : cliquez **Informations complémentaires**, puis **Exécuter quand même**.
3. En jeu : `/sgl`, ou le bouton de la mini-carte.

Documentation détaillée :
- [add-on](ShadsunGoldLens/LISEZ-MOI.md) ;
- [application](src/tools/prix_api/LISEZ-MOI-APPLICATION.md) ;
- [clé Blizzard](src/tools/prix_api/GUIDE-API.md) ;
- [journal des modifications](ShadsunGoldLens/CHANGELOG.md).

## Contenu du dépôt

| Dossier | Contenu |
|---|---|
| `ShadsunGoldLens/` | l'add-on (Lua) |
| `src/tools/prix_api/` | l'application de bureau (Python) et son moteur de prix |
| `src/tests/` | tests : client WoW simulé, faux serveurs (Blizzard, Forever AH, GitHub), interface |
| `src/tools/` | outils de construction de la base de données |
| `.github/workflows/` | publication automatique des versions |

Chaque version publiée a passé tous les tests sur GitHub Actions. Les tests de l'add-on utilisent un client simulé : le comportement dans le jeu est vérifié à la main.

## Signaler un problème

Ouvrez une [issue](https://github.com/TarakBenAbda/Shadsun_Gold_Lens/issues) avec une capture et, si possible, le résultat de `/sgl diag` en jeu.

## Licence et sources des données

GPL v3 (voir [LICENSE](LICENSE)).

Les données des marchands viennent notamment de [QuestieDB](https://github.com/Questie/QuestieDB) (GPL v3), de [CMaNGOS Classic DB](https://github.com/cmangos/classic-db) (GPL v3), de [pfQuest](https://github.com/shagu/pfQuest) (MIT) et d'[Efficient Games / EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) (CC BY 4.0). Prix sans clé : [Forever AH](https://forever-ah.com). Le détail est dans [ShadsunGoldLens/LISEZ-MOI.md](ShadsunGoldLens/LISEZ-MOI.md#8-sources-et-licences).

World of Warcraft est une marque de Blizzard Entertainment. Ce projet n'est ni affilié à Blizzard, ni approuvé par Blizzard.

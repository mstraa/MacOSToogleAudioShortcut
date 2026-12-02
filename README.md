# ToggleAudio

Une toute petite app macOS de barre de menus qui **bascule la sortie audio entre deux périphériques favoris** avec un raccourci clavier global (**F10** par défaut).

Née pour remplacer une extension Raycast qui faisait exactement ça… jusqu'à ce qu'une mise à jour la casse. Ici, pas de dépendance : ~500 lignes de Swift, CoreAudio, et c'est tout.

## Fonctionnalités

- ⇄ **Icône dans la barre de menus**, pas d'icône dans le Dock.
- 🎧 **Deux favoris** choisis parmi les sorties audio disponibles (enceintes, casque Bluetooth, interface USB, HDMI…).
- ⌨️ **Raccourci global configurable** : F10 par défaut, n'importe quelle touche F1 à F20 ou une combinaison avec ⌘ / ⌥ / ⌃.
- 💬 **Petite bulle à l'écran** qui indique la sortie active après chaque bascule (désactivable).
- 🔔 **Sons système** basculés en même temps que la sortie principale (désactivable).
- 🚀 **Lancement à l'ouverture de session** (macOS 13+).
- 🔌 Favoris mémorisés par **identifiant matériel** : un casque déconnecté reste favori et redevient utilisable dès qu'il revient.
- 🔒 **Aucune permission d'accessibilité** requise.

## Comment ça marche

| Situation | Ce que fait le raccourci |
|---|---|
| Sortie actuelle = Favori 1 | passe sur Favori 2 |
| Sortie actuelle = Favori 2 | passe sur Favori 1 |
| Sortie actuelle = autre chose | passe sur Favori 1 |
| Le favori visé est déconnecté | bip + message « … n'est pas disponible » |

Côté technique :

- **CoreAudio** (`AudioObjectGetPropertyData` / `AudioObjectSetPropertyData`) pour lister les périphériques de sortie et changer `kAudioHardwarePropertyDefaultOutputDevice` (et `DefaultSystemOutputDevice`).
- **Carbon `RegisterEventHotKey`** pour le raccourci global : c'est l'API historique de macOS pour les hotkeys, elle ne demande pas l'autorisation « Accessibilité ».
- **AppKit** pour le menu, la fenêtre d'enregistrement du raccourci et la bulle.
- **ServiceManagement** (`SMAppService`) pour le lancement à l'ouverture de session.
- Réglages stockés dans `UserDefaults` (domaine `local.alex.ToggleAudio`).

## Prérequis

- macOS 12 Monterey ou plus récent (Apple Silicon ou Intel).
- Les outils de ligne de commande Xcode (Xcode complet pas nécessaire) :

```bash
xcode-select --install
```

## Compiler et installer

```bash
git clone https://github.com/mstraa/MacOSToogleAudioShortcut.git
cd MacOSToogleAudioShortcut
./build.sh --install
```

- `./build.sh` compile seulement, dans `build/ToggleAudio.app`.
- `./build.sh --install` compile, copie l'app dans `/Applications`, puis la lance (en remplaçant une version déjà en cours).

Pas de projet Xcode : le script appelle directement `swiftc`, assemble le bundle `.app` avec `Info.plist`, puis le signe en local (ad hoc). Si macOS bloque l'app au premier lancement : clic droit sur l'app → **Ouvrir**.

## Utilisation

Clique sur l'icône ⇄ dans la barre de menus :

1. **Favori 1** et **Favori 2** : choisis tes deux sorties. Au premier lancement, la sortie actuelle devient automatiquement le favori 1.
2. Appuie sur **F10** pour basculer.
3. **Changer le raccourci…** : une fenêtre s'ouvre, appuie sur la nouvelle combinaison (Échap pour annuler).
4. **Choisir la sortie** : sélection directe de n'importe quelle sortie, sans passer par les favoris.
5. Options : *Basculer aussi les sons système*, *Afficher une notification à l'écran*, *Lancer à l'ouverture de session*.

### ⚠️ F10 sur un clavier Apple

Par défaut, la touche F10 d'un clavier Apple envoie « Muet », pas « F10 ». Deux solutions :

- appuyer sur **fn + F10**,
- ou activer *Réglages Système → Clavier → Raccourcis clavier… → Touches de fonction → Utiliser F1, F2, etc. comme touches de fonction standard*.

Pense aussi à retirer F10 de toute autre app (Raycast, etc.) qui l'utiliserait déjà, sinon le raccourci ne sera pas disponible.

## Structure du projet

```
.
├── build.sh                    # compile, assemble et signe l'app (+ --install)
├── Info.plist                  # app « agent » (LSUIElement), macOS 12+
└── Sources/
    ├── main.swift              # point d'entrée NSApplication
    ├── AppDelegate.swift       # menu, réglages, logique de bascule
    ├── AudioManager.swift      # CoreAudio : liste / lecture / changement de sortie
    ├── HotKey.swift            # raccourci global Carbon + affichage des touches
    ├── ShortcutRecorder.swift  # fenêtre de capture d'un nouveau raccourci
    └── HUD.swift               # bulle de confirmation à l'écran
```

## Désinstaller

```bash
pkill -x ToggleAudio; rm -rf /Applications/ToggleAudio.app
defaults delete local.alex.ToggleAudio   # optionnel : efface les réglages
```

Si tu avais activé le lancement à l'ouverture de session, décoche-le dans le menu avant de supprimer l'app (ou retire-le dans *Réglages Système → Général → Ouverture*).

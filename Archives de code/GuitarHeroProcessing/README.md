# Guitar Hero Processing — Documentation technique

## Structure du projet

```
GuitarHeroProcessing/
├── GuitarHeroProcessing.pde   ← Fichier principal (setup/draw)
├── Serial_Handler.pde         ← Communication Arduino USB
├── GameLogic.pde              ← Score, timing, validation
├── UI_Menu.pde                ← Écran titre / menu
├── UI_Game.pde                ← Gameplay (notes défilantes)
└── data/
    ├── images/
    │   ├── bg_menu.png        ← Fond du menu (1280×720)
    │   ├── bg_game.png        ← Fond du jeu  (1280×720)
    │   ├── logo.png           ← Logo du titre
    │   ├── note_0.png         ← Sprite note Do  (100×36 px)
    │   ├── note_1.png         ← Sprite note Ré
    │   ├── ...                ← note_2 à note_7
    │   ├── target_0.png       ← Zone cible Do (100×36 px)
    │   └── ...                ← target_1 à target_7
    └── songs/
        └── song1.txt          ← Partition de démo
```

> **Sans images** : le jeu fonctionne avec des formes géométriques
> colorées (mode de secours). Ajoutez vos images dans `data/images/`
> pour activer l'affichage visuel (ET4.1).

---

## Protocole série Arduino → Processing

### Format des messages (9600 baud)

| Message     | Signification                          |
|-------------|----------------------------------------|
| `F:440\n`   | Fréquence mesurée : 440 Hz (La4)       |
| `BEAT\n`    | Signal de battement du métronome       |
| `STOP\n`    | Aucun signal (silence)                 |

### Correspondance fréquences ↔ notes

| Index | Note | Fréquence | Couleur     |
|-------|------|-----------|-------------|
| 0     | Do4  | 262 Hz    | Rouge       |
| 1     | Ré4  | 294 Hz    | Orange      |
| 2     | Mi4  | 330 Hz    | Jaune       |
| 3     | Fa4  | 349 Hz    | Vert        |
| 4     | Sol4 | 392 Hz    | Bleu ciel   |
| 5     | La4  | 440 Hz    | Bleu        |
| 6     | Si4  | 494 Hz    | Violet      |
| 7     | Do5  | 523 Hz    | Rose        |

**Tolérance** : ±20 Hz (modifiable via `TOLERANCE_HZ` dans `Serial_Handler.pde`)

### Extrait Arduino indicatif

```cpp
// Mesure fréquence NE555 via pulseIn
void loop() {
  long periode = pulseIn(PIN_NE555, HIGH, 50000); // microsecondes
  if (periode > 0) {
    long freq = 1000000L / (periode * 2);
    Serial.print("F:");
    Serial.println(freq);
  } else {
    Serial.println("STOP");
  }
  delay(30); // ~30 fps de mesures
}

// Métronome par interruption timer (optionnel)
ISR(TIMER1_COMPA_vect) {
  Serial.println("BEAT");
}
```

---

## Navigation dans le menu (ET4.3)

Le menu est **piloté uniquement par l'instrument** :

| Note jouée | Action         |
|------------|----------------|
| Do  (0)    | Curseur vers le HAUT  |
| Sol (4)    | **VALIDER** l'option  |
| Do' (7)    | Curseur vers le BAS   |
| Autres     | Pas d'effet    |

---

## Système de score (ET4.4)

| Précision de frappe | Points         |
|---------------------|----------------|
| PARFAIT  (< 50 ms)  | 100 × combo    |
| BIEN     (< 100 ms) | 75 × combo     |
| OK       (< 150 ms) | 50 × combo     |
| RATÉ                | 0 pt, -1 vie   |

**Multiplicateur** : augmente ×1 tous les 10 notes consécutives (max ×4).
**Vies** : 3 au départ. Game Over à 0.

---

## Format de partition

Fichier `.txt` dans `data/songs/` :

```
120          ← BPM (ligne 1)
0 0          ← beat 0, note Do
1 2          ← beat 1, note Mi
2.5 4        ← beat 2.5 (croches), note Sol
// commentaire (lignes commençant par //)
```

---

## Lancement et configuration

1. Ouvrir `GuitarHeroProcessing.pde` dans Processing 4+
2. Brancher l'Arduino et vérifier le port dans `Serial_Handler.pde`
   (variable `indexPort`, par défaut = 0)
3. Cliquer **Run** (▶)
4. Sans Arduino : activer le mode simulation depuis le menu OPTIONS
   ou via `serialHandler.activerSimulation(true)` dans le code

---

## Touches clavier (débogage uniquement)

| Touche | Action               |
|--------|----------------------|
| P      | Pause / Reprise      |
| Échap  | Retour au menu       |

> Ces touches sont à **retirer** avant la soutenance pour respecter ET4.3.

---

## Exigences techniques couvertes

| Exigence | Implémentation |
|----------|----------------|
| ET4.1 — Images | `loadImage()` dans `GuitarHeroProcessing.pde`, fallback géométrique |
| ET4.2 — Communication fluide | Lecture série asynchrone via `serialEvent()`, stabilisation sur 3 frames |
| ET4.3 — Menu piloté par l'instrument | `UIMenu.naviguer(indexNote)` — aucun clavier requis |
| ET4.4 — Gameplay Guitar Hero | Notes défilantes, score, combo, vies, multiplicateur, écran victoire/gameover |

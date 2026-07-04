/**
 * ============================================================
 *  UI_GAME.pde — Affichage du gameplay
 * ============================================================
 *
 *  DISPOSITION DE L'ÉCRAN :
 *  ─────────────────────────────────────────────────────────
 *
 *   ┌─────────────────────────────────────────────────────┐
 *   │  SCORE : 12450  ×2   ♥♥♥   COMBO : 15              │  ← barre info
 *   ├──┬──┬──┬──┬──┬──┬──┬──┬───────────────────────────┤
 *   │  │  │  │  │  │  │  │  │                             │
 *   │  │  │↓ │  │  │  │  │  │   ← couloirs des 8 notes   │
 *   │  │  │◆ │  │  │  │  │  │     notes défilent vers ↓  │
 *   │  │  │  │  │  │  │  │  │                             │
 *   ├──┼──┼──┼──┼──┼──┼──┼──┤
 *   │▭ │▭ │▭ │▭ │▭ │▭ │▭ │▭ │   ← zone cible (Y_TARGET) │
 *   ├──┴──┴──┴──┴──┴──┴──┴──┤
 *   │ Do Ré Mi Fa Sol La Si Do'│   ← légende des notes    │
 *   └─────────────────────────────────────────────────────┘
 *
 *  NOTE : les 8 couloirs sont espacés de LARGEUR_COULOIR px.
 *  La zone cible est à Y = Y_TARGET.
 *  Les notes arrivent du haut (y=0) vers le bas.
 * ============================================================
 */

class UIGame {

  // ── Disposition des couloirs ──────────────────────────────
  final int MARGE_GAUCHE    = 80;
  final int LARGEUR_COULOIR = 140;  // (1280 - 80*2) / 8 = 140
  final int LARGEUR_NOTE    = 100;
  final int HAUTEUR_NOTE    = 36;
  final int RAYON_NOTE      = 14;

  // ── Effets visuels ────────────────────────────────────────
  float[] flashCouloir = new float[NB_NOTES];   // 0-1, flash à la validation
  int[]   flashMs      = new int[NB_NOTES];

  // ── Particules d'explosion ────────────────────────────────
  ArrayList<Particule> particules = new ArrayList<Particule>();

  // ── BPM visuel (pulsation de la zone cible) ───────────────
  long dernierBeatMs    = 0;
  float pulsationTarget = 0;

  // ── Constructeur ──────────────────────────────────────────
  UIGame() {}

  void reinitialiser() {
    for (int i = 0; i < NB_NOTES; i++) flashCouloir[i] = 0;
    particules.clear();
  }

  // ── Affichage principal du gameplay ──────────────────────
  void afficher() {
    // ── Fond ─────────────────────────────────────────────
    if (assetsChargees && imgBgJeu != null) {
      image(imgBgJeu, 0, 0, LARGEUR, HAUTEUR);
    } else {
      background(8, 5, 20);
      afficherFondJeu();
    }

    // ── Couloirs ──────────────────────────────────────────
    afficherCouloirs();

    // ── Zone cible ────────────────────────────────────────
    afficherZoneCible();

    // ── Notes défilantes ──────────────────────────────────
    afficherNotes();

    // ── Particules ────────────────────────────────────────
    mettreAJourParticules();

    // ── HUD (score, vies, combo) ──────────────────────────
    afficherHUD();

    // ── Légende bas ───────────────────────────────────────
    afficherLegende();

    // ── Résultat dernière note ────────────────────────────
    afficherResultat();

    // ── Pulsation BPM ─────────────────────────────────────
    if (pulsationTarget > 0) pulsationTarget -= 0.06;
  }

  // ── Fond de jeu animé ────────────────────────────────────
  void afficherFondJeu() {
    // Lignes de grille subtiles
    stroke(40, 30, 70, 80);
    strokeWeight(1);
    for (int y = 0; y < HAUTEUR; y += 40) {
      line(0, y, LARGEUR, y);
    }
    noStroke();
  }

  // ── Couloirs ─────────────────────────────────────────────
  void afficherCouloirs() {
    for (int i = 0; i < NB_NOTES; i++) {
      int x = xCouloir(i);
      color c = COULEURS_NOTES[i];

      // Flash de validation
      if (flashCouloir[i] > 0) {
        flashCouloir[i] = max(0, flashCouloir[i] - 0.05);
        fill(red(c), green(c), blue(c), flashCouloir[i] * 80);
        noStroke();
        rect(x, 0, LARGEUR_COULOIR, HAUTEUR);
      }

      // Bord gauche du couloir
      strokeWeight(1);
      stroke(red(c), green(c), blue(c), 60);
      line(x, 0, x, HAUTEUR - 90);
      noStroke();
    }
    // Bord droit du dernier couloir
    strokeWeight(1);
    stroke(200, 200, 255, 40);
    line(xCouloir(NB_NOTES), 0, xCouloir(NB_NOTES), HAUTEUR - 90);
    noStroke();
  }

  // ── Zone cible ────────────────────────────────────────────
  void afficherZoneCible() {
    int y = gameLogic.Y_TARGET;
    float puls = 1 + pulsationTarget * 0.08;

    for (int i = 0; i < NB_NOTES; i++) {
      int x = xCouloir(i) + LARGEUR_COULOIR / 2;
      color c = COULEURS_NOTES[i];

      if (assetsChargees && imgTargets[i] != null) {
        // Image sprite
        imageMode(CENTER);
        image(imgTargets[i], x, y,
              LARGEUR_NOTE * puls, LARGEUR_NOTE * puls);
        imageMode(CORNER);
      } else {
        // Forme de secours : rectangle arrondi
        strokeWeight(3);
        stroke(red(c), green(c), blue(c), 220);
        fill(red(c), green(c), blue(c), 40);
        rectMode(CENTER);
        rect(x, y, (int)(LARGEUR_NOTE * puls), (int)(HAUTEUR_NOTE * puls), RAYON_NOTE);
        rectMode(CORNER);
        noStroke();
      }
    }

    // Ligne horizontale de la zone cible
    strokeWeight(2);
    stroke(255, 255, 255, 50);
    line(MARGE_GAUCHE, y, LARGEUR - MARGE_GAUCHE, y);
    noStroke();
  }

  // ── Notes défilantes ──────────────────────────────────────
  void afficherNotes() {
    for (NoteJeu note : gameLogic.notesActives) {
      if (!note.estActive) continue;
      int i = note.indexNote;
      int x = xCouloir(i) + LARGEUR_COULOIR / 2;
      int y = note.yPos;
      color c = COULEURS_NOTES[i];

      if (note.estJouee) {
        // Note jouée → transparente + fondu
        fill(red(c), green(c), blue(c), 60);
        stroke(red(c), green(c), blue(c), 80);
      } else {
        fill(red(c), green(c), blue(c), 220);
        stroke(255, 255, 255, 180);
      }

      strokeWeight(2);

      if (assetsChargees && imgNotes[i] != null) {
        imageMode(CENTER);
        if (!note.estJouee) tint(255, 220);
        else tint(255, 80);
        image(imgNotes[i], x, y, LARGEUR_NOTE, HAUTEUR_NOTE);
        noTint();
        imageMode(CORNER);
      } else {
        // Forme de secours
        rectMode(CENTER);
        rect(x, y, LARGEUR_NOTE, HAUTEUR_NOTE, RAYON_NOTE);
        rectMode(CORNER);

        // Nom de la note sur la pastille
        fill(0, 0, 0, 180);
        noStroke();
        textFont(fonteUI);
        textSize(13);
        textAlign(CENTER, CENTER);
        text(NOMS_NOTES[i], x, y);
      }
      noStroke();
    }
  }

  // ── HUD ───────────────────────────────────────────────────
  void afficherHUD() {
    // Barre de fond semi-transparente
    fill(0, 0, 0, 160);
    noStroke();
    rect(0, 0, LARGEUR, 65);

    // Score
    textFont(fonteScore);
    textSize(30);
    textAlign(LEFT, CENTER);
    fill(255, 220, 50);
    text("SCORE  " + nfc(gameLogic.score), 30, 33);

    // Multiplicateur
    if (gameLogic.multiplicateur > 1) {
      textSize(22);
      fill(255, 140, 40);
      text("×" + gameLogic.multiplicateur, 360, 33);
    }

    // Vies (cœurs)
    textSize(26);
    textAlign(CENTER, CENTER);
    for (int i = 0; i < 3; i++) {
      if (i < gameLogic.vies) fill(255, 60, 80);
      else fill(80, 40, 50);
      text("♥", LARGEUR/2 - 40 + i * 42, 33);
    }

    // Combo
    if (gameLogic.combo >= 5) {
      textFont(fonteScore);
      textSize(22);
      textAlign(RIGHT, CENTER);
      color cCombo = gameLogic.combo >= 20 ? color(255, 220, 50) :
                     gameLogic.combo >= 10 ? color(100, 220, 255) :
                                             color(200, 200, 255);
      fill(cCombo);
      text("COMBO  " + gameLogic.combo + "×", LARGEUR - 30, 33);
    }

    // Barre de progression de la chanson
    afficherBarreProgression();
  }

  void afficherBarreProgression() {
    int total = gameLogic.notesPartition.size();
    if (total == 0) return;
    float pct = (float) gameLogic.indexProchaine / total;

    fill(30, 25, 60);
    noStroke();
    rect(0, 63, LARGEUR, 5);
    fill(100, 180, 255);
    rect(0, 63, LARGEUR * pct, 5);
  }

  // ── Légende bas ───────────────────────────────────────────
  void afficherLegende() {
    int y = HAUTEUR - 45;
    fill(0, 0, 0, 130);
    noStroke();
    rect(0, HAUTEUR - 80, LARGEUR, 80);

    for (int i = 0; i < NB_NOTES; i++) {
      int x = xCouloir(i) + LARGEUR_COULOIR / 2;
      color c = COULEURS_NOTES[i];
      fill(red(c), green(c), blue(c), 200);
      ellipse(x, y - 12, 20, 20);
      textFont(fonteUI);
      textSize(14);
      fill(200, 200, 230);
      textAlign(CENTER, CENTER);
      text(NOMS_NOTES[i], x, y + 14);
    }
  }

  // ── Résultat de la dernière frappe ────────────────────────
  void afficherResultat() {
    if (gameLogic.dernierResultat.length() == 0) return;
    int age = millis() - gameLogic.dernierResultatMs;
    if (age > gameLogic.dureeResultatMs) {
      gameLogic.dernierResultat = "";
      return;
    }
    float t = (float)age / gameLogic.dureeResultatMs;
    float alpha = 255 * (1 - t);
    float yTxt  = LARGEUR/2 - t * 60;  // monte progressivement

    textFont(fonteScore);
    textSize(42);
    textAlign(CENTER, CENTER);

    // Ombre
    fill(0, 0, 0, alpha * 0.6);
    text(gameLogic.dernierResultat, LARGEUR/2 + 3, (int)yTxt + 3);

    // Texte principal
    color c = gameLogic.couleurResultat;
    fill(red(c), green(c), blue(c), alpha);
    text(gameLogic.dernierResultat, LARGEUR/2, (int)yTxt);
  }

  // ── Écran PAUSE ───────────────────────────────────────────
  void afficherPause() {
    fill(0, 0, 0, 160);
    noStroke();
    rect(0, 0, LARGEUR, HAUTEUR);

    textFont(fonteTitre);
    textSize(72);
    fill(255, 220, 50);
    textAlign(CENTER, CENTER);
    text("PAUSE", LARGEUR/2, HAUTEUR/2 - 40);

    textFont(fonteUI);
    textSize(20);
    fill(180, 180, 255);
    text("Appuyez sur P pour reprendre", LARGEUR/2, HAUTEUR/2 + 40);
  }

  // ── Écran GAME OVER ───────────────────────────────────────
  void afficherGameOver() {
    // Fond
    for (int y = 0; y < HAUTEUR; y++) {
      float t = (float)y / HAUTEUR;
      stroke(lerpColor(color(60, 5, 5), color(10, 0, 0), t));
      line(0, y, LARGEUR, y);
    }
    noStroke();

    textFont(fonteTitre);
    textSize(80);
    textAlign(CENTER, CENTER);
    fill(255, 40, 40);
    text("GAME OVER", LARGEUR/2, 200);

    afficherStats();

    textFont(fonteUI);
    textSize(18);
    fill(180, 120, 120);
    textAlign(CENTER, CENTER);
    text("Jouez n'importe quelle note pour retourner au menu", LARGEUR/2, HAUTEUR - 60);
  }

  // ── Écran VICTOIRE ────────────────────────────────────────
  void afficherVictoire() {
    // Fond
    for (int y = 0; y < HAUTEUR; y++) {
      float t = (float)y / HAUTEUR;
      stroke(lerpColor(color(5, 30, 60), color(5, 10, 30), t));
      line(0, y, LARGEUR, y);
    }
    noStroke();

    // Confettis
    afficherConfettis();

    textFont(fonteTitre);
    textSize(80);
    textAlign(CENTER, CENTER);
    fill(255, 220, 50);
    text("VICTOIRE !", LARGEUR/2, 180);

    // Étoiles
    textSize(50);
    text(gameLogic.getEtoiles(), LARGEUR/2, 265);

    afficherStats();

    textFont(fonteUI);
    textSize(18);
    fill(150, 200, 150);
    textAlign(CENTER, CENTER);
    text("Jouez n'importe quelle note pour retourner au menu", LARGEUR/2, HAUTEUR - 60);
  }

  // ── Statistiques fin de partie ────────────────────────────
  void afficherStats() {
    textFont(fonteScore);
    textSize(28);
    textAlign(CENTER, CENTER);
    fill(255, 255, 220);

    int yS = 340;
    text("Score final : " + nfc(gameLogic.score), LARGEUR/2, yS);
    yS += 48;
    text("Meilleur combo : " + gameLogic.comboMax, LARGEUR/2, yS);
    yS += 48;
    text("Précision : " + nf(gameLogic.getPrecision(), 1, 1) + "%", LARGEUR/2, yS);
    yS += 48;

    // Barres par note
    textSize(17);
    fill(180, 180, 220);
    text("Notes réussies : " + gameLogic.notesBien +
         " / " + gameLogic.totalNotes, LARGEUR/2, yS);
  }

  // ── Confettis (victoire) ──────────────────────────────────
  float[] confX = new float[120];
  float[] confY = new float[120];
  float[] confVy = new float[120];
  float[] confVx = new float[120];
  color[] confC = new color[120];
  boolean confInit = false;

  void afficherConfettis() {
    if (!confInit) {
      for (int i = 0; i < 120; i++) {
        confX[i]  = random(LARGEUR);
        confY[i]  = random(-200, 0);
        confVy[i] = random(1.5, 4);
        confVx[i] = random(-1.5, 1.5);
        confC[i]  = COULEURS_NOTES[(int)random(NB_NOTES)];
      }
      confInit = true;
    }
    noStroke();
    for (int i = 0; i < 120; i++) {
      confX[i] += confVx[i];
      confY[i] += confVy[i];
      if (confY[i] > HAUTEUR) { confY[i] = -10; confX[i] = random(LARGEUR); }
      fill(confC[i]);
      rect(confX[i], confY[i], 10, 14, 2);
    }
  }

  // ── Particules d'explosion ────────────────────────────────
  void ajouterExplosion(int noteIndex) {
    int x = xCouloir(noteIndex) + LARGEUR_COULOIR / 2;
    int y = gameLogic.Y_TARGET;
    color c = COULEURS_NOTES[noteIndex];
    for (int i = 0; i < 18; i++) {
      particules.add(new Particule(x, y, c));
    }
    flashCouloir[noteIndex] = 1.0;
    pulsationTarget = 1.0;
  }

  void mettreAJourParticules() {
    ArrayList<Particule> mortes = new ArrayList<Particule>();
    for (Particule p : particules) {
      p.mettreAJour();
      p.afficher();
      if (p.estMorte()) mortes.add(p);
    }
    particules.removeAll(mortes);
  }

  // ── Utilitaires ───────────────────────────────────────────
  int xCouloir(int i) {
    return MARGE_GAUCHE + i * LARGEUR_COULOIR;
  }
}

// ── Classe particule ─────────────────────────────────────────
class Particule {
  float x, y, vx, vy, vie, taille;
  color c;

  Particule(float x, float y, color c) {
    this.x      = x;
    this.y      = y;
    this.c      = c;
    this.vx     = random(-5, 5);
    this.vy     = random(-8, -2);
    this.vie    = 1.0;
    this.taille = random(4, 12);
  }

  void mettreAJour() {
    x   += vx;
    y   += vy;
    vy  += 0.3;  // gravité
    vie -= 0.035;
  }

  void afficher() {
    float alpha = vie * 255;
    noStroke();
    fill(red(c), green(c), blue(c), alpha);
    ellipse(x, y, taille * vie, taille * vie);
  }

  boolean estMorte() { return vie <= 0; }
}

import processing.serial.*;

// ── États du jeu ────────────────────────────────────────────
final int ETAT_MENU     = 0;
final int ETAT_JEU      = 1;
final int ETAT_PAUSE    = 2;
final int ETAT_GAMEOVER = 3;
final int ETAT_VICTOIRE = 4;

int etatActuel = ETAT_MENU;

// ── Constantes globales ──────────────────────────────────────
final int NB_NOTES  = 8;
final int LARGEUR   = 1280;
final int HAUTEUR   = 720;
final int FPS_CIBLE = 60;

// ── Noms, fréquences et couleurs des 8 notes ────────────────
// ✅ Fréquences réelles mesurées sur l'oscilloscope
final String[] NOMS_NOTES  = {"La", "Si", "Do", "Ré", "Mi", "Fa", "Sol", "La'"};
final int[]    FREQS_NOTES = {385, 479, 530, 557, 605, 687, 799, 869};
final color[]  COULEURS_NOTES = {
  color(255,  80,  80),   // La  — rouge
  color(255, 160,  40),   // Si  — orange
  color(255, 230,  50),   // Do  — jaune
  color( 80, 200,  80),   // Ré  — vert
  color( 50, 180, 255),   // Mi  — bleu ciel
  color( 80,  80, 255),   // Fa  — bleu
  color(160,  60, 220),   // Sol — violet
  color(220,  60, 160)    // La' — rose
};

// ── Assets images ────────────────────────────────────────────
PImage imgBgMenu, imgBgJeu, imgLogo;
PImage[] imgNotes   = new PImage[NB_NOTES];
PImage[] imgTargets = new PImage[NB_NOTES];
boolean assetsChargees = false;

// ── Modules globaux ──────────────────────────────────────────
SerialHandler serialHandler;
GameLogic     gameLogic;
UIMenu        uiMenu;
UIGame        uiGame;

// ── Polices de caractères ────────────────────────────────────
PFont fonteTitre, fonteUI, fonteScore;

// ============================================================
void setup() {
  size(1280, 720);
  frameRate(FPS_CIBLE);
  smooth(4);

  chargerFontes();
  chargerImages();

  serialHandler = new SerialHandler(this);
  gameLogic     = new GameLogic();
  uiMenu        = new UIMenu();
  uiGame        = new UIGame();

  gameLogic.chargerChanson("songs/song1.txt");

  println("[INIT] Guitar Hero Processing démarré.");
  println("[INIT] Port série détecté : " + serialHandler.getPortActif());
}

// ============================================================
void draw() {
  serialHandler.mettreAJour();

  switch (etatActuel) {
    case ETAT_MENU:
      uiMenu.afficher();
      break;
    case ETAT_JEU:
      gameLogic.mettreAJour();
      uiGame.afficher();
      if (gameLogic.estTerminee()) {
        etatActuel = gameLogic.estVictoire() ? ETAT_VICTOIRE : ETAT_GAMEOVER;
      }
      break;
    case ETAT_PAUSE:
      uiGame.afficher();
      uiGame.afficherPause();
      break;
    case ETAT_GAMEOVER:
      uiGame.afficherGameOver();
      break;
    case ETAT_VICTOIRE:
      uiGame.afficherVictoire();
      break;
  }
}

// ============================================================
// Navigation pilotée par l'instrument (ET4.3)
void surNoteDetectee(int indexNote) {
  switch (etatActuel) {
    case ETAT_MENU:
      uiMenu.naviguer(indexNote);
      break;
    case ETAT_JEU:
      gameLogic.validerNote(indexNote);
      break;
    case ETAT_GAMEOVER:
    case ETAT_VICTOIRE:
      etatActuel = ETAT_MENU;
      break;
  }
}

// ── Démarrer une partie ──────────────────────────────────────
void demarrerPartie() {
  gameLogic.reinitialiser();
  uiGame.reinitialiser();
  etatActuel = ETAT_JEU;
  println("[JEU] Partie démarrée !");
}

// ── Clavier (debug uniquement) ───────────────────────────────
void keyPressed() {
  if (key == 'p' || key == 'P') {
    if (etatActuel == ETAT_JEU)        etatActuel = ETAT_PAUSE;
    else if (etatActuel == ETAT_PAUSE) etatActuel = ETAT_JEU;
  }
  if (keyCode == ESC) {
    key = 0;
    etatActuel = ETAT_MENU;
  }
}

// ── Souris ───────────────────────────────────────────────────
void mousePressed() {
  if (etatActuel == ETAT_MENU) {
    uiMenu.mousePressed();
  }
  if (etatActuel == ETAT_GAMEOVER || etatActuel == ETAT_VICTOIRE) {
    etatActuel = ETAT_MENU;
  }
}

void mouseMoved() {
  if (etatActuel == ETAT_MENU) {
    int yBase      = 340;
    int espacement = 80;
    for (int i = 0; i < uiMenu.OPTIONS.length; i++) {
      int yOption = yBase + i * espacement;
      if (mouseX > LARGEUR/2 - 210 && mouseX < LARGEUR/2 + 210 &&
          mouseY > yOption - 30    && mouseY < yOption + 30) {
        uiMenu.indexSelectionne = i;
      }
    }
  }
}

// ── Chargement des ressources ────────────────────────────────
void chargerImages() {
  try {
    imgBgMenu = loadImage("images/bg_menu.png");
    imgBgJeu  = loadImage("images/bg_game.png");
    imgLogo   = loadImage("images/logo.png");
    for (int i = 0; i < NB_NOTES; i++) {
      imgNotes[i]   = loadImage("images/note_"   + i + ".png");
      imgTargets[i] = loadImage("images/target_" + i + ".png");
    }
    assetsChargees = true;
    println("[ASSETS] Images chargées avec succès.");
  } catch (Exception e) {
    println("[ASSETS] Images manquantes — formes de secours activées.");
    assetsChargees = false;
  }
}

void chargerFontes() {
  fonteTitre = createFont("Georgia Bold",      64, true);
  fonteUI    = createFont("Courier New Bold",  20, true);
  fonteScore = createFont("Courier New Bold",  32, true);
}

// ── OBLIGATOIRE — Processing n'appelle serialEvent que depuis le fichier principal
void serialEvent(Serial p) {
  serialHandler.serialEvent(p);
}

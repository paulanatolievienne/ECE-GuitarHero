class UIMenu {

  final String[] OPTIONS = {"▶  JOUER", "⚙  OPTIONS", "ℹ  À PROPOS"};
  int indexSelectionne = 0;

  boolean dansOptions = false;
  boolean dansAPropos = false;

  float   angleAnim   = 0;
  float[] yEtoiles    = new float[80];
  float[] xEtoiles    = new float[80];
  float[] sEtoiles    = new float[80];

  int derniereNote    = -1;
  int derniereNoteMs  = 0;

  UIMenu() {
    for (int i = 0; i < 80; i++) {
      xEtoiles[i] = random(LARGEUR);
      yEtoiles[i] = random(HAUTEUR);
      sEtoiles[i] = random(1, 4);
    }
  }

  void afficher() {
    if (dansOptions) { afficherOptions(); return; }
    if (dansAPropos) { afficherAPropos(); return; }

    angleAnim += 0.005;

    if (assetsChargees && imgBgMenu != null) {
      image(imgBgMenu, 0, 0, LARGEUR, HAUTEUR);
    } else {
      afficherFondAnimé();
    }

    if (assetsChargees && imgLogo != null) {
      float logoW = imgLogo.width * 0.6;
      float logoH = imgLogo.height * 0.6;
      image(imgLogo, (LARGEUR - logoW) / 2, 40, logoW, logoH);
    } else {
      afficherTitreTexte();
    }

    int yBase = 340;
    int espacement = 80;
    for (int i = 0; i < OPTIONS.length; i++) {
      boolean selectionne = (i == indexSelectionne);
      afficherOption(OPTIONS[i], LARGEUR / 2, yBase + i * espacement, selectionne);
    }

    afficherGuideNavigation();
    afficherFeedbackNote();

    textFont(fonteUI);
    textSize(14);
    fill(180, 200, 255, 180);
    textAlign(LEFT, BOTTOM);
    text("Port: " + serialHandler.getPortActif(), 15, HAUTEUR - 10);
    textAlign(CENTER, CENTER);
  }

  void afficherFondAnimé() {
    for (int y = 0; y < HAUTEUR; y++) {
      float t = (float)y / HAUTEUR;
      stroke(lerpColor(color(10, 5, 30), color(5, 0, 15), t));
      line(0, y, LARGEUR, y);
    }
    noStroke();

    for (int i = 0; i < 80; i++) {
      yEtoiles[i] += sEtoiles[i] * 0.3;
      if (yEtoiles[i] > HAUTEUR) yEtoiles[i] = 0;
      float alpha = 150 + 100 * sin(angleAnim * 3 + i);
      fill(255, 255, 255, alpha);
      ellipse(xEtoiles[i], yEtoiles[i], sEtoiles[i], sEtoiles[i]);
    }

    noFill();
    for (int i = 0; i < NB_NOTES; i++) {
      float angle = angleAnim + i * TWO_PI / NB_NOTES;
      float x = LARGEUR/2 + cos(angle) * 350;
      float y = HAUTEUR/2 + sin(angle) * 200;
      color c = COULEURS_NOTES[i];
      fill(red(c), green(c), blue(c), 30 + 20 * sin(angleAnim * 2 + i));
      noStroke();
      ellipse(x, y, 200, 200);
    }
  }

  void afficherTitreTexte() {
    textFont(fonteTitre);
    textSize(72);
    textAlign(CENTER, CENTER);
    fill(0, 0, 0, 120);
    text("GUITAR HERO", LARGEUR/2 + 4, 140 + 4);
    fill(255, 200, 50);
    text("GUITAR HERO", LARGEUR/2, 140);
    textSize(28);
    fill(200, 180, 255);
    text("◈  8 NOTES  ◈", LARGEUR/2, 200);
  }

  void afficherOption(String texte, float x, float y, boolean selectionne) {
    if (selectionne) {
      noStroke();
      fill(255, 220, 50, 40);
      rectMode(CENTER);
      rect(x, y, 420, 58, 12);
      rectMode(CORNER);

      strokeWeight(2);
      stroke(255, 220, 50, 180 + 60 * sin(angleAnim * 8));
      noFill();
      rectMode(CENTER);
      rect(x, y, 424, 62, 12);
      rectMode(CORNER);
      noStroke();

      textFont(fonteUI);
      textSize(26);
      textAlign(CENTER, CENTER);
      fill(255, 220, 50);
      text(texte, x, y);

      fill(255, 220, 50, 150 + 100 * sin(angleAnim * 8));
      text("◄", x - 240, y);
      text("►", x + 240, y);

    } else {
      textFont(fonteUI);
      textSize(24);
      textAlign(CENTER, CENTER);
      fill(180, 180, 220);
      text(texte, x, y);
    }
  }

  void afficherGuideNavigation() {
    int yGuide = HAUTEUR - 60;
    textFont(fonteUI);
    textSize(15);
    textAlign(CENTER, CENTER);
    afficherPastilleNote(0, LARGEUR/2 - 180, yGuide, "La = Monter");
    afficherPastilleNote(4, LARGEUR/2,       yGuide, "Mi = Valider");
    afficherPastilleNote(7, LARGEUR/2 + 180, yGuide, "La' = Descendre");
  }

  void afficherPastilleNote(int idx, float x, float y, String label) {
    color c = COULEURS_NOTES[idx];
    fill(c);
    noStroke();
    ellipse(x - 40, y, 22, 22);
    fill(200, 200, 240);
    textAlign(LEFT, CENTER);
    text(label, x - 28, y);
    textAlign(CENTER, CENTER);
  }

  void afficherFeedbackNote() {
    if (derniereNote < 0) return;
    int age = millis() - derniereNoteMs;
    if (age > 600) { derniereNote = -1; return; }

    float alpha  = map(age, 0, 600, 255, 0);
    float taille = map(age, 0, 600, 120, 40);
    color c = COULEURS_NOTES[derniereNote];
    fill(red(c), green(c), blue(c), alpha);
    noStroke();
    ellipse(LARGEUR - 80, 80, taille, taille);
    textFont(fonteUI);
    textSize(16);
    fill(255, 255, 255, alpha);
    textAlign(CENTER, CENTER);
    text(NOMS_NOTES[derniereNote], LARGEUR - 80, 80);
  }

  void afficherOptions() {
    background(10, 5, 30);
    textFont(fonteTitre);
    textSize(40);
    fill(255, 220, 50);
    textAlign(CENTER, CENTER);
    text("OPTIONS", LARGEUR/2, 80);

    textFont(fonteUI);
    textSize(20);
    fill(200, 200, 255);
    textAlign(LEFT, CENTER);

    int yO = 180;
    text("BPM de la partition : " + gameLogic.bpm,          200, yO);
    text("Port série actif    : " + serialHandler.getPortActif(), 200, yO + 50);
    text("Mode simulation     : " + (serialHandler.simActif ? "ON" : "OFF"), 200, yO + 100);
    text("Notes dans la démo  : " + gameLogic.notesPartition.size(), 200, yO + 150);

    String[] ports = Serial.list();
    text("Ports disponibles :", 200, yO + 220);
    for (int i = 0; i < min(ports.length, 5); i++) {
      text("  [" + i + "] " + ports[i], 200, yO + 260 + i * 35);
    }

    textFont(fonteUI);
    textSize(16);
    fill(150, 150, 200);
    textAlign(CENTER, BOTTOM);
    text("Jouez n'importe quelle note pour revenir au menu", LARGEUR/2, HAUTEUR - 20);
  }

  void afficherAPropos() {
    background(10, 5, 30);
    textFont(fonteTitre);
    textSize(36);
    fill(255, 220, 50);
    textAlign(CENTER, CENTER);
    text("À PROPOS", LARGEUR/2, 70);

    textFont(fonteUI);
    textSize(17);
    fill(200, 200, 255);
    textAlign(LEFT, CENTER);
    int yA = 140;
    int pas = 36;

    text("Projet : Interface Guitar Hero sur Processing",    140, yA);
    text("Instrument : Générateur de fréquences (NE555)",   140, yA +   pas);
    text("Communication : Arduino → USB série → Processing", 140, yA + 2*pas);
    text("8 notes : La Si Do Ré Mi Fa Sol La'",              140, yA + 3*pas);
    text("Notes correspondantes (Hz) :",                     140, yA + 4*pas + 10);

    for (int i = 0; i < NB_NOTES; i++) {
      fill(COULEURS_NOTES[i]);
      ellipse(160, yA + 5*pas + 20 + i*32, 18, 18);
      fill(220, 220, 255);
      text(NOMS_NOTES[i] + "  →  " + FREQS_NOTES[i] + " Hz", 180, yA + 5*pas + 20 + i*32);
    }

    textFont(fonteUI);
    textSize(16);
    fill(150, 150, 200);
    textAlign(CENTER, BOTTOM);
    text("Jouez n'importe quelle note pour revenir au menu", LARGEUR/2, HAUTEUR - 20);
  }

  // ── Navigation pilotée par l'instrument ──────────────────
  void naviguer(int indexNote) {
    derniereNote   = indexNote;
    derniereNoteMs = millis();

    if (dansOptions || dansAPropos) {
      dansOptions = false;
      dansAPropos = false;
      return;
    }

    if      (indexNote == 0) indexSelectionne = (indexSelectionne - 1 + OPTIONS.length) % OPTIONS.length;
    else if (indexNote == 7) indexSelectionne = (indexSelectionne + 1) % OPTIONS.length;
    else if (indexNote == 4) valider();
  }

  void valider() {
    switch (indexSelectionne) {
      case 0: demarrerPartie(); break;
      case 1: dansOptions = true; break;
      case 2: dansAPropos = true; break;
    }
  }

  void reinitialiser() {
    indexSelectionne = 0;
    dansOptions      = false;
    dansAPropos      = false;
  }

  // ── Clic souris ───────────────────────────────────────────
  void mousePressed() {
    if (dansOptions || dansAPropos) {
      dansOptions = false;
      dansAPropos = false;
      return;
    }
    int yBase = 340;
    int espacement = 80;
    for (int i = 0; i < OPTIONS.length; i++) {
      int yOption = yBase + i * espacement;
      if (mouseX > LARGEUR/2 - 210 && mouseX < LARGEUR/2 + 210 &&
          mouseY > yOption - 30    && mouseY < yOption + 30) {
        indexSelectionne = i;
        valider();
        return;
      }
    }
  }

}

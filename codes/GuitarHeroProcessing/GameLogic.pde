class GameLogic {

  final int FENETRE_PARFAIT = 300;   // très large
  final int FENETRE_BIEN    = 500;
  final int FENETRE_OK      = 700;   // presque toute la zone

  final int Y_TARGET    = 580;
  final float VITESSE   = 150;       // notes très lentes

  int   score          = 0;
  int   combo          = 0;
  int   comboMax       = 0;
  int   multiplicateur = 1;
  int   vies           = 3;
  int   notesBien      = 0;
  int   notesRatees    = 0;
  int   totalNotes     = 0;

  boolean partieTerminee = false;
  boolean victoire       = false;

  int     bpm        = 120;
  long    msParBeat;
  long    tempsDebut = 0;
  long    tempsActuel = 0;

  ArrayList<NoteJeu> notesPartition = new ArrayList<NoteJeu>();
  ArrayList<NoteJeu> notesActives   = new ArrayList<NoteJeu>();
  int indexProchaine = 0;

  String dernierResultat   = "";
  int    dernierResultatMs = 0;
  int    dureeResultatMs   = 800;
  color  couleurResultat   = color(255);

  GameLogic() {}

  void chargerChanson(String fichier) {
    notesPartition.clear();
    totalNotes = 0;
    String[] lignes = loadStrings(fichier);

    if (lignes == null || lignes.length == 0) {
      println("[CHANSON] Fichier introuvable : " + fichier);
      chargerChansonDemo();
      return;
    }

    bpm = int(trim(lignes[0]));
    if (bpm <= 0) bpm = 120;
    msParBeat = 60000L / bpm;
    println("[CHANSON] BPM=" + bpm + " | ms/beat=" + msParBeat);

    for (int i = 1; i < lignes.length; i++) {
      String ligne = trim(lignes[i]);
      if (ligne.length() == 0 || ligne.startsWith("//")) continue;
      String[] parts = split(ligne, ' ');
      if (parts.length >= 2) {
        float beat = float(parts[0]);
        int   note = int(parts[1]);
        if (note >= 0 && note < NB_NOTES) {
          notesPartition.add(new NoteJeu(beat, note));
          totalNotes++;
        }
      }
    }
    println("[CHANSON] " + totalNotes + " notes chargees.");
  }

  void chargerChansonDemo() {
    println("[CHANSON] Demo integree.");
    bpm = 100;
    msParBeat = 60000L / bpm;
    float[] beats = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};
    int[]   notes = {0, 2, 4, 6, 7, 5, 3, 1, 0, 4, 2,  6,  5,  3,  7,  0};
    for (int i = 0; i < beats.length; i++) {
      notesPartition.add(new NoteJeu(beats[i], notes[i]));
    }
    totalNotes = notesPartition.size();
  }

  void reinitialiser() {
    score          = 0;
    combo          = 0;
    comboMax       = 0;
    multiplicateur = 1;
    vies           = 10;       // beaucoup plus de vies
    notesBien      = 0;
    notesRatees    = 0;
    partieTerminee = false;
    victoire       = false;
    indexProchaine = 0;
    notesActives.clear();
    dernierResultat = "";
    for (NoteJeu n : notesPartition) n.reinitialiser();
    tempsDebut  = millis();
    tempsActuel = 0;
    println("[JEU] Reinitialisation OK.");
  }

  void mettreAJour() {
    if (partieTerminee) return;

    tempsActuel = millis() - tempsDebut;
    float beatFlottant = (float)tempsActuel / msParBeat;
    float beatsAvance  = (float)HAUTEUR / (VITESSE * (float)msParBeat / 1000.0);

    // Faire apparaître les nouvelles notes
    while (indexProchaine < notesPartition.size()) {
      NoteJeu prochaine = notesPartition.get(indexProchaine);
      if (beatFlottant >= prochaine.beat - beatsAvance) {
        prochaine.yPos      = 0;
        prochaine.estActive = true;
        prochaine.tDebut    = tempsActuel;
        notesActives.add(prochaine);
        indexProchaine++;
      } else break;
    }

    // Mettre à jour la position des notes actives
    ArrayList<NoteJeu> aSupprimer = new ArrayList<NoteJeu>();
    for (NoteJeu note : notesActives) {
      float dt = (tempsActuel - note.tDebut) / 1000.0;
      note.yPos = (int)(dt * VITESSE);

      // ✅ Note validée avec succès → supprimer immédiatement
      if (note.estJouee && note.estBonne) {
        aSupprimer.add(note);
        continue;
      }

      // Note ratée seulement quand elle sort complètement de l'écran
      if (!note.estJouee && note.yPos > HAUTEUR - 20) {
        noterRate(note);
        aSupprimer.add(note);
        continue;
      }

      // Note hors écran → supprimer
      if (note.yPos > HAUTEUR + 50) {
        aSupprimer.add(note);
      }
    }
    notesActives.removeAll(aSupprimer);

    // Vérifier fin de partie
    if (vies <= 0) {
      partieTerminee = true;
      victoire       = false;
      println("[JEU] Game Over ! Score=" + score);
    }
    if (indexProchaine >= notesPartition.size() && notesActives.isEmpty()) {
      partieTerminee = true;
      victoire       = true;
      println("[JEU] Victoire ! Score=" + score);
    }
  }

  void validerNote(int indexNote) {
    if (partieTerminee) return;

    NoteJeu meilleure = null;
    int     ecartMin  = Integer.MAX_VALUE;

    for (NoteJeu note : notesActives) {
      if (note.indexNote == indexNote && !note.estJouee) {
        int ecartY = abs(note.yPos - Y_TARGET);
        if (ecartY < ecartMin) {
          ecartMin  = ecartY;
          meilleure = note;
        }
      }
    }

    if (meilleure == null) {
      noterRate(null);
      return;
    }

    int ecartMs = (int)(ecartMin / VITESSE * 1000);

    if      (ecartMs <= FENETRE_PARFAIT) noterSucces(meilleure, "PARFAIT !", color(255, 230, 50),  100);
    else if (ecartMs <= FENETRE_BIEN)    noterSucces(meilleure, "BIEN !",    color(100, 220, 100),  75);
    else if (ecartMs <= FENETRE_OK)      noterSucces(meilleure, "OK",        color(200, 200, 200),  50);
    else                                 noterRate(meilleure);
  }

  void noterSucces(NoteJeu note, String label, color c, int pts) {
    note.estJouee = true;
    note.estBonne = true;
    // ✅ On ne supprime PAS ici — la boucle mettreAJour() s'en charge
    combo++;
    if (combo > comboMax) comboMax = combo;
    if (combo % 10 == 0 && multiplicateur < 4) multiplicateur++;
    score += pts * multiplicateur;
    notesBien++;
    afficherResultat(label + " x" + multiplicateur, c);
    println("[SCORE] " + label + " | +" + (pts*multiplicateur) + " | Total=" + score);
  }

  void noterRate(NoteJeu note) {
    if (note != null) note.estJouee = true;
    combo          = 0;
    multiplicateur = 1;
    vies           = max(0, vies - 1);
    notesRatees++;
    afficherResultat("RATE", color(255, 60, 60));
    println("[SCORE] Rate ! Vies=" + vies);
  }

  void afficherResultat(String txt, color c) {
    dernierResultat   = txt;
    couleurResultat   = c;
    dernierResultatMs = millis();
  }

  void surBeatArduino() {
    println("[BEAT] Beat Arduino recu a t=" + tempsActuel);
  }

  boolean estTerminee() { return partieTerminee; }
  boolean estVictoire() { return victoire; }

  float getPrecision() {
    if (totalNotes == 0) return 0;
    return 100.0 * notesBien / totalNotes;
  }

  String getEtoiles() {
    float p = getPrecision();
    if (p >= 95) return "XXXXX";
    if (p >= 80) return "XXXX-";
    if (p >= 60) return "XXX--";
    if (p >= 40) return "XX---";
    return "X----";
  }
}

class NoteJeu {
  float beat;
  int   indexNote;
  int   yPos;
  long  tDebut;
  boolean estActive = false;
  boolean estJouee  = false;
  boolean estBonne  = false;

  NoteJeu(float beat, int indexNote) {
    this.beat      = beat;
    this.indexNote = indexNote;
  }

  void reinitialiser() {
    yPos      = 0;
    tDebut    = 0;
    estActive = false;
    estJouee  = false;
    estBonne  = false;
  }
}

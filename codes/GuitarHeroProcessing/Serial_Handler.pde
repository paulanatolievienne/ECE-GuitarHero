// ============================================================
//  SERIAL_HANDLER.pde — Communication Arduino ↔ Processing
//  Version robuste : détection par plages adaptées à chaque note
// ============================================================

class SerialHandler {

  // ── Configuration ─────────────────────────────────────────
  final int  BAUD_RATE        = 9600;
  final int  SILENCE_MS       = 300;
  final int  FRAMES_STABILITE = 1;    // confirmation immédiate — 1 seule frame

  // ── Plages de fréquences pour chaque note ─────────────────
  // ✅ Plages calibrées sur les vraies mesures du Serial Monitor
  int[][] PLAGES = {
    {0, 440},   // Note 0 : La  — ~385 Hz  (très instable, large plage)
    {441, 490},   // Note 1 : Si  — ~479 Hz
    {491, 535},   // Note 2 : Do  — ~530 Hz
    {536, 570},   // Note 3 : Ré  — ~557 Hz
    {571, 650},   // Note 4 : Mi  — ~605 Hz
    {651, 745},   // Note 5 : Fa  — ~687 Hz
    {746, 830},   // Note 6 : Sol — ~799 Hz
    {831, 900}    // Note 7 : La' — ~869 Hz
  };

  // ── État interne ───────────────────────────────────────────
  Serial  port;
  String  portActif         = "AUCUN";

  int     freqBrute         = 0;
  int     noteCourante      = -1;
  int     noteConfirmee     = -1;
  int     compteurStabilite = 0;

  boolean beatRecu          = false;
  long    dernierSignalMs   = 0;

  int[]   historiqueFreqs   = new int[30];
  int     indexHistorique   = 0;

  boolean simActif          = false;
  int     simTimerDernier   = 0;
  int     simNoteIndex      = 0;

  // ── Constructeur ──────────────────────────────────────────
  SerialHandler(PApplet app) {
    String[] ports = Serial.list();
    println("[SERIAL] Ports disponibles :");
    for (int i = 0; i < ports.length; i++) {
      println("  [" + i + "] " + ports[i]);
    }

    if (ports.length == 0) {
      println("[SERIAL] Aucun port détecté — mode simulation.");
      return;
    }

    try {
      port = new Serial(app, "COM13", BAUD_RATE);
      port.bufferUntil('\n');
      portActif = "COM13";
      println("[SERIAL] Connecte sur : COM13");
    } catch (Exception e) {
      println("[SERIAL] Erreur : " + e.getMessage());
    }
  }

  // ── Appelé chaque frame depuis draw() ─────────────────────
  void mettreAJour() {
    if (millis() - dernierSignalMs > SILENCE_MS && noteCourante != -1) {
      noteCourante      = -1;
      noteConfirmee     = -1;
      compteurStabilite = 0;
    }
    if (port == null) simulerNote();
  }

  // ── Événement série ───────────────────────────────────────
  void serialEvent(Serial p) {
    String ligne = p.readStringUntil('\n');
    if (ligne == null) return;

    // Nettoyage complet de tous les caractères parasites
    ligne = ligne.trim();
    ligne = ligne.replace("\r", "");
    ligne = ligne.replace("\n", "");
    ligne = ligne.replace("\t", "");

    if (ligne.length() == 0) return;

    println("[BRUT] '" + ligne + "'");  // debug — montre les caractères exacts

    if (ligne.equals("BEAT")) {
      beatRecu = true;
      gameLogic.surBeatArduino();
      return;
    }

    if (ligne.equals("STOP")) {
      dernierSignalMs = millis() - SILENCE_MS - 1;
      return;
    }

    if (ligne.startsWith("F:")) {
      String valeur = ligne.substring(2).trim();
      // Garder uniquement les chiffres
      valeur = valeur.replaceAll("[^0-9]", "");
      if (valeur.length() > 0) {
        int freq = Integer.parseInt(valeur);
        if (freq > 0) {
          traiterFrequence(freq);
          dernierSignalMs = millis();
        }
      }
    }
  }

  // ── Détection par plages ───────────────────────────────────
  void traiterFrequence(int freq) {
    freqBrute = freq;
    historiqueFreqs[indexHistorique % 30] = freq;
    indexHistorique++;

    int noteDetectee = -1;
    for (int i = 0; i < NB_NOTES; i++) {
      if (freq >= PLAGES[i][0] && freq <= PLAGES[i][1]) {
        noteDetectee = i;
        break;
      }
    }

    if (noteDetectee == noteCourante && noteDetectee != -1) {
      compteurStabilite++;
      if (compteurStabilite >= FRAMES_STABILITE && noteDetectee != noteConfirmee) {
        noteConfirmee = noteDetectee;
        surNoteDetectee(noteConfirmee);
        println("[NOTE] Confirmee : " + NOMS_NOTES[noteConfirmee] + " (" + freq + " Hz)");
      }
    } else {
      noteCourante      = noteDetectee;
      compteurStabilite = (noteDetectee != -1) ? 1 : 0;
      if (noteDetectee != noteConfirmee) noteConfirmee = -1;
    }
  }

  // ── Simulation sans Arduino ───────────────────────────────
  void simulerNote() {
    if (!simActif) return;
    if (millis() - simTimerDernier > 1500) {
      simTimerDernier = millis();
      traiterFrequence(FREQS_NOTES[simNoteIndex]);
      simNoteIndex = (simNoteIndex + 1) % NB_NOTES;
    }
  }

  void activerSimulation(boolean actif) {
    simActif = actif;
    println("[SERIAL] Simulation " + (actif ? "activée" : "désactivée"));
  }

  // ── Getters ────────────────────────────────────────────────
  String  getPortActif()    { return portActif;    }
  int     getFreqBrute()    { return freqBrute;    }
  int     getNoteCourante() { return noteCourante; }
  boolean getBeatRecu()     {
    boolean b = beatRecu;
    beatRecu  = false;
    return b;
  }
}

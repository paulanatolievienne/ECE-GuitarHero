/**
 * ============================================================
 *  SAXO HERO — Code Arduino Nano
 *  Mesure fréquence NE555 → envoi série vers Processing
 * ============================================================
 *
 *  CÂBLAGE (Arduino Nano) :
 *  ─────────────────────────────────────────────────────────
 *
 *  NE555 (alimentation) :
 *    Pin 8 (VCC)  → 5V Arduino
 *    Pin 1 (GND)  → GND Arduino
 *
 *  NE555 (signal) :
 *    Pin 3 (OUT)  → Résistance 10kΩ → Pin D2 Arduino
 *                                   → Résistance 10kΩ → GND
 *    (diviseur de tension 5V→2.5V, sécurité pour la pin)
 *
 *  Schéma simplifié :
 *
 *    NE555 pin3 ──[10kΩ]──┬── D2 (Arduino)
 *                         │
 *                       [10kΩ]
 *                         │
 *                        GND
 *
 *  ⚠️  Ne jamais connecter la sortie NE555 directement
 *      sans résistance — risque de dépasser 5V selon
 *      l'alimentation du NE555.
 *
 *  PROTOCOLE SÉRIE ENVOYÉ À PROCESSING :
 *  ─────────────────────────────────────
 *    "F:262\n"  → fréquence mesurée en Hz
 *    "STOP\n"   → silence (aucun signal)
 *    "BEAT\n"   → battement métronome (toutes les X ms)
 *
 *  CORRESPONDANCE NOTES :
 *  ─────────────────────
 *    Do4  = 262 Hz   Fa4  = 349 Hz
 *    Ré4  = 294 Hz   Sol4 = 392 Hz
 *    Mi4  = 330 Hz   La4  = 440 Hz
 *                    Si4  = 494 Hz
 *                    Do5  = 523 Hz
 * ============================================================
 */

// ── Pins ─────────────────────────────────────────────────────
const int PIN_NE555 = 2;        // Signal NE555 → D2 (interrupt capable)

// ── Configuration mesure ─────────────────────────────────────
const long TIMEOUT_US     = 50000;  // 50ms max d'attente (= 20 Hz min)
const int  TOLERANCE_HZ   = 20;     // ±Hz pour valider une note
const int  NB_MESURES     = 5;      // moyenne sur N mesures
const int  DELAI_ENVOI_MS = 40;     // envoi toutes les 40ms (~25fps)

// ── Configuration métronome ───────────────────────────────────
const int BPM_DEFAUT      = 100;    // BPM par défaut (même que song1.txt)
long      msParBeat;                // calculé depuis BPM
long      dernierBeatMs   = 0;

// ── Variables internes ────────────────────────────────────────
long      dernierEnvoiMs  = 0;
int       freqLisse       = 0;      // fréquence moyennée
int       mesures[NB_MESURES];
int       indexMesure     = 0;

// ── Notes de référence (8 notes) ─────────────────────────────
const int NB_NOTES = 8;
const int FREQS_NOTES[NB_NOTES] = {262, 294, 330, 349, 392, 440, 494, 523};

// ============================================================
void setup() {
  Serial.begin(9600);
  pinMode(PIN_NE555, INPUT);

  msParBeat = 60000L / BPM_DEFAUT;

  // Initialiser le tableau de mesures
  for (int i = 0; i < NB_MESURES; i++) mesures[i] = 0;

  Serial.println("INIT");
  Serial.print("BPM:");
  Serial.println(BPM_DEFAUT);
}

// ============================================================
void loop() {

  long maintenant = millis();

  // ── 1. Mesurer la fréquence du NE555 ─────────────────────
  int freqMesuree = mesurerFrequence();

  // Ajouter dans le tableau glissant
  mesures[indexMesure % NB_MESURES] = freqMesuree;
  indexMesure++;

  // Calculer la moyenne (ignorer les zéros)
  freqLisse = calculerMoyenne();

  // ── 2. Envoyer la fréquence à Processing ─────────────────
  if (maintenant - dernierEnvoiMs >= DELAI_ENVOI_MS) {
    dernierEnvoiMs = maintenant;

    if (freqLisse > 0) {
      // Vérifier si la fréquence correspond à une note valide
      if (estNoteValide(freqLisse)) {
        Serial.print("F:");
        Serial.println(freqLisse);
      } else {
        // Fréquence hors gamme → envoyer quand même pour debug
        Serial.print("F:");
        Serial.println(freqLisse);
      }
    } else {
      Serial.println("STOP");
    }
  }

  // ── 3. Métronome → envoyer BEAT à Processing ─────────────
  if (maintenant - dernierBeatMs >= msParBeat) {
    dernierBeatMs = maintenant;
    Serial.println("BEAT");
  }
}

// ============================================================
//  Mesure de la fréquence via pulseIn
//  Retourne la fréquence en Hz, ou 0 si silence
// ============================================================
int mesurerFrequence() {
  // pulseIn mesure la durée d'un état HAUT en microsecondes
  long dureeHaute = pulseIn(PIN_NE555, HIGH, TIMEOUT_US);

  if (dureeHaute == 0) return 0;  // timeout = silence

  // Période complète ≈ 2 × durée haute (signal carré ~50% rapport cyclique)
  // Pour NE555 astable : rapport cyclique ≠ 50%, correction possible
  // Formule simplifiée : f = 1 / T = 1 000 000 / (2 × dureeHaute)
  long freq = 1000000L / (dureeHaute * 2);

  // Filtrer les valeurs aberrantes (hors plage instrumentale)
  if (freq < 200 || freq > 600) return 0;

  return (int)freq;
}

// ============================================================
//  Moyenne glissante sur NB_MESURES
// ============================================================
int calculerMoyenne() {
  long somme  = 0;
  int  compte = 0;
  for (int i = 0; i < NB_MESURES; i++) {
    if (mesures[i] > 0) {
      somme += mesures[i];
      compte++;
    }
  }
  if (compte == 0) return 0;
  return (int)(somme / compte);
}

// ============================================================
//  Vérifier si la fréquence correspond à une note connue
// ============================================================
bool estNoteValide(int freq) {
  for (int i = 0; i < NB_NOTES; i++) {
    if (abs(freq - FREQS_NOTES[i]) <= TOLERANCE_HZ) return true;
  }
  return false;
}

// ============================================================
//  Commandes reçues depuis Processing (optionnel)
//  Processing peut envoyer : "BPM:120\n" pour changer le tempo
// ============================================================
void serialEvent() {
  if (Serial.available() > 0) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim();

    if (cmd.startsWith("BPM:")) {
      int nouveauBpm = cmd.substring(4).toInt();
      if (nouveauBpm > 0 && nouveauBpm <= 300) {
        msParBeat = 60000L / nouveauBpm;
        Serial.print("BPM_OK:");
        Serial.println(nouveauBpm);
      }
    }
  }
}

# Tangerine for Windows — PROGRESS

Replica per Windows di **Tangerine** (tangerineformac.com, Leap Studio, $29.99 una tantum, macOS 13+, Apple silicon).
Questo file contiene l'analisi dell'originale, come funziona, l'architettura scelta per Windows e il diario dei lavori.

---

## ⏸ PUNTO DI RIPRESA (aggiornato il 19/10/2026, sera)

**Stato: progetto completo — Tangerine for Windows 1.0.0 installato sul PC dell'utente.**
- Catalogo completo: 275/275 conversioni, 26 strumenti, Condividi e Vassoio; ritocchi grafici della revisione applicati.
- Fase 7 fatta: "Apri con Tangerine" (menu contestuale + Invia a), pagine Voci della ruota e Motori, installer
  `dist/Tangerine-1.0.0-Setup.exe` (332 MB, per il solo utente, motori inclusi). Installato in `%LOCALAPPDATA%\Programs\Tangerine`
  con integrazione Esplora e avvio automatico; disinstallabile da Impostazioni di Windows › App.
- Collaudi: sviluppo `--selftest` 323 OK e `--convtest` 275/275; dall'app installata (motori inclusi) 322 OK e 47/47 sul campione.

**Eventuali passi successivi (non richiesti):** prova manuale dell'utente e correzioni; menu compatto di Windows 11 (serve un pacchetto
MSIX con identità); suggerimento "Tocca Maiusc" durante i primi trascinamenti; firma digitale dell'installer.

Per ricostruire l'installer: `powershell -ExecutionPolicy Bypass -File tools\build-installer.ps1` (vedi §9).

---

## 1. Cos'è Tangerine (analisi del sito, 18/10/2026)

**"Il convertitore di file offline a zero clic."** Non ha una finestra principale: vive in background e si attiva
**mentre stai trascinando un file**. Mentre trascini, premi un tasto e attorno al puntatore appare una **ruota radiale**
(petali). Rilasci il file sul petalo → il file viene convertito/elaborato e la **copia nuova viene salvata accanto all'originale**.
L'originale non viene mai toccato. Tutto in locale, nessun upload, nessuna analytics.

### Le tre ruote (tasto premuto durante il trascinamento)

| Tasto Mac | Ruota | Contenuto |
|---|---|---|
| ⇧ Shift | **Conversioni** | Solo i formati di destinazione validi per quel file |
| ⌘ Command | **Strumenti** | Strumenti specifici per il tipo di file (comprimi, ritaglia, taglia…) |
| ⌃ Control | **Azioni** | AirDrop, Float, Copy, Move, Copy Path, Terminal (funzionano anche con cartelle e selezioni miste) |

Comportamento preciso (dal codice della demo):
- Basta **toccare** il tasto: lo rilasci e continui a trascinare, la ruota **resta aperta finché non rilasci il file** o annulli.
- Mentre la ruota è aperta, premendo un altro tasto si **cambia ruota** (Shift ↔ Command ↔ Control).
- Si riconosce un solo modificatore alla volta (se ne premi due insieme → niente).
- Al centro della ruota c'è un'etichetta (formato sorgente / voce evidenziata). Ad ogni cambio di petalo evidenziato parte un piccolo suono (`/sounds/highlight.wav`).
- Rilasciare fuori dai petali = drop normale (il file fa quello che avrebbe fatto senza Tangerine).
- Modalità tastiera alternativa: **Invio su un file** nel Finder apre la ruota formati; frecce per scegliere, Invio applica, Esc annulla; Command/Control cambiano ruota.
- Selezioni multiple: alcuni strumenti spariscono (solo quelli "multi" restano) e compaiono strumenti solo-multipli: **Create PDF, Merge PDF, Join Videos, Create Collage**.
- Se non ci sono strumenti per quel formato: messaggio "No tools for this format. Tap Shift to convert or Control for file actions."
- I tasti sono personalizzabili nelle Impostazioni.
- Esiste una "conversion allowance" (prova gratuita a numero di conversioni); le azioni file non la consumano.

### Geometria della ruota (dal codice, valori in px CSS)
- raggio interno ≈ 48.6, raggio esterno ≈ 119.5, spazio tra petali 4, angoli arrotondati ≈ 20, etichetta al 56% tra raggio interno ed esterno.
- Il primo petalo parte in alto (90°) e si procede in senso orario; con 3 voci si parte da sinistra (180°).
- Hit-test: distanza dal centro dentro l'anello + angolo → indice del petalo, escludendo lo spazio tra i petali.
- Stile: petali grigio chiaro con rilievo, sfondo ad anello semitrasparente, testo maiuscolo (MP3, FLAC…), effetto "vetro" macOS.
  Riferimento: `riferimenti/screenshot/hero.png`.

### Nomi dei file prodotti
- Conversione: `nome.estensione`; se esiste già → `nome 2.estensione`, `nome 3…`. (`gz` diventa `.tar.gz`.)
- Strumenti: `nome Suffisso.ext` → es. `Foto Compressed.jpg`, `Clip Trimmed.mp4`, `Audio Bleeped.wav`.
  Strumenti che producono cartelle: Split Video → "Clips", Split PDF → "Pages", Extract Archive → "Extracted".
  Comprimi un WAV → diventa FLAC. Tabella completa in `specifiche/matrice-formati.json`.

### Numeri dichiarati (verificati sul codice)
- **275 conversioni**: 45 formati in ingresso, matrice estratta e verificata → totale esatto 275. File: `specifiche/matrice-formati.json`.
- **26 strumenti** (22 con finestra + Split PDF, Extract Archive, Create PDF, Remove Audio/Mute che sono "istantanei").
- **6 azioni**.

### Formati

| Categoria | Formati | Note |
|---|---|---|
| Immagini | JPG PNG WebP HEIC TIFF AVIF BMP | + export PDF; SVG solo in ingresso |
| Audio | MP3 M4A WAV FLAC OGG Opus AIFF WMA | tutti ↔ tutti |
| Video | MP4 MOV MKV WebM AVI WMV GIF | + export MP3; GIF ↔ video |
| PDF | → DOCX PAGES PPTX XLSX JPG PNG EPUB TXT MD | tutte le pagine, immagini a 300 DPI |
| Documenti | DOCX PAGES MD TXT EPUB | RTF/RTFD/text clipping solo input; export HTML, PNG, JPG |
| Slide | PPT/PPTX → PDF JPG PNG | PPT solo input; PDF → PPTX |
| Fogli | XLSX ODS CSV TSV | + export PDF; XLS solo input |
| Sottotitoli | SRT ↔ VTT | + export TXT |
| Archivi | ZIP TAR GZIP | RAR solo input |

### Strumenti (con finestra di dialogo)

Ogni strumento apre una **piccola finestra in stile macOS** (titolo al centro, X tonda a sinistra, controlli, pulsante azione in basso a destra).
Esempi in `riferimenti/screenshot/` (compress, trimVideo, editImage, organizePDF, removeMetadata).

| Gruppo | Strumento | Cosa fa |
|---|---|---|
| Qualsiasi | Compress | Preset Balanced/Strong, ridimensiona immagini, target dimensione/percentuale |
| Qualsiasi | Edit metadata | Vedi/modifica/rimuovi metadati (EXIF, GPS, camera, autore, tag audio) |
| Immagini | Edit photos | Luce, colore, dettaglio, dehaze, clarity, grana, riduzione rumore, anteprima live |
| Immagini | Annotate | Frecce, testo, forme, fumetti, etichette numerate, lente, evidenziatore |
| Immagini | Add a background | Tela nuova, sfondo immagine/colore, sfocatura, angoli arrotondati, ombra |
| Immagini | Crop | Pixel esatti, rapporti preset/custom |
| Immagini | Redact | Copri con colore o blur, **rileva volti e testo in locale** |
| Immagini (multi) | Collage / Create PDF | Griglia, riga, colonna, featured; dimensioni, spaziatura, sfondo |
| Video | Trim | Frame per frame, timecode inizio/fine, filmstrip con maniglie |
| Video | Crop | Dimensioni esatte, audio conservato |
| Video | Speed | Più lento/veloce, pitch audio conservato |
| Video (multi) | Join | MP4/MOV/MKV misti, il primo clip fa da tela → MP4 |
| Video | Snapshots | Fotogrammi esatti → PNG a piena risoluzione |
| Video | Split | Punti custom o parti uguali → cartella |
| Video | Redact | Aree con intervallo di tempo, colore o blur |
| Video | Remove audio | Istantaneo |
| Audio | Normalize | Loudness range, true peak, confronto livelli |
| Audio | Visualizer | Audio → MP4 con onda animata o immagine fissa; orizzontale/verticale/quadrato |
| Audio | Trim | Forma d'onda, rimuove silenzio iniziale/finale, tempi esatti |
| Audio | Channels | Mono/stereo, volume L/R separato, ascolto canale singolo |
| Audio | Bleep | Sostituisce parti con un bip, confronto originale/bippato |
| PDF | Merge (multi) | Ordine selezione, riordinabile |
| PDF | Organize | Riordina, ruota, duplica, elimina pagine |
| PDF | Split | Pagine → cartella (istantaneo) |
| Archivi | Extract | → cartella (istantaneo) |

### Azioni (ruota Control)
- **AirDrop** – condivisione macOS · **Float** – mensola fluttuante agganciabile a un bordo dello schermo da cui ritrascinare i file in altre app
- **Copy** – copia i file negli appunti (incollabili nel Finder) · **Move** – scegli cartella e sposta gli originali
- **Copy Path** – percorsi completi, uno per riga · **Terminal** – apre la cartella (o quella che contiene il file) in Terminal/iTerm2

---

## 2. Come è fatto (ricostruzione tecnica dell'originale)

App macOS nativa (Swift/AppKit, solo Mac App Store, sandbox: macOS chiede il permesso di scrivere nella cartella e Tangerine
lo ricorda con un *security-scoped bookmark*). Meccanismo probabile:
1. **Rileva il trascinamento in corso** a livello di sistema (monitor globale degli eventi mouse + pasteboard di drag).
2. **Rileva il tasto** (monitor globale `flagsChanged`).
3. **Mostra un pannello trasparente sempre in primo piano** sotto il puntatore, registrato come **destinazione di drop**: il drag di sistema
   "entra" nel pannello, che disegna la ruota e fa hit-test sui petali.
4. Al drop legge i percorsi dei file, sceglie il motore e scrive la copia accanto all'originale.
5. Motori locali: framework Apple (ImageIO, AVFoundation, PDFKit, Vision per volti/testo) + probabilmente FFmpeg e convertitori documento integrati.

---

## 3. Come replicarlo su Windows — architettura proposta

### Il meccanismo chiave (fattibile su Windows)
Il drag&drop di Esplora file è **OLE drag & drop**: durante il trascinamento il sistema controlla ad ogni movimento quale finestra c'è
sotto il puntatore. Quindi se **una nostra finestra trasparente topmost compare sotto il cursore a metà trascinamento**, riceve
`DragEnter/DragOver/Drop` come qualsiasi destinazione. Piano:

1. **Hook globale mouse** (`WH_MOUSE_LL`): sappiamo quando il tasto sinistro è premuto e il mouse si muove = probabile drag.
2. **Hook globale tastiera** (`WH_KEYBOARD_LL`): riceve i tasti anche durante il drag. Tocco singolo del modificatore → apre la ruota.
   Il tasto può essere "assorbito" dall'hook così Esplora non cambia effetto (Shift=sposta, Ctrl=copia, Alt=collegamento).
3. **Overlay ruota**: finestra WPF senza bordi, trasparente, topmost, `AllowDrop=true`, centrata sul cursore, disegna i petali.
   Riceve il formato `FileDrop` (CF_HDROP) → elenco percorsi. Hit-test identico a quello del sito (angolo + raggio).
4. **Conferma che è davvero un drag di file**: al primo `DragEnter` sull'overlay leggiamo i dati; se non sono file → si chiude.
5. Fuori dai petali l'overlay si fa "trasparente al drop" (si nasconde / `WS_EX_TRANSPARENT`) così il drop normale prosegue.

### Mappatura tasti Windows (configurabile)
| Mac | Windows (default) | Ruota |
|---|---|---|
| Shift | **Shift** | Conversioni |
| Command | **Ctrl** | Strumenti |
| Control | **Alt** | Azioni |

Alternativa da tastiera (al posto di "Invio sul file", che su Windows apre il file): **scorciatoia globale** (es. `Ctrl+Alt+Spazio`)
che legge la selezione della finestra di Esplora attiva via COM `Shell.Application → ShellWindows → SelectedItems` e apre la ruota.
Bonus Windows: voce nel **menu contestuale** "Tangerine ▸ Converti in…" (IExplorerCommand, menu di Win11).

### Stack consigliato
- **.NET 8 + WPF** (C#): migliore supporto per finestre trasparenti per-pixel come destinazione di drop, hook Win32, tray icon.
  Look Windows 11 (Mica/Acrylic, Fluent) con la libreria **WPF-UI**. App da **tray** (area di notifica), avvio automatico.
  (Scartato Tauri/WebView2: la WebView intercetta i drop e le finestre trasparenti come drop target OLE sono problematiche.)
- **Motori esterni inclusi nella cartella dell'app** (eseguiti come processi, tutto offline):

| Area | Motore Windows | Equivalente Mac |
|---|---|---|
| Immagini, HEIC/AVIF, SVG, metadati | **Magick.NET** (ImageMagick) o NetVips; **ExifTool** per i metadati | ImageIO |
| Audio, video, GIF, sottotitoli | **FFmpeg** (loudnorm, atempo, crop, concat, segment, showwaves, boxblur…) | AVFoundation |
| PDF render/merge/split/organize | **PDFium** (render a 300 DPI) + **QPDF** o PdfSharp | PDFKit |
| PDF → testo/MD | PdfPig | PDFKit |
| PDF → DOCX/PPTX/XLSX | **pdf2docx** (Python embedded) / LibreOffice | ? |
| Documenti, slide, fogli | **LibreOffice headless** (`soffice --convert-to`, scaricabile a parte, ~300 MB) | — |
| DOCX/MD/HTML/EPUB/TXT | **Pandoc** | — |
| Archivi (zip/tar/gz/rar/7z) | **7-Zip** (7za / SharpCompress) | — |
| Rileva volti e testo (Redact) | **Windows.Media.FaceAnalysis** + **Windows.Media.Ocr** (WinRT, offline, già in Windows) | Vision |

- **Formato Pages** (Apple iWork): non producibile su Windows → sostituito da **ODT** in uscita; in ingresso solo l'anteprima interna.
- **Azioni Windows**: AirDrop → **Condivisione nelle vicinanze / pannello Condividi** (`DataTransferManager`); Float → mensola nostra;
  Copy → appunti CF_HDROP; Move → selettore cartella; Copy Path → testo; Terminal → `wt -d <cartella>` (Windows Terminal) o PowerShell.

### Struttura del progetto (reale, dalla fase 2)
Un solo progetto WPF (.NET 10) diviso in cartelle; più progetti separati non servono a questa scala.
```
Tangerine for Windows/
  progress.md                 ← questo file
  Avvia Tangerine.cmd         ← avvia l'app (compila se serve)
  Avvia prova.cmd             ← vecchia prova della fase 1 (riferimento)
  specifiche/matrice-formati.json   ← conversioni + strumenti per formato (estratti dall'originale)
  riferimenti/                ← screenshot e JS della demo originale (solo studio)
  collaudo/                   ← anteprime ed esiti del collaudo fuori schermo (fase2/ = app attuale)
  tools/make-icon.py          ← genera le icone (app, area di notifica, pausa)
  src/
    Tangerine.Spike/          ← prova della fase 1 (non più sviluppata)
    Tangerine.App/
      App.xaml(.cs)           ← avvio, istanza unica, --selftest
      AppController.cs        ← regista: hook, ruota, esecuzione, avvisi, area di notifica, pausa
      Core/                   ← Catalog, Settings (+ SettingsStore), Shortcut, Logger, Autostart
      Input/                  ← GlobalHooks, ExplorerSelection, Native (Win32)
      Wheel/                  ← WheelWindow, WheelGeometry, WheelTheme, WheelSound
      Engines/Executor.cs     ← conversioni e azioni (dalla fase 3: adattatori FFmpeg, Magick, …)
      UI/                     ← Impostazioni, Attività, Guida, Avviso, Fumetto
      Assets/                 ← icone
      SelfTest.cs             ← collaudo fuori schermo
  engines/                    ← (fase 3) binari esterni: ffmpeg.exe, 7za.exe, …
```

### Rischi da verificare per primi
1. **Overlay come drop target a metà drag** dentro Esplora file, desktop, browser (spike n.1, è il cuore dell'app).
2. Assorbire il modificatore senza effetti collaterali (Alt che apre menu, Shift che trasforma la copia in spostamento).
3. Drag da app con file "virtuali" (Outlook, browser) → formato `FileGroupDescriptor`, da gestire più avanti.
4. DPI/multi-monitor: posizionare la ruota correttamente con scale diverse (Per-Monitor V2).
5. Licenze: FFmpeg build LGPL, Ghostscript è AGPL (evitarlo), LibreOffice MPL ok.

---

## 4. Roadmap

- [x] **Fase 0 – Analisi** del sito, estrazione matrice formati e catalogo strumenti, screenshot di riferimento.
- [x] **Fase 1 – Spike drag**: `src/Tangerine.Spike`. Provata a mano il 18/10: la ruota riceve il drop da Esplora ~15 ms dopo l'apertura.
- [x] **Fase 2 – App e ruota** (19/10): ruota definitiva chiaro/scuro con icone e animazioni, tocco al rilascio, modalità tastiera
  (Ctrl+Maiusc+Spazio in Esplora), suono, area di notifica + pannello Attività, Impostazioni, guida al primo avvio, avvisi, pausa,
  casi limite (cartelle, formati sconosciuti, app amministratore, cartelle protette, monitor multipli). Dettagli in §7.
- [x] **Fasi 3–6 – Tutto il catalogo** (19/10): **275/275 conversioni** collaudate su file veri, **26 strumenti** (22 con finestra
  + 4 istantanei) e le azioni **Condividi** e **Vassoio**. Motori, coda dei lavori con avanzamento e annullamento. Dettagli in §8.
- [x] **Fase 7 – Installer e integrazione** (19/10): installer Inno Setup per il solo utente con app autonoma e motori inclusi,
  "Apri con Tangerine" nel menu del tasto destro e in "Invia a", pagine Impostazioni "Voci della ruota" e "Motori". Dettagli in §9.

### Prerequisiti sul PC (al 19/10/2026)
- Installati: **SDK .NET 10.0.402** e **SDK .NET 8.0.426** (via winget), Node, Rust/cargo, 7-Zip, Python (`py`, con Pillow).
- L'app usa .NET 10 (supporto lungo fino al 2028; .NET 8 esce dal supporto a novembre 2026). Pacchetti: WPF-UI 4.3.0, H.NotifyIcon.Wpf 2.4.1.
- Mancano FFmpeg, Pandoc, LibreOffice (verranno inclusi/scaricati nella cartella `engines/` dalla fase 3).

---

## 6. La prova del trascinamento (`src/Tangerine.Spike`)

**Avvio:** doppio clic su `Avvia prova.cmd` (oppure `dotnet build -c Release` in `src/Tangerine.Spike`).
Si apre una finestra con istruzioni, stato in tempo reale e log. Il log è anche su file:
`%LOCALAPPDATA%\TangerineForWindows\spike-log.txt` (da leggere per diagnosticare le prove).

**Come si prova:** trascina un file da Esplora file → senza lasciarlo tocca Shift / Ctrl / Alt → la ruota appare
sotto il cursore → porta il file su un petalo → rilascia. Toccando un altro tasto cambi ruota. Esc chiude.

**Cosa funziona davvero nella prova**
- Conversioni immagine (JPG/PNG/BMP/TIFF/WebP/HEIC in ingresso se Windows ha i codec) → **JPG, PNG, BMP, TIFF** con il motore WIC
  integrato in Windows; PNG trasparente → JPG appiattito su bianco; nomi `nome.ext`, `nome 2.ext`… accanto all'originale.
- Azioni **Copia** (file negli appunti, si incollano in Esplora), **Percorso**, **Sposta** (scegli cartella), **Terminale** (Windows Terminal, o PowerShell).
- Tutte le altre voci rispondono "non ancora implementato (fase N)". Ogni esito compare in un avviso in basso a destra.

**File del progetto**
| File | Ruolo |
|---|---|
| `GlobalHooks.cs` | Hook `WH_MOUSE_LL`/`WH_KEYBOARD_LL`: capisce il trascinamento (soglia di drag di sistema) e il tocco del modificatore. Il tasto non viene assorbito. |
| `WheelWindow.xaml(.cs)` | Finestra trasparente topmost, senza focus (`WS_EX_NOACTIVATE`), destinazione del drop. Disco quasi opaco = zona che cattura il drop; fuori dal disco i pixel trasparenti lasciano passare il drop sotto. Usa `IDropTargetHelper` della shell per mantenere l'immagine fantasma del file. Il lavoro parte *dopo* il drop (un dialogo dentro il drop bloccherebbe Esplora). Effetto sempre Copy, mai Move. |
| `WheelGeometry.cs` | Petali, etichette e hit-test portati 1:1 dal codice del sito. |
| `Catalog.cs` | Legge `specifiche/matrice-formati.json` (incorporato), Pages→ODT, filtri per selezione multipla, etichette italiane. |
| `Executor.cs` | Conversioni WIC e azioni. |
| `SelfTest.cs` | `TangerineSpike.exe --selftest <cartella>`: collaudo fuori schermo (catalogo 275, hit-test, conversioni reali, anteprime PNG della ruota). |

**Collaudo fuori schermo (18/10/2026): 21/21 OK** — risultati e anteprime della ruota in `collaudo/`.

**Da verificare con la prova manuale** (cose che solo un trascinamento vero può dimostrare)
1. La ruota riceve il drop da Esplora file (e dal Desktop) a metà trascinamento.
2. L'immagine fantasma del file resta visibile sopra la ruota.
3. Shift/Ctrl/Alt durante il drag non creano effetti collaterali in Esplora.
4. Posizione corretta su monitor con scala diversa (125%/150%).
5. Drag da app eseguite come amministratore: Windows blocca il drop verso app non elevate (UIPI) — limite noto.

---

## 7. L'app (fase 2, `src/Tangerine.App`)

**Avvio:** `Avvia Tangerine.cmd`. Al primo avvio parte la guida; poi l'app vive nell'area di notifica.
Log: `%LOCALAPPDATA%\TangerineForWindows\tangerine-log.txt`. Impostazioni: `%APPDATA%\TangerineForWindows\settings.json`.

**Collaudo:** `Tangerine.exe --selftest <cartella>` scrive gli esiti in `selftest.txt` e le anteprime PNG (chiaro/scuro) di ruote, avvisi,
Attività, Impostazioni e guida. Non tocca lo schermo, gli hook né le impostazioni salvate. Ultimo esito: **35/35 OK**, in `collaudo/fase2/`.

### Design: chi ha deciso cosa
- **UX Architect** (skill ui-ux-pro-max): interazione, tempi, scorciatoia, impostazioni, menu, guida, casi limite.
- **UI Designer** (skill ui-ux-pro-max, glifi verificati sulla cmap di SegoeIcons.ttf, contrasti WCAG): palette chiaro/scuro, icone, animazioni, accento, icona dell'app.
- **UI Finish-Gate Reviewer** (skill impeccable, modalità critique): revisione finale sulle anteprime, verdetto "pronta con ritocchi";
  12 correzioni tutte applicate. Le principali: voci non ancora pronte **attenuate** con "In arrivo" nel mozzo (rilasciarci sopra
  non fa niente e un fumetto lo spiega), pulsante di chiusura dell'avviso riparato, errori con un'azione utile ("Apri Microsoft Store"
  per HEIC/AVIF), "premi" al posto di "tocca", "Vassoio" al posto di "Mensola", "Cattura" al posto di "Fotogrammi",
  ripristino delle impostazioni con conferma, guida più leggibile.
- Conflitti risolti: scorciatoia **Ctrl+Maiusc+Spazio** (non Ctrl+Alt+Spazio: Ctrl+Alt = AltGr sulla tastiera italiana);
  clic sinistro sull'icona = pannello Attività; un rilascio sul mozzo o tra i petali **annulla** invece di fare il drop normale,
  perché il mozzo è visibile e quindi non può essere trasparente al drop.

### Comportamento
- **Apertura durante il trascinamento:** la ruota si apre **appena premi** Maiusc/Ctrl/Alt (da solo), al primo colpo, e resta
  aperta fino al rilascio del file. (Nella prima versione della fase 2 si apriva al *rilascio* del tasto entro 350 ms, come
  proponeva la specifica UX: all'uso reale costringeva a premere due volte. Scartato il 19/10 su richiesta dell'utente.)
- **Cambio ruota da tastiera:** con la ruota aperta da Ctrl+Maiusc+Spazio si cambia ruota con un *tocco* (premi e rilascia
  entro 350 ms, regolabile), così Maiusc+Tab o un Ctrl tenuto premuto non cambiano ruota per sbaglio.
  Due modificatori insieme o Alt destro (AltGr) non fanno niente.
- **Tasti delle ruote** modificabili (Maiusc, Ctrl, Alt, Maiusc destro, Ctrl destro, disattivata); se un tasto è già usato le ruote se lo scambiano.
- **Modalità tastiera:** Ctrl+Maiusc+Spazio con il focus sull'elenco file di Esplora o del Desktop (non in barra indirizzi, ricerca o rinomina).
  Legge la selezione via COM (scheda attiva di Windows 11; Desktop col metodo di Raymond Chen) e apre la ruota sull'elemento con il focus
  (UI Automation). Frecce/rotellina = petalo, lettera = salta, Invio/Spazio/clic = applica, Tab/Maiusc+Tab = ruota, Esc o clic fuori = chiude.
  Alt usato per cambiare ruota viene "mascherato" (tasto fittizio 0xE8) per non aprire i menu di Esplora.
- **Ruota:** si centra sul cursore ma resta tutta nell'area di lavoro del monitor (8 px di margine). Temi chiaro/scuro (segue Windows),
  dimensioni Piccola/Normale/Grande (1.0/1.1/1.25), animazioni ridotte se Windows le riduce. Clic sonoro a ogni cambio di petalo
  (sintetizzato in memoria, volume 40%, al massimo uno ogni 40 ms).
- **Casi limite:** cartella nella selezione → "Conversioni solo per i file"; formato sconosciuto → anello tratteggiato;
  più formati → solo le destinazioni in comune; app avviata come amministratore → la ruota non si apre (fumetto una volta per sessione);
  cartella non scrivibile → `Download\Tangerine`; giochi e presentazioni a schermo intero → sospesa; app escluse dall'utente.
- **Avviso a fine lavoro:** miniatura, "Foto.png creato", cartella, Apri / Mostra nella cartella; 4 s, si ferma col mouse sopra;
  gli errori restano finché non li chiudi. Compare sul monitor del drop.
- **Area di notifica:** clic sinistro = pannello Attività (stato, pausa, ultimi 5 risultati); clic destro = menu
  (stato, Attività recenti, Pausa 15 min / 1 ora / fino al riavvio, Come si usa, Impostazioni, Esci). Icona grigia in pausa.
- **Istanza unica:** riaprire l'app mostra le Impostazioni di quella già aperta. Avvio con Windows via `HKCU\…\Run` (`--tray`),
  scritto nel registro solo dopo la guida (dove si vede la casella). Oggi punta all'eseguibile in `bin\Release`: con l'installer
  (fase 7) punterà alla cartella installata.
- **Voci disponibili oggi:** conversioni immagine → JPG/PNG/BMP/TIFF; azioni Copia, Percorso, Sposta, Terminale.
  Tutto il resto è visibile ma attenuato ("In arrivo"): `Executor.IsAvailable` decide, e si allargherà fase dopo fase.

### Rimandato
- Suggerimento "Tocca Maiusc per convertire" durante i primi trascinamenti (serve riconoscere un drag di file prima del drop).
- Pagine Impostazioni "Strumenti e azioni" (mostra/nascondi voci) e "Motori" (fase 3).
- Avanzamento e raggruppamento dei lavori lunghi (arriva con FFmpeg nella fase 3). File solo online di OneDrive.

---

## 8. Motori, conversioni e strumenti (fasi 3–6)

### Motori (tutti locali)
| Motore | Dove | Per cosa |
|---|---|---|
| ImageMagick (Magick.NET 15, incluso nell'app) | NuGet | immagini (legge anche HEIC, AVIF, SVG; scrive tutto tranne HEIC) |
| FFmpeg 9 | winget `Gyan.FFmpeg` | audio, video, GIF, strumenti audio/video, forme d'onda e fotogrammi |
| Pandoc | winget `JohnMacFarlane.Pandoc` | Markdown, HTML, EPUB, testo |
| LibreOffice 26.8 | winget `TheDocumentFoundation.LibreOffice` (chiede UAC) | Word/ODT/RTF → PDF, fogli, presentazioni |
| Ghostscript 10.08 | installatore ufficiale Artifex (firma verificata, chiede UAC) | compressione PDF |
| Python 3.14 + pdf2docx, pdfplumber, openpyxl, python-pptx, pillow-heif | `engines/pyenv` (fuori da git) | PDF → Word/Excel/PowerPoint, scrittura HEIC, ritagli del Mac |
| PDFium (PDFtoImage), PDFsharp 6.5, PdfPig, SharpCompress, NAudio | NuGet | pagine → immagini, unire/dividere/riordinare PDF, testo dai PDF, archivi, ascolto |

- `EngineLocator` cerca nell'ordine: variabile `TANGERINE_ENGINES`, cartella `engines` (deve contenere davvero un motore: la cartella
  del codice `Engines` risponde allo stesso nome su Windows), percorsi noti (winget, Program Files), PATH. **Python solo dall'ambiente
  dei motori** (nel PATH c'era l'ambiente di spotdl, senza le librerie giuste).
- **Licenze**: PDFsharp 6.5 e Ghostscript sono **AGPL-3.0**, FFmpeg e Pandoc GPL: vanno bene per uso personale; per distribuire
  l'app a pagamento servono licenze commerciali o motori alternativi. PDFsharp richiede la dichiarazione della licenza all'avvio
  (`PdfSharpLicense.SetAgplLicense()` in `App.OnStartup`), altrimenti blocca ogni PDF.
- Sul PC, in **Impostazioni › Info › Motori di conversione**, si vede quali motori ci sono e dove.

### Architettura
- `Engines/Converter.cs` smista ognuna delle 275 conversioni (immagini, audio/video/GIF, PDF, slide, fogli, documenti, sottotitoli,
  archivi; Pages → anteprima interna, RTFD → TXT.rtf, ritagli → testo). Lavora in una cartella temporanea (`Workspace`) e sposta il
  risultato con `Output` ("nome.ext", "nome 2.ext"; più pagine → cartella "nome PNG" con "nome 1.png"…).
- `Engines/Jobs.cs` (`JobManager`) esegue in background con avanzamento e annullamento; oltre 1 s compare il pannello dei lavori
  (`UI/JobsWindow`). `ConversionSupport.IsReady` e `ToolRegistry.IsAvailable` decidono quali petali sono accesi.
- **Strumenti**: interfaccia `ITool` (`Tools/ToolContracts.cs`): `PrepareAsync` apre la finestra e restituisce un `ToolJob` che gira in
  background. Il `ToolRegistry` trova le classi da solo. Finestra base comune `UI/Tools/ToolWindow.cs` + mattoncini `ToolUi`.
- Gruppi (ognuno con la sua classe `...ToolsSelfTest` chiamata dal collaudo): `Tools/Immagini` (editImage, annotateImage, frameImage,
  cropImage, redactImage con volti/testo via Windows, createCollage), `Tools/Video` (trim, crop, velocità, unisci, fotogrammi, dividi,
  oscura; lettore a fotogrammi esatti), `Tools/Audio` (normalizza in due passaggi EBU R128, visualizzatore MP4, taglia, canali, bip),
  `Tools/Generali` (Comprimi per immagini/audio/video/PDF con dimensione obiettivo, Metadati, Unisci PDF, Organizza PDF),
  `Tools/Azioni` (Condividi = pannello di Windows 11; Vassoio = mensola fluttuante agganciabile ai bordi), `Tools/InstantTools.cs`
  (Rimuovi audio, Dividi PDF, Estrai archivio, Crea PDF).

### Collaudi
- `Tangerine.exe --selftest <dir>`: logica, tutte le voci della ruota pronte, strumenti su file veri, anteprime PNG di ruote e finestre
  in chiaro e scuro. Ultimo esito: **321 controlli OK**.
- `Tangerine.exe --convtest <dir> [formati]`: genera un file di prova per ognuno dei 45 formati ed esegue **tutte** le conversioni
  (RAR con `TANGERINE_RAR_SAMPLE`). Ultimo esito: **275 OK, 0 falliti**. Il controllo automatico verifica esistenza, dimensione ed
  estensione; i casi delicati sono stati guardati anche a occhio (Word/slide → immagini, PDF → Excel).
- Anteprime delle finestre strumento: `collaudo/fase3-strumenti/`.

### Come è stato costruito
- Motori, smistamento, coda dei lavori, finestra base, strumenti istantanei: coordinatore.
- 5 agenti in parallelo, ognuno in un git worktree e ramo suo (`strumenti-immagini/-video/-audio/-generali/-azioni`), con una scheda
  comune di regole e API; ogni gruppo con collaudo e anteprime proprie, poi unito su master.
- Revisioni: accessibilità del Vassoio (Accessibility Auditor), critica visiva del Vassoio (impeccable), revisione finale di tutte le
  finestre (UI Finish-Gate Reviewer).

### Da provare a mano (non verificabile fuori schermo)
- Pannello Condividi vero, trascinamento dal Vassoio verso altre app, linguetta del Vassoio sul bordo dello schermo.
- Riproduzione audio/video nelle finestre, rilevamento volti su foto vere.

### Limiti noti
- Pages moderni: su Windows si legge solo l'anteprima della prima pagina (i vecchi con Preview.pdf vanno completi).
- Magick.NET Q8: le immagini a 16 bit escono a 8 bit. Nei PDF l'obiettivo di dimensione della compressione è indicativo.
- Invio non attiva il pulsante principale delle finestre strumento (scelta voluta: in alcune finestre Invio ha altri compiti).

---

## 9. Installer e integrazione con Esplora (fase 7)

### Integrazione con Esplora file
- `Core/ShellIntegration.cs`: voce **"Apri con Tangerine"** per file e cartelle (`HKCU\Software\Classes\*\shell\Tangerine`
  e `Directory\shell\Tangerine`) e collegamento **"Tangerine" in "Invia a"**. Solo ramo utente, niente amministratore.
  Su Windows 11 la voce sta in "Mostra altre opzioni": il menu compatto accetta solo app con identità di pacchetto (MSIX).
- Comando: `Tangerine.exe --open <file…>`. Se l'app è già aperta i percorsi le arrivano dal **canale tra istanze**
  (`Core/InstancePipe.cs`, named pipe); Esplora lancia un processo per file, l'app li raccoglie per 350 ms e apre **una** ruota
  accanto al cursore (modalità tastiera: mouse o frecce/Invio).
- Impostazione "Apri con Tangerine in Esplora file" (Generale), attiva di serie, applicata dopo la guida al primo avvio.
- `--register-shell` / `--unregister-shell` per l'installatore (il secondo toglie anche l'avvio automatico).

### Nuove pagine delle Impostazioni
- **Voci della ruota**: mostra/nascondi ogni strumento, azione e formato (`AppSettings.HiddenItems`, formati come "conv:png").
- **Motori**: stato di ogni motore con percorso, licenza e a cosa serve; **"Installa"** via winget per FFmpeg, Pandoc e LibreOffice
  (UAC per LibreOffice), "Scarica…" per Ghostscript (non è in winget).

### Installer
- `tools/build-installer.ps1` → `dist/Tangerine-<versione>-Setup.exe` (cartella `dist/` fuori da git).
  1. `dotnet publish` **autonomo** win-x64 (.NET incluso).
  2. Motori inclusi in `engines/`: FFmpeg + FFprobe (winget Gyan.FFmpeg), Pandoc, **Python portatile** ufficiale (embeddable di
     python.org, firma PSF verificata) con pdf2docx, pdfplumber, openpyxl, python-pptx, pillow-heif installati con il pip dell'ambiente
     di sviluppo (stessa versione 3.14.6) e `._pth` con `Lib\site-packages` + `import site`.
  3. Prova dei motori, poi ISCC (Inno Setup 6 installato per l'utente con winget `JRSoftware.InnoSetup --scope user`).
- `tools/installer/Tangerine.iss`: installazione in `%LOCALAPPDATA%\Programs\Tangerine`, **senza amministratore**, in italiano;
  opzioni: integrazione con Esplora, avvio con Windows, icona sul desktop. Disinstallazione pulita (menu, Invia a, avvio automatico).
- LibreOffice e Ghostscript **non** sono inclusi (centinaia di MB e installazione di sistema): li propone la pagina Motori.
- Versione dell'app: **1.0.0**.

---

## 5. Diario

### 18/10/2026
- Analizzato tangerineformac.com: home, /tools, /press, /privacy e i bundle JS della demo interattiva.
- Estratta dal codice la logica delle ruote (tasti, filtri per selezione multipla, naming dei file, geometria e hit-test).
- Verificato il conteggio: 45 formati in ingresso → **275 conversioni** esatte. Salvato in `specifiche/matrice-formati.json`.
- Salvati screenshot di riferimento (ruota + finestre strumenti) e video demo in `riferimenti/`.
- Definita architettura Windows (WPF + hook globali + overlay drop target + motori esterni) e roadmap.
- Installato SDK .NET 8.0.426 con winget.
- Costruita la prova `src/Tangerine.Spike` (compila con 0 errori e 0 avvisi). Collaudo fuori schermo 21/21 OK,
  anteprime della ruota in `collaudo/`. Avviata sul PC: hook globali attivi. In attesa della prova manuale del trascinamento.

### 19/10/2026 — fase 2
- Letto il log delle prove dell'utente: drop da Esplora riuscito (ruota pronta ~15 ms dopo l'apertura), conversioni PNG/JPG/TIFF ok.
- Specifiche di design in parallelo da UX Architect e UI Designer; sintesi e conflitti risolti (vedi §7).
- Installato SDK .NET 10.0.402; creato `src/Tangerine.App` con WPF-UI e H.NotifyIcon.
- Icona originale (anello con mozzo + foglia) generata da `tools/make-icon.py`, anche in versione grigia per la pausa.
- Il collaudo fuori schermo ha trovato un crash reale (doppia chiusura del pannello Attività alla disattivazione): corretto.
- Ritocchi dalle anteprime: accento con tonalità esplicite (nel tema scuro la libreria lo schiariva a pesca), navigazione delle
  Impostazioni stile Windows 11, cartella al posto del percorso negli avvisi, mozzo senza ripetizioni.
- Trovato rileggendo il codice: la ripetizione automatica dello Spazio della scorciatoia avrebbe applicato subito il primo petalo. Corretto.
- Revisione finale (UI Finish-Gate Reviewer): 12 correzioni applicate. Collaudo finale 35/35 OK, anteprime in `collaudo/fase2/`.
- Avviata l'app sul PC: in attesa delle prove dell'utente (guida al primo avvio, trascinamento, Ctrl+Maiusc+Spazio, Impostazioni).
- Prove dell'utente sull'app vera: conversioni ok, ma (1) serviva premere due volte il tasto e (2) dietro la ruota compariva un
  quadrato scuro. Cause: (1) apertura al rilascio entro 350 ms → ora si apre alla pressione; (2) WPF rende "finestra principale"
  la prima finestra creata (la ruota) e WPF-UI, riapplicando il tema alla chiusura della guida, le metteva lo sfondo Mica.
  Verificato nel collaudo leggendo l'attributo DWM (Mica = 2 → dopo la correzione 1 = nessuno). Correzione: la ruota non è più
  la finestra principale, e lo sfondo di sistema viene tolto dalle finestre trasparenti a ogni cambio di tema e a ogni apertura.
  Collaudo 37/37 OK.

### 19/10/2026 — fasi 3–6 (tutto il catalogo)
- Installati FFmpeg, Pandoc, LibreOffice (UAC confermato dall'utente), Ghostscript (installatore ufficiale, firma verificata);
  ambiente Python dei motori con pdf2docx, pdfplumber, openpyxl, python-pptx, pillow-heif.
- Scritti motori e smistamento delle 275 conversioni, coda dei lavori, finestra base degli strumenti, strumenti istantanei.
- Errore mio grave trovato e corretto: il `.gitignore` escludeva `engines/` e su Windows anche la cartella del codice `Engines/`:
  il motore non era mai entrato in git e gli agenti (nati da git) non potevano compilare. Ora `/engines/`.
- Collaudo completo delle conversioni: emersi e corretti RTFD (cartella) e ritagli del Mac mai offerti, Pages → PDF, GIF → WebM,
  PDF → Excel (colonne e pallini). Risultato 275/275.
- Uniti i 5 rami degli agenti; dichiarata la licenza PDFsharp all'avvio (bloccava anche Dividi PDF, che il collaudo non copriva:
  aggiunto il collaudo degli strumenti istantanei). La ruota ora resta invisibile se il trascinamento non contiene file.
- Revisione grafica di tutte le finestre (UI Finish-Gate Reviewer): 15 punti. Fatti i comuni (colonna etichette 120, piede, colore
  unico dei tondini) e, dopo la pausa, quelli per gruppo dai 4 agenti che avevano scritto le finestre. Tutto unito su master.
- Collaudi finali: 322 OK e 275/275. App riavviata con la versione nuova per la prova dell'utente.

### 19/10/2026 — fase 7 (installer e integrazione)
- "Apri con Tangerine": menu del tasto destro (file e cartelle) e "Invia a", canale tra istanze (named pipe) per passare i file
  all'app già aperta; collaudo del canale (anche con spazi e accenti).
- Impostazioni: nuove pagine "Voci della ruota" (mostra/nascondi) e "Motori" (stato, licenze, Installa via winget).
- Installer Inno Setup per il solo utente: app autonoma .NET + FFmpeg + Pandoc + Python portatile (firma PSF verificata).
  Problemi trovati e risolti con i collaudi d'installazione: simboli di debug da 87 MB e traduzioni inutili inclusi; percorso
  troppo lungo per i test delle librerie Python (tolti test e cache); cache di Python rimaste dopo la disinstallazione.
- Collaudo dall'app installata (motori inclusi): 322 OK, 47/47 conversioni del campione. Disinstallazione: nessun resto.
- Installato sul PC dell'utente al posto della versione di sviluppo (impostazioni conservate). Versione 1.0.0.

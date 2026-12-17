<p align="center">
  <img src="docs/logo.png" width="160" alt="Logo de Clipo">
</p>

<h1 align="center">Clipo</h1>

<p align="center">
  <b>Un gestor del porta-retalls per a macOS: lleuger, privat i pensat per al teclat.</b><br>
  <sub>A lightweight, private, keyboard-first clipboard manager for macOS (UI in Catalan).</sub>
</p>

<p align="center">
  <a href="https://github.com/albertm49/Clipo/releases/latest/download/Clipo.zip"><b>⬇︎ Descarrega Clipo</b></a> · macOS 14 o posterior · Apple Silicon i Intel
</p>

<p align="center">
  <a href="#english">English</a> · <a href="#què-és">Català</a>
</p>

<p align="center">
  <img src="docs/panell.png" width="620" alt="El panell de Clipo amb l'historial del porta-retalls">
</p>

## English

Every time you copy something (⌘C), your Mac forgets whatever you had copied before. **Clipo remembers it.**

Clipo is a small menu bar app that keeps a history of everything you copy: text, links, code, colours and images. Press **⌘⇧V** from any app, pick an item, and it's back on your clipboard, ready to paste.

- **Private by design.** Your history never leaves your Mac: no accounts, no cloud, no analytics.
- **Keyboard-first.** Open it with a shortcut, type to search, paste with Return or ⌘1…⌘9.
- **Understands what you copy.** Links, code, colours (`#5B6BFF`) and images are detected and shown with an icon, colour swatch or thumbnail.
- **Careful with passwords.** Items that password managers mark as confidential are never saved. Text that looks like a key, token or password is skipped, and in the text read from screenshots it's hidden as “••••••”. It's a safety net, not a guarantee: avoid copying passwords if you can.
- **Doesn't pile up.** Items older than 2 days are deleted automatically (configurable). Pinned items 📌 stay.
- **Reads text in your screenshots.** Clipo recognises the text in every image (on-device, no internet), so you can search screenshots by what they say and copy that text with ⌘T.
- **Paste queue.** Mark several items and send them to the queue (⌥↩): each ⌘V in any app pastes the next one. Perfect for filling in forms.
- **Big preview.** Press ⇥ to see the whole image or text before pasting, and ⌘E to edit a text before using it.
- **Your shortcuts.** Every action's shortcut can be changed in Settings.
- **Ignore apps.** Nothing you copy while the apps you choose (your bank, password managers…) are in front is saved. Clipo detects the app in front, so copies from a browser extension count as the browser.
- **Three languages.** English by default, plus Spanish and Catalan (*Settings → General → Language*).
- **Works with your iPhone.** Things you copy on your iPhone or iPad arrive through Apple's Universal Clipboard and are saved too, marked as *iPhone o iPad*.
- **Paste several at once.** Select multiple items with ⇧↑↓, ⌘-click or ⌘A and paste them all together: perfect for five screenshots in a row.
- **Images, your way.** Paste them, drag them straight into a website or Finder as a `.png`, or save them to Downloads with ⌘S.

**Quick start (2 minutes):**

1. Open Clipo. A short welcome tour appears; Clipo then lives in the menu bar.
2. Copy a few things as usual (⌘C): some text, a link, a screenshot.
3. Press **⌘⇧V** in any app. Your history appears; type to search.
4. Pick an item with **↑↓** and press **↩** to copy it, then **⌘V** to paste it.
5. Press **⇥** to preview an item large. On a screenshot, **⌘T** copies the text in it.
6. Mark several items with **⇧↓** and press **↩** to copy them all, or **⌥↩** to queue them: each ⌘V then pastes the next one.

You can replay the tour any time from the menu bar icon → *How it works…*.

**How it works:** Clipo watches the clipboard and adds each new item to the top of the list (copying something again moves it up instead of duplicating it). ⌘⇧V opens a Spotlight-style panel; filter by type or search, then press Return to copy the item, or turn on *auto-paste* to paste it straight into the app you were using. Everything is stored in `~/Library/Application Support/Clipo/`.

**Download** (macOS 14+, Apple Silicon and Intel):

1. Download [**Clipo.zip**](https://github.com/albertm49/Clipo/releases/latest/download/Clipo.zip), unzip it and drag **Clipo** into your **Applications** folder.
2. Open it. The first time, macOS will warn that it can't verify the app, because Clipo isn't signed with a paid Apple developer account. To open it anyway:
   - **macOS 15 or later:** after the warning, go to *System Settings → Privacy & Security*, scroll down and click **Open Anyway**.
   - **macOS 14:** right-click Clipo → **Open** → **Open**.

   You only need to do this once. Clipo then lives in the menu bar; press ⌘⇧V to open it.

**Verify the download (optional):** each release lists the SHA-256 of `Clipo.zip`. Check it with `shasum -a 256 Clipo.zip`.

Prefer to build it yourself? `git clone https://github.com/albertm49/Clipo.git && cd Clipo && ./scripts/install.sh` (needs Xcode or the Command Line Tools).

The interface is in English by default; switch to Spanish, Catalan or your Mac's language in *Settings → General → Language*. Built with Swift, SwiftUI and AppKit, with no external dependencies. Released under the [MIT License](LICENSE).

---

## Què és

Cada cop que copies alguna cosa (⌘C), el Mac oblida el que tenies copiat abans. **Clipo ho recorda.**
Viu a la barra de menú i guarda un historial del que copies: textos, enllaços, codi, colors i imatges.
Prems **⌘⇧V**, tries l'element i el tornes a tenir a punt per enganxar.

- **Tot en local.** L'historial no surt mai del teu Mac: no hi ha comptes, ni núvol, ni analítiques.
- **Ràpid amb el teclat.** S'obre amb una drecera, cerques escrivint i enganxes amb Retorn o ⌘1…⌘9.
- **Entén el que copies.** Detecta si és un enllaç, codi, un color (`#5B6BFF`) o una imatge i ho mostra amb icona, mostra de color o miniatura.
- **Va amb compte amb les contrasenyes.** No desa mai el que els gestors de contrasenyes marquen com a confidencial. Ignora els textos que semblen claus, tokens o contrasenyes, i en el text llegit de les captures els tapa amb «••••••». És una xarxa de seguretat, no una garantia: si pots, evita copiar contrasenyes.
- **Llegeix el text de les captures.** Pots cercar una captura pel que hi diu i copiar-ne el text.
- **Cua d'enganxar.** Cada ⌘V enganxa el següent element: ideal per omplir formularis.
- **Tu tries les tecles.** Totes les dreceres es poden canviar.
- **En el teu idioma.** Anglès per defecte, i també castellà i català.
- **No acumula.** Esborra sol els elements de més de 2 dies (configurable). El que fixes 📌 es queda.

## Primers passos (mini tutorial)

1. **Obre Clipo.** Surt un tutorial curt de benvinguda i després Clipo es queda a la barra de menú, a dalt a la dreta.
2. **Copia unes quantes coses** com sempre (⌘C): un text, un enllaç, una captura de pantalla.
3. **Prem ⌘⇧V** des de qualsevol app. Surt el teu historial; escriu per cercar.
4. **Tria un element** amb ↑↓ i prem **↩** per copiar-lo. Després, **⌘V** per enganxar-lo on vulguis.
5. **Prem ⇥** per veure'l en gran. Si és una captura, **⌘T** en copia el text.
6. **Marca'n diversos** amb ⇧↓ i prem **↩** per copiar-los tots, o **⌥↩** per posar-los a la cua: cada ⌘V enganxarà el següent.

Pots tornar a veure el tutorial quan vulguis des de la icona de la barra de menú → *Com funciona…*

## Com funciona

1. **Copia com sempre.** Clipo vigila el porta-retalls i afegeix cada element nou a dalt de tot de la llista. Si copies una cosa que ja hi era, la puja a dalt en lloc de duplicar-la.
2. **Obre el panell amb ⌘⇧V** des de qualsevol app. Surt al centre de la pantalla, com Spotlight.
3. **Busca o filtra.** Escriu per cercar, o filtra per tipus: Fixats, Text, Enllaços, Codi, Colors, Imatges.
4. **Tria i enganxa.** Retorn copia l'element. Després el poses on vulguis amb ⌘V. Si actives *Enganxa automàticament*, Clipo ho enganxa directament a l'app on eres.

### Imatges

Les captures de pantalla i les imatges que copies també es guarden. Per fer-les servir:

- **Enganxa-les** amb ⌘V a xats, correus, Notes, Pages… (on s'accepten imatges enganxades).
- **Arrossega-les** des del panell fins a una web, el Finder o un correu: arriben com un fitxer `.png`.
- **Desa-les a Descàrregues** amb **⌘S** (o clic dret → *Desa a Descàrregues*), per pujar-les a webs que et demanen *Tria un fitxer*.

### Diversos elements de cop

Has fet 5 captures seguides i les vols enganxar totes? Marca-les i enganxa-les juntes:

- **⇧↑ / ⇧↓** amplia la selecció cap amunt o cap avall.
- **⌘clic** marca o desmarca un element; **⇧clic** marca tots els que hi ha entre dos.
- **⌘A** ho marca tot (va bé amb el filtre *Imatges*).
- **↩** les copia totes; després, **⌘V** les enganxa de cop (xats, correus, Notes, el Finder…). Surten en l'ordre en què les vas copiar.
- **⌘S** desa totes les imatges marcades a Descàrregues. **esc** desmarca.

Si marques només textos, s'enganxen un per línia.

### Vista prèvia

Prem **⇥** (tabulador) per veure l'element seleccionat en gran: la imatge sencera, el text complet o el color amb els seus valors. Amb ↑↓ passes d'un element a l'altre sense sortir de la vista prèvia, i **esc** et torna a la llista.

Si és un text, **⌘E** (o el botó *Edita*) et deixa canviar-lo abans d'enganxar-lo: **⌘↩** desa el canvi i **esc** el descarta.

<p align="center">
  <img src="docs/vista-previa.png" width="560" alt="Vista prèvia d'una captura amb el text reconegut a sota">
</p>

### Text de les captures (OCR)

Clipo llegeix el text de cada imatge que copies, amb el reconeixement de text del mateix Mac (no s'envia res a internet). Gràcies a això:

- **Pots cercar captures pel que hi diu.** Escriu «factura» i surten les captures on apareix aquesta paraula.
- **Pots copiar-ne el text** amb **⌘T**, o des de la vista prèvia amb el botó *Copia el text*. El text copiat també es guarda a l'historial.

Les imatges amb text porten l'etiqueta *Té text* a la llista.

### Cua d'enganxar

Per omplir un formulari amb coses que has copiat abans (nom, adreça, telèfon…):

1. Marca els elements (⇧↑↓, ⌘clic…) i prem **⌥↩**.
2. Ves al formulari i prem **⌘V**: s'enganxa el primer. Torna a prémer **⌘V** al camp següent: s'enganxa el segon. I així successivament.

Mentre la cua està activa, a baix de la pantalla surt un rètol amb per on vas i el que s'enganxarà ara. Des d'aquí pots saltar un element o aturar la cua. També s'atura sola quan s'acaba o quan copies una altra cosa. Els elements s'enganxen en l'ordre en què els vas copiar.

La cua necessita el permís d'**Accessibilitat** (*Configuració del Sistema → Privadesa i seguretat → Accessibilitat*), perquè Clipo ha de saber quan prems ⌘V en una altra app. Clipo només ho escolta: no llegeix res més del que escrius.

### Des del iPhone o l'iPad

Gràcies al **Porta-retalls universal** d'Apple, el que copies al iPhone o a l'iPad arriba sol al Mac, i Clipo també ho guarda. A la llista surt amb la icona d'un iPhone i l'etiqueta *iPhone o iPad*. El sistema esborra el contingut copiat a l'iPhone al cap d'uns 2 minuts, però a Clipo es queda.

Si a vegades no arriba, normalment és perquè falta alguna d'aquestes condicions (és el sistema d'Apple, no Clipo):

- Els dos dispositius tenen la sessió iniciada amb el **mateix compte d'Apple**.
- Tots dos tenen el **Bluetooth** i el **Wi‑Fi** activats (no cal que sigui la mateixa xarxa, però ajuda) i són a prop l'un de l'altre.
- **Handoff** està activat: al Mac, a *Configuració del Sistema → General → AirDrop i Handoff*, i a l'iPhone, a *Configuració → General → AirPlay i continuïtat*.
- Copia al iPhone i espera un o dos segons abans d'obrir Clipo: les imatges grans triguen més a arribar.

Si continua fallant, desactiva i torna a activar Handoff en tots dos dispositius, o activa i desactiva el Bluetooth del Mac.

### Dreceres

Totes les accions tenen una drecera que pots **canviar a Configuració → Dreceres**: hi fas clic, prems la combinació nova i ja està. Si la combinació ja la feia servir una altra acció, Clipo te n'avisa. Aquestes són les dreceres per defecte:

| Tecla | Acció |
|---|---|
| ⌘⇧V | Obre / tanca el panell (des de qualsevol app) |
| ↑ ↓ | Navega per la llista |
| ↩ | Copia (o enganxa, si l'auto-enganxat està actiu) |
| ⌥↩ | Envia la selecció a la cua d'enganxar |
| ⇥ | Vista prèvia |
| ⌘E | Edita el text |
| ⌘T | Copia el text d'una imatge |
| ⌘1 … ⌘9 | Enganxa l'element número N |
| ⇧↑ ⇧↓ · ⌘clic · ⌘A | Selecciona diversos elements (⌘A: tots) |
| ⌘P | Fixa / desfixa |
| ⌘S | Desa la imatge (o les imatges marcades) a Descàrregues |
| ⌘⌫ | Esborra l'element |
| esc | Torna enrere: tanca la vista prèvia, desmarca, esborra la cerca o tanca el panell |

Les fixes, que no es poden canviar, són ↑↓, ⇧↑↓, esc i ⌘1…⌘9.

<p align="center">
  <img src="docs/dreceres.png" width="460" alt="Configuració de les dreceres">
</p>

### Configuració

Des de la icona de la barra de menú → *Configuració…*:

- Obrir Clipo en iniciar la sessió
- Pausar la captura
- Nombre màxim d'elements (25 – 500)
- Esborrar automàticament després d'1, 2, 7 o 30 dies (o mai)
- Enganxar automàticament (demana el permís d'Accessibilitat)
- Ignorar possibles contrasenyes i claus, i esborrar les que ja s'hagin desat
- **Apps ignorades**: Clipo no desa res del que copiïs mentre aquestes apps són al davant (és aproximat: el que copiïs des d'una extensió del navegador compta com a navegador). D'entrada hi ha els gestors de contrasenyes més habituals, i pots afegir-hi qualsevol altra app (la del banc, per exemple)
- **Dreceres**: canvia la tecla de qualsevol acció

**Idioma:** Clipo surt en anglès per defecte. Per posar-lo en català o castellà (o que segueixi l'idioma del Mac): *Settings → General → Language · Idioma*, i després *Reinicia ara*.

## Instal·lació

Requisits: **macOS 14 o posterior**. Funciona en Macs amb Apple Silicon (M1, M2…) i amb Intel. No cal instal·lar res més.

1. Descarrega [**Clipo.zip**](https://github.com/albertm49/Clipo/releases/latest/download/Clipo.zip), descomprimeix-lo i arrossega **Clipo** a la carpeta **Aplicacions**.
2. Obre'l. El primer cop, macOS avisarà que no pot comprovar l'app, perquè Clipo no està firmat amb un compte de desenvolupador d'Apple de pagament. Per obrir-lo igualment:
   - **macOS 15 o posterior:** després de l'avís, ves a *Configuració del Sistema → Privadesa i seguretat*, baixa fins a baix i prem **Obre igualment**.
   - **macOS 14:** clic dret sobre Clipo → **Obre** → **Obre**.

   Només cal fer-ho el primer cop. Després, Clipo viu a la barra de menú: prem ⌘⇧V per obrir-lo.

Totes les versions són a [Releases](https://github.com/albertm49/Clipo/releases). Cada versió indica l'empremta SHA-256 del `Clipo.zip`: si vols comprovar que el que has baixat és l'original, executa `shasum -a 256 Clipo.zip` i compara-la.

### Compilar-lo tu mateix

Cal **Xcode 15+** (o les Command Line Tools amb Swift 5.10+):

```bash
git clone https://github.com/albertm49/Clipo.git
cd Clipo
./scripts/install.sh      # compila, el copia a /Applications i l'obre
```

Si fas servir l'auto-enganxat, és possible que macOS et torni a demanar el permís d'Accessibilitat després de cada recompilació.

## On es guarden les dades

Tot és a `~/Library/Application Support/Clipo/`:

- `history.json`: els textos, el text llegit de les imatges i les dades de cada element
- `images/`: les imatges, una per fitxer `.png`

Només el teu usuari pot llegir aquesta carpeta: Clipo la crea amb permisos 700 i els fitxers amb 600. **L'historial no està xifrat**: qualsevol programa que funcioni amb el teu usuari el podria llegir, igual que la resta dels teus documents. Per això Clipo esborra sol el que és antic i no desa contrasenyes.

Per començar de zero, tanca Clipo i esborra aquesta carpeta.

## Truc: captures directes al porta-retalls

Clipo és encara més útil si les captures de pantalla (⌘⇧3 / ⌘⇧4) van directament al porta-retalls en lloc de crear fitxers a l'Escriptori:

```bash
defaults write com.apple.screencapture target clipboard && killall SystemUIServer
```

Per tornar com estava: `./scripts/restaura-captures.sh` (o ⌘⇧5 → Opcions → Desa a: Escriptori).

## Desenvolupament

```bash
swift build                          # compila
swift test                           # tests (classificador, secrets, dreceres, OCR)
./scripts/build-app.sh               # genera build/Clipo.app
open build/Clipo.app --args --show   # obre el panell en arrencar
open -n build/Clipo.app --args --demo --show   # historial d'exemple (per a captures)
open -n build/Clipo.app --args --demo --show --preview        # …amb la vista prèvia oberta
open -n build/Clipo.app --args --demo --settings=shortcuts    # Configuració (general, shortcuts, privacy)
open -n build/Clipo.app --args --demo --show -AppleLanguages "(en)"  # en un altre idioma
swift scripts/make-icon.swift        # regenera el logo i la icona de l'app
./scripts/release.sh                 # build/Clipo.zip universal per a una Release
```

**Traduccions.** El català és l'idioma base: els textos són al codi. L'anglès i el castellà són a `Resources/{en,es}.lproj/Localizable.strings`, amb el text català com a clau. Per comprovar que no falta cap traducció:

```bash
swift build -Xswiftc -emit-localized-strings -Xswiftc -emit-localized-strings-path -Xswiftc /tmp/clipo-strings
python3 scripts/check-localizations.py /tmp/clipo-strings
```

```
Sources/Clipo/
├── App/        ClipoApp (barra de menú + Configuració), AppModel (orquestrador), DemoData
├── Core/       ClipItem, ContentClassifier, SecretDetector, Preferences, Shortcuts, IgnoredApps
├── Services/   PasteboardMonitor, HistoryStore, HotKeyManager, PasteService,
│               ImageExporter, ThumbnailCache, LoginItem, PasteQueue, TextRecognizer
└── UI/         FloatingPanel, PanelController, PanelViewModel, ClipboardView, ClipRow,
                ClipPreview, QueueHUD, ShortcutRecorder, MenuBarContent, SettingsView, Theme
```

Fet amb Swift, SwiftUI i AppKit, sense dependències externes.

## Llicència

[MIT](LICENSE): pots fer servir, modificar i distribuir Clipo lliurement, mantenint l'avís de copyright.

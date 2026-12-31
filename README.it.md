# Dual Claude · Claude desktop: due o più account in contemporanea su Windows

[English](README.md) · **Italiano** · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

Usa una **seconda (o terza, ...) app Claude desktop con un altro account**, insieme a quella principale, su Windows. Ogni app in più ha la sua cartella dati, il suo pulsante sulla barra delle applicazioni e un'icona di un colore suo. Senza macchina virtuale e senza un secondo utente Windows.

> Soluzione non ufficiale della community. Non è affiliata ad Anthropic né approvata da Anthropic. Si basa su un comportamento non documentato dell'app e un aggiornamento di Claude potrebbe romperla.

![Un solo PC. Due Claude.](docs/images/overview.it.webp)

## Novità della versione 2.5

- **Finestra degli account.** Il collegamento *Dual Claude* mostra tutti gli account del PC: puoi aprirli, accedere, cambiare le opzioni o rimuoverli.
- **Finestra della lavagna.** Il collegamento *Claude Board* mostra i foglietti in tre colonne. Puoi scriverne uno, cercare in tutti o rimettere un lavoro tra quelli da fare.
- **Claude Code ti avvisa dei foglietti nuovi** all'inizio di una sessione, se metti la spunta. Un lavoro rimasto a metà torna libero dopo due ore, e una seconda AI può controllare un lavoro finito.
- **La lavagna può stare su più PC**, in una cartella che vedono tutti.
- **Una seconda app ChatGPT** con il suo account, con `-App ChatGPT`.
- **Riapertura dopo un aggiornamento** di Claude e **copia delle chat di Claude Code** dall'account principale a un altro.
- **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)** come opzione: una riga in Claude Code mostra i lavori in corso in background. wrong-once ora si installa come plugin se sul PC c'è Git, così può anche fermare Claude.
- **macOS e Linux**, in via sperimentale. Vedi [macOS e Linux](#mac-linux).

## Novità della versione 2.4

- **Finestra di installazione.** Fai doppio clic su `Setup.cmd`, metti la spunta a ciò che vuoi e premi Installa. Riaprila per accendere o spegnere qualcosa. Parla le nove lingue di questa guida.
- **Altre AI sulla lavagna.** Anche ChatGPT (Codex), Cursor e altre AI sul PC possono leggere e scrivere foglietti, se lo permetti. Vedi [Lavagna comune](#board).
- **Due skill a scelta**, in comune tra i tuoi account: [wrong-once](https://github.com/MarcoDeliaBot/wrong-once), che tiene il conto degli errori già fatti in un progetto, e [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page), che risponde con una pagina. Di partenza sono spente.

## Novità della versione 2.3

- **Lavagna comune, a scelta,** dove gli account Claude del PC si passano idee e lavori. Si attiva con `-Board`. Vedi [Lavagna comune](#board).
- **Gli script ora stanno in `%USERPROFILE%\ClaudeProfiles\app`**, fuori da AppData. Prima, un'installazione avviata da dentro Claude poteva lasciare i collegamenti sugli script vecchi.

## Novità della versione 2.2

- **Bordo colorato, a scelta,** attorno alle finestre di un profilo, con il suo nome su una piccola etichetta: così vedi in quale account stai scrivendo. Si attiva con `-Frame`.

## Novità della versione 2.1

- **Funziona con i nomi utente con lettere accentate o asiatiche.** Prima, su quei PC, i collegamenti non facevano nulla.
- **Il profilo 2 non viene più confuso con i profili da 20 a 29.**
- **Accesso più sicuro.** Ascolta un solo inoltro alla volta, e i link vecchi vengono ignorati.
- **Impostazioni, memoria e cronologia di Claude Code separate** per un profilo, a scelta, con `-SeparateCode`.
- **Compare un messaggio d'errore** se Claude non riesce a partire, invece di niente. Se Windows rifiuta di avviare l'app direttamente, viene usato il suo alias `claude-desktop.exe`.

Per aggiornare, scarica la nuova versione ed esegui di nuovo `Install.ps1` con le stesse opzioni. L'account resta collegato.

## Novità della versione 2

- **Le estensioni funzionano nell'app in più.** La sua cartella dati ora è `%USERPROFILE%\ClaudeProfiles\claude-2`, fuori da AppData. Con la cartella della versione 1, dentro AppData, estensioni come Windows-MCP o Filesystem non si installavano.
- **Profili numerati.** `-Number 3` prepara un terzo account, `-Number 4` un quarto, e così via.
- **Pulsante e colore dell'icona propri** per ogni profilo: 2 blu, 3 verde, 4 viola, dal 5 in su grigio. L'app principale resta arancione.
- **`Move-ClaudeProfile.ps1`** copia un profilo della versione 1 nella nuova cartella, così l'account resta collegato. Vedi [Aggiornamento dalla versione 1](#aggiornamento-dalla-versione-1).

## I problemi

Aprire una seconda istanza è la parte facile, e la trovi spiegata in molti posti:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Quando Claude desktop è installato come pacchetto MSIX (dal Microsoft Store o dall'installer MSIX), poi vanno storte tre cose.

### 1. Non riesci a fare il login

Con l'accesso Google, il browser restituisce il risultato all'app con un link `claude://login/...`.

1. Windows apre quel link attraverso la **registrazione del protocollo del pacchetto**. Questa strada ignora `HKCU\Software\Classes\claude`: modificare il registro non serve, e comunque Claude riscrive quella chiave a ogni avvio.
2. Il link avvia quindi Claude **senza** il tuo `--user-data-dir`, arriva all'istanza **principale** e lei lo scarta.
3. In più, se il browser è già collegato a claude.ai, la pagina di accesso non rimanda niente all'app.

Risultato: la seconda finestra resta per sempre sulla schermata di accesso.

### 2. Le estensioni non si installano

Windows sposta i file che un'app a pacchetto scrive in AppData in una copia privata, in `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Con la cartella dati in AppData, estensioni come Windows-MCP o Filesystem non si installano nella seconda app. La causa probabile: l'installatore delle estensioni di Claude controlla dove si trova davvero la sua cartella di lavoro e la rifiuta se è altrove. Una cartella dati fuori da AppData non viene spostata, e lì le estensioni si installano.

### 3. Un solo pulsante per tutte e due

Windows raggruppa i pulsanti della barra per identità dell'app, e le due istanze hanno la stessa. Le due finestre stanno sotto la stessa icona arancione.

## La soluzione

- `Watch-ClaudeLogin.ps1` resta in ascolto per qualche minuto. Quando Windows avvia Claude con il link `claude://login/...`, lancia l'istanza in più con **lo stesso link**. Il blocco a istanza singola di Electron lo passa alla finestra già aperta, che completa l'accesso. Vengono inoltrati solo i link `claude://login/`, e i codici monouso che contengono non vengono mai scritti nel log. Serve solo al primo accesso (o dopo un'uscita).
- La cartella dati del profilo N è `%USERPROFILE%\ClaudeProfiles\claude-N`, fuori da AppData.
- `Start-ClaudeSecondary.ps1` avvia l'istanza, poi dà alle sue finestre un'identità (`ClaudeProfiles.ClaudeN`) e un'icona proprie. Windows le dimentica quando una finestra si chiude, quindi il collegamento le rimette a ogni avvio. Anche il file dell'icona sta fuori da AppData: per le finestre di un'app a pacchetto, la barra mostra un'icona bianca se il file è in AppData.

## Requisiti

- Windows 10/11
- Claude desktop installato come **pacchetto MSIX**, dal Microsoft Store o dall'installer MSIX. L'app si trova in `C:\Program Files\WindowsApps\Claude_...`. Per controllare:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Se stampa una versione, va bene. `SignatureKind` vale `Store` per il Microsoft Store e `Developer` per l'installer MSIX: funzionano tutti e due. Se non stampa niente, questo strumento non fa per te.
- Windows PowerShell 5.1 (già incluso)

## Installazione

1. Scarica o clona questo repository. Se scarichi lo ZIP, i file finiscono in una cartella chiamata `dual-claude-main`.
2. In PowerShell, dalla cartella che contiene `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Il modo facile: fai doppio clic su `Setup.cmd` nella cartella principale, metti la spunta a ciò che vuoi e premi Installa. Con delle opzioni, `Setup.cmd` salta la finestra.

Viene preparato il profilo 2 e vengono creati due collegamenti, nel menu Start e sul desktop:

| Collegamento | Cosa fa |
|---|---|
| **Claude 2** | Apre la seconda app Claude. È quello da usare ogni giorno. |
| **Claude 2 - Login** | Apre la seconda app e l'inoltro dell'accesso per 10 minuti. Serve solo per fare il login. |

Per un terzo account, eseguilo di nuovo con `-Number 3`: ottieni **Claude 3** e **Claude 3 - Login**.

| Profilo | Cartella dati | Icona |
|---|---|---|
| 1 (l'app principale) | invariata | arancione |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | blu |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verde |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | viola |
| dal 5 in su | `%USERPROFILE%\ClaudeProfiles\claude-N` | grigia |

Opzioni: `-Number 3` per un altro profilo, `-Name "Claude Lavoro"` per cambiare il nome dei collegamenti, `-DataDir "D:\Claude\lavoro"` per usare un'altra cartella dati (tienila fuori da AppData), `-NoDesktop` per avere solo il menu Start. L'opzione `-ProfileName` della versione 1 funziona ancora, ma rimette la cartella dati in AppData: sconsigliata. `-SeparateCode` dà alle sessioni di Claude Code di questo profilo una cartella propria, `%USERPROFILE%\.claude-N` (all'inizio è vuota; senza, tutti i profili condividono `%USERPROFILE%\.claude`). `-Frame` disegna attorno alle finestre un bordo del colore del profilo, con il suo nome. Tiene attivo un processo PowerShell nascosto finché il profilo è aperto. `-Board`, `-OtherAIs`, `-WrongOnce` e `-ReplyAsPage` accendono la lavagna, la lavagna per le altre AI e le due skill per tutti i tuoi account. Se ne ometti una, resta com'è; `-WrongOnce:$false` la spegne. Una skill che hai installato tu non viene mai sostituita né rimossa. `-BoardNews` fa dire a Claude Code quali foglietti ti aspettano, `-BoardDir "Z:\lavagna"` mette la lavagna in un'altra cartella, `-KeepOpen` riapre il profilo dopo un aggiornamento dell'app, `-BackgroundPills` aggiunge quel plugin e `-App ChatGPT` prepara una seconda app ChatGPT invece di Claude. wrong-once richiede Python 3.9 o successivo. Se sul PC c'è Git si installa come plugin e può anche fermare Claude; senza Git vengono copiate solo le sue istruzioni.

<a id="board"></a>

## Lavagna comune

![«Passa questo lavoro a Claude 2» «Leggi la lavagna» Claude 1, Claude 2, ChatGPT](docs/images/board.it.webp)

- Installa con `-Board` per avere la cartella `%USERPROFILE%\ClaudeProfiles\board`. Ogni foglietto è un file e passa da `todo` (da fare) a `taken` (preso) a `done` (fatto), così due Claude non fanno lo stesso lavoro.
- **Claude Code** conosce la lavagna da solo, nell'app principale e nei profili in più. In uno di' *«passa questo lavoro a Claude 1»*, nell'altro *«leggi la lavagna»*.
- **Una chat** ha bisogno dell'estensione Filesystem con accesso a quella cartella. Poi di': *«leggi il README nella cartella board e seguilo»*.
- **ChatGPT, Cursor e altre AI** possono usare la lavagna, con `-OtherAIs`. Aggiunge le istruzioni in `%USERPROFILE%\.agents\skills`, la cartella che leggono queste app. Nell'app desktop di ChatGPT scegli **Codex** in alto a sinistra e di' *«usa dual-claude-board: leggi la lavagna»*. Le sue chat normali possono leggere la lavagna ma non scriverci. Può chiederti il permesso di scrivere nella cartella. Ciò che un'AI legge arriva all'azienda che la gestisce. ChatGPT nel browser non può leggere una cartella del PC.
- Con *Claude Code ti avvisa dei foglietti* (`-BoardNews`), Claude Code dice quali foglietti aspettano quando inizia una sessione. Altrimenti nessuno viene avvisato: un'AI legge la lavagna quando glielo chiedi.
- Il collegamento *Claude Board* apre la lavagna in una finestra, senza chiedere a nessuna AI.
- Un lavoro preso che non va avanti per due ore torna libero. Il foglietto conserva ciò che è già stato fatto.
- Per far controllare un lavoro, scrivi nel foglietto chi lo controlla. La seconda AI guarda il lavoro vero e scrive che cosa ha trovato.
- **Più PC:** metti la lavagna in una cartella che vedono tutti (rete, OneDrive, Dropbox) e scegli la stessa su ognuno. Con una cartella sincronizzata, aspetta la fine della sincronizzazione prima che un altro PC prenda lo stesso foglietto. Se quel PC è spento, la lavagna non è disponibile finché non si riaccende.
- Un foglietto non è un ordine. Claude ha l'istruzione di iniziare un lavoro solo quando lo chiedi tu, e di chiederti conferma prima di cancellare, pagare, inviare o pubblicare.
- Tutti i profili possono leggere la lavagna, per questo di partenza è spenta. Non scriverci password.
- La disinstallazione non cancella mai i foglietti.

<a id="mac-linux"></a>

## macOS e Linux (sperimentale)

Esegui questo dalla cartella principale:

```bash
bash mac-linux/dual-claude.sh add 2
```

Apre Claude con una cartella dati sua in `~/ClaudeProfiles` e crea un'icona per avviarlo. Anche qui funziona la lavagna. Non ci sono la finestra, il bordo colorato e l'aiuto per l'accesso: se l'accesso apre la finestra sbagliata, chiudi del tutto il Claude principale, accedi con l'altro account e poi riapri il principale.

## Aggiornamento dalla versione 1

La versione 1 teneva la cartella dati in `%LOCALAPPDATA%\Claude-Second`. Per spostarla e restare collegato:

1. Chiudi la seconda finestra di Claude. Se la sua icona è ancora nell'area di notifica, tasto destro ed esci.
2. Scarica la versione 2 e, dalla cartella che contiene `scripts`, copia il profilo:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Usa il nome della tua cartella se avevi installato con `-ProfileName`. Lo script copia dalla posizione reale (la copia `LocalCache` del pacchetto, quando ha più file) e non cancella mai la vecchia cartella.
3. Installa la versione 2. Sostituisce i collegamenti:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Aggiungi lo stesso `-Name` di prima, se lo avevi usato.
4. Apri **Claude 2**. È ancora collegato.
5. Quando funziona da qualche giorno, cancella la vecchia cartella `%LOCALAPPDATA%\Claude-Second` e la sua copia `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Primo accesso

![Windows sbaglia finestra. Dual Claude rimedia.](docs/images/sign-in.it.webp)

1. Nel browser predefinito **esci da claude.ai** (dopo puoi rientrare).
2. Apri **Claude 2 - Login**. Una finestra PowerShell ridotta a icona si mette in ascolto e si apre la seconda finestra di Claude.
3. Nella **seconda finestra di Claude** clicca **Continua con Google** (o Apple). La riconosci perché è ferma sulla schermata di accesso e ha un suo pulsante blu sulla barra.
4. Nel browser scegli l'account che vuoi per la seconda app.
5. Quando il browser chiede **"Aprire Claude?"**, conferma.
6. Entro pochi secondi la seconda finestra risulta collegata. L'ascolto si chiude da solo dopo 10 minuti.

Da quel momento basta aprire **Claude 2**.

## Se l'accesso non riesce

Guarda i due log:

- `%TEMP%\claude-secondary-login.log` deve contenere `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` deve contenere `[oauth] obtained new token` subito dopo.

Cause tipiche:

- **Nessuna riga "Forwarded":** il browser è ancora collegato a claude.ai (esci e riprova), oppure i 10 minuti di ascolto sono finiti (riapri **Claude 2 - Login**).
- **"Forwarded" c'è, ma il token no:** il link era vecchio. Il link di accesso vale circa 30 minuti ed è buono solo l'ultimo: clicca di nuovo **Continua con Google** nella seconda finestra e rifai l'accesso.

Subito dopo l'accesso possono comparire in `main.log` righe `AbortError`: sono innocue.

## Consigli

- Apri sempre un profilo in più dal suo collegamento. Il collegamento dà alla sua finestra un pulsante proprio sulla barra. Se la apri in un altro modo, condivide il pulsante dell'app principale finché non la riapri dal collegamento.
- Se chiudi la seconda finestra con la X, Claude resta attivo nell'area di notifica. Riapri **Claude 2** per farla ricomparire.
- Per metterla sulla barra delle applicazioni: Start → scrivi `Claude 2` → tasto destro → *Aggiungi alla barra delle applicazioni*. Windows non permette agli script di farlo.
- Il log dell'inoltro è in `%TEMP%\claude-secondary-login.log`.

## Disinstallazione

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Aggiungi `-RemoveProfile` per cancellare anche i dati locali di quell'account (chiudi prima la sua finestra). Usa gli stessi `-Number`, `-Name` e `-DataDir` dell'installazione.

## Limiti

- La versione 1 è stata provata su due computer con Windows 11 (uno con una build Insider Preview) e accesso Google, entrambi con Claude desktop installato dall'installer MSIX (`SignatureKind` `Developer`, versione 18.35363 sul primo). Sul secondo, un'installazione da zero fatta seguendo solo questo README ha funzionato.
- La versione 2 è stata provata su un computer con Windows 11 e Claude desktop 19.9903.1 dall'installer MSIX: profili dal 2 all'11 con i loro pulsanti e icone, Windows-MCP nel profilo 2, e un profilo collegato copiato nella nuova cartella, che è rimasto collegato. L'inoltro dell'accesso non è stato riprovato con la versione 2: è cambiata solo la sua cartella dati.
- La versione 2.1 viene provata in automatico sulle macchine Windows di GitHub con un sostituto dell'app Claude: collegamenti, ID della barra, inoltro dell'accesso, copia e disinstallazione. Non è ancora stata provata con un accesso vero.
- Il bordo della versione 2.2 viene provato allo stesso modo ed è stato controllato sull'app vera: Windows 11, Claude desktop 20.10192.1, profilo 2.
- La lavagna della versione 2.3: l'installazione viene provata allo stesso modo. Due account veri si sono passati un lavoro e la risposta, da chat con l'estensione Windows-MCP (Windows 11, Claude desktop 20.10192.1). Non è ancora stata provata nelle sessioni di Claude Code.
- Versione 2.4: la finestra e le sue scelte vengono provate allo stesso modo, e la finestra è stata guardata su Windows 11. L'app desktop di ChatGPT (26.1215, con l'interruttore su Codex) e Codex CLI 0.160.1 hanno preso ognuna un foglietto di Claude, fatto il lavoro e lasciato una risposta. Cursor e altre AI non sono state provate.
- Versione 2.5: ogni funzione nuova viene provata allo stesso modo. Su un PC vero (Windows 11) sono stati controllati: l'avviso dei foglietti con Claude Code 2.1.358, il controllo di una seconda AI (Codex CLI 0.180 ha trovato un errore lasciato apposta), l'installazione e la rimozione di background-pills, le due finestre, una seconda app ChatGPT accanto alla prima, fino all'apertura, i foglietti passati tra due PC nei due sensi e 199 chat copiate che l'altro account ha caricato. Non ancora provati su dati veri: l'accesso in quella seconda ChatGPT, la riapertura dopo un vero aggiornamento e il seguito di una chat copiata nell'altro account. Lo script per macOS e Linux è stato provato solo con un sostituto dell'app.
- Cowork in un profilo in più non è stato provato. Progetti simili segnalano che richiede la cartella dati direttamente in `%APPDATA%` e che funziona in un solo profilo alla volta.
- Il pacchetto del Microsoft Store dovrebbe comportarsi allo stesso modo, ma non è stato provato. L'accesso Apple dovrebbe seguire la stessa strada, ma non è stato provato.
- Un'installazione che non è un pacchetto MSIX non è supportata.
- L'istanza principale e quelle in più hanno accesso, impostazioni dell'app, estensioni e server MCP separati. Impostazioni, memoria e cronologia di Claude Code sono condivise, a meno che tu non installi con `-SeparateCode`.
- Se Anthropic introduce il cambio account ufficiale, usa quello.

## Sostieni il progetto

Se ti ha fatto risparmiare tempo, puoi [offrirmi un caffè ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time).

## Licenza

[MIT](LICENSE)

Il bordo è adattato da [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account) di skippzz (MIT).

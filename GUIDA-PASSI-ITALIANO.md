# ProEditX — Guida passo-passo (cosa fare adesso)

Segui questi passi nell’ordine. Alla fine avrai il progetto su GitHub, Supabase e (opzionale) Vercel configurati e l’app che gira in Xcode.

---

## 1. Xcode — Aprire e far girare l’app

### 1.1 Aprire il progetto
1. Apri **Xcode**.
2. **File → Open** (oppure doppio clic sul progetto).
3. Vai nella cartella del progetto e apri **`ProEditX.xcodeproj`** (il file con l’icona blu di Xcode).
4. Attendi che Xcode carichi il progetto (indice, ecc.).

### 1.2 Impostare il Team (obbligatorio per compilare)
1. In Xcode, nella barra laterale sinistra clicca sul **nome del progetto** (ProEditX, in cima).
2. Seleziona il **target "ProEditX"** (sotto TARGETS).
3. Vai alla tab **Signing & Capabilities**.
4. In **Team** scegli il tuo Apple ID (o "Add an Account..." se non c’è).
5. Se compare un errore tipo "Failed to register bundle identifier", cambia **Bundle Identifier** in qualcosa di unico, es. `com.tuonome.proeditx`.

### 1.3 Icona app (per evitare warning)
1. Nella barra laterale: **ProEditX → ProEditX → Assets.xcassets**.
2. Clicca su **AppIcon**.
3. Trascina un’immagine **1024×1024 px** nello slot "App Store iOS" (o genera un’icona temporanea e sostituiscila dopo).

### 1.4 Eseguire l’app
1. In alto a sinistra scegli **iPhone 16** (o un altro simulatore) dal menu del dispositivo.
2. Premi **⌘R** (Run) oppure il pulsante ▶️.
3. L’app si avvia nel simulatore: puoi provare le tab Photo, Video e Cloud.

A questo punto **non** serve GitHub, Vercel o Supabase: l’app funziona in locale.

---

## 2. GitHub — Mettere il codice online

Serve per avere backup, versioning e (in seguito) deploy su Vercel.

### 2.1 Creare un repository su GitHub
1. Vai su [github.com](https://github.com) e fai login.
2. **+ → New repository**.
3. Nome: **ProEditX** (o come preferisci).
4. Lascia **Private** se non vuoi che sia pubblico.
5. **Non** spuntare "Add a README" (il progetto ce l’ha già).
6. Clicca **Create repository**.

### 2.2 Inizializzare Git e push dal Mac
Apri **Terminale** e vai nella cartella del progetto (dove c’è `ProEditX.xcodeproj`):

```bash
cd "/Users/leandrooliva/Documents/app amore mio/ProEditX"
git init
git add .
git commit -m "Initial commit - ProEditX"
git branch -M main
git remote add origin https://github.com/TUO-USERNAME/ProEditX.git
git push -u origin main
```

Sostituisci **TUO-USERNAME** con il tuo username GitHub. Se GitHub chiede login, usa le credenziali o un Personal Access Token.

Dopo il push il codice è su GitHub.

---

## 3. Supabase — Auth e cloud (progetti salvati)

Supabase gestisce login e salvataggio dei progetti (layer, preset) nel cloud.

### 3.1 Creare un progetto Supabase
1. Vai su [supabase.com](https://supabase.com) e fai login.
2. **New Project**.
3. Nome: **ProEditX** (o altro).
4. Scegli una **password** per il database (salvala).
5. Regione a tua scelta (es. Frankfurt).
6. Clicca **Create new project** e attendi il provisioning.

### 3.2 Prendere URL e chiave
1. Nel progetto Supabase vai in **Settings** (icona ingranaggio) → **API**.
2. Copia:
   - **Project URL** (es. `https://xxxxx.supabase.co`)
   - **anon public** (chiave lunga sotto "Project API keys").

### 3.3 Creare la tabella "projects"
1. In Supabase apri **Table Editor** → **New table**.
2. Nome tabella: **projects**.
3. Aggiungi le colonne:
   - **id** (type: uuid, primary key, default: "Generate uuid")
   - **user_id** (type: uuid, nullable: no)
   - **name** (type: text)
   - **data** (type: jsonb) — qui salvi layer/preset
   - **media_type** (type: text)
   - **created_at** (type: timestamptz, default: now())
   - **updated_at** (type: timestamptz, default: now())
4. Salva la tabella.
5. (Opzionale) In **Authentication → Policies** abilita RLS e aggiungi policy per cui ogni utente vede/salva solo i propri `projects` (dove `user_id = auth.uid()`).

### 3.4 Aggiungere Supabase all’app in Xcode
1. In Xcode: **File → Add Package Dependencies**.
2. URL: `https://github.com/supabase/supabase-swift`
3. Scegli la versione (es. "Up to Next Major" con 2.x) e aggiungi al target **ProEditX**.
4. Apri **ProEditX/Services/SupabaseAuthService.swift**.
5. In cima al file aggiungi:
   ```swift
   import Supabase
   ```
6. Crea un file di configurazione (es. **Config.swift**) **solo per sviluppo**, con:
   ```swift
   enum Config {
       static let supabaseURL = URL(string: "IL_TUO_PROJECT_URL")!
       static let supabaseKey = "LA_TUA_ANON_KEY"
   }
   ```
   Metti **Config.swift** in **.gitignore** così non carichi le chiavi su GitHub.
7. In **SupabaseAuthService**, nell’`init()`:
   - Istanzia il client:  
     `supabase = SupabaseClient(supabaseURL: Config.supabaseURL, supabaseKey: Config.supabaseKey)`
   - Controlla la sessione:  
     `isSignedIn = supabase.auth.currentSession != nil`  
     e imposta `userId` se c’è una sessione.
8. Nei metodi `signIn`, `signUp`, `signOut`, `saveProject`, `listProjects`, `loadProject` sostituisci i commenti con le chiamate reali alle API Supabase (auth e tabella `projects`).

Dopo questo, login e lista/salvataggio progetti useranno Supabase.

---

## 4. Vercel — API per AI (rimozione oggetti) — opzionale

Se vuoi che la rimozione oggetti usi un modello pesante (es. Hugging Face) in cloud invece che solo on-device.

### 4.1 Account e progetto
1. Vai su [vercel.com](https://vercel.com) e fai login (puoi usare GitHub).
2. **Add New → Project** e importa il repo **ProEditX** (se l’hai pushato su GitHub).

### 4.2 API route per l’AI
1. Nel repo crea la cartella **api** (può stare nella root del repo o in una sottocartella, a seconda di come strutturi il progetto Vercel).
2. Esempio di route (Node.js) **api/ai-process.js** (o **api/ai-process/index.js**):

```javascript
export default async function handler(req, res) {
  if (req.method !== 'POST') return res.status(405).end();
  const { image, mask, action } = req.body || {};
  if (!image || action !== 'remove_object') return res.status(400).json({ error: 'Bad request' });
  // Qui: decodifica image (base64), eventualmente mask, chiama Hugging Face o altro servizio per inpainting/removal, restituisci risultato in base64.
  const resultBase64 = '...'; // risultato da tuo modello
  return res.status(200).json({ result: resultBase64 });
}
```

3. Fai deploy su Vercel (push su GitHub o **Vercel CLI**: `vercel`).
4. Copia l’URL del deploy (es. `https://proeditx.vercel.app`).

### 4.5 Collegare l’app all’API
1. In Xcode apri **ProEditX/Services/AIRemoveService.swift**.
2. Trova la riga con `guard let url = URL(string: "https://your-app.vercel.app/api/ai-process")`.
3. Sostituisci con il **tuo** URL Vercel, es.  
   `https://proeditx.vercel.app/api/ai-process`.

Se non configuri Vercel, l’app userà solo la parte on-device (CoreML, se aggiungi il modello).

---

## 5. Riepilogo ordine consigliato

| Step | Cosa fare |
|------|-----------|
| 1 | **Xcode**: apri progetto → Team → icona → Run (⌘R). |
| 2 | **GitHub**: crea repo → `git init`, `add`, `commit`, `remote`, `push`. |
| 3 | **Supabase**: crea progetto → copia URL e anon key → crea tabella `projects` → aggiungi SDK in Xcode → Config.swift (in .gitignore) → implementa SupabaseAuthService. |
| 4 | **Vercel** (opzionale): crea progetto da GitHub → aggiungi route `api/ai-process` → deploy → aggiorna URL in AIRemoveService. |

---

## 6. File da non caricare su GitHub

Aggiungi un **.gitignore** nella root del progetto (cartella dove c’è `ProEditX.xcodeproj`) con almeno:

```
# Config con chiavi (se usi Config.swift)
Config.swift

# Xcode
DerivedData/
*.xcuserstate
*.xcworkspace
```

Così non carichi segreti (Supabase key, ecc.) su GitHub.

---

## 7. Se qualcosa non funziona

- **Xcode non compila**: controlla Team e Bundle Identifier; verifica che tutti i file siano nel target ProEditX.
- **Git push rifiutato**: controlla URL del remote e di avere i permessi sul repo GitHub.
- **Supabase**: verifica URL e anon key; controlla che la tabella `projects` esista e che le policy RLS permettano le operazioni che fai.
- **Vercel**: verifica che la route risponda a POST e che il body contenga `image` e `action: "remove_object"`; controlla l’URL in AIRemoveService.

Se mi dici a che punto sei (es. “ho fatto solo Xcode e GitHub”), posso guidarti passo-passo solo su quello che ti manca (sempre in italiano).

# VNote Mobile — UX & Interaction Redesign Specification

> **Status:** Design Specification (Pre-Implementation)
> **Design System:** [`design-system/vnote-mobile/MASTER.md`](../design-system/vnote-mobile/MASTER.md) & [`tokens.json`](../design-system/vnote-mobile/tokens.json)
> **Architecture & Product Contracts:** [`docs/architecture.md`](architecture.md), [`docs/mobile-client-plan.md`](mobile-client-plan.md), [`docs/adr/`](adr/)

---

## 1. Purpose & Design Goals

VNote Mobile (`apps/vnote_mobile`) already implements a comprehensive native-backed note-taking stack on top of `vxcore`: managed notebooks, folder/note CRUD, notebook-wide search and tags, Markdown/plain-text editing via CodeMirror, isolated Markdown preview, tracked attachments and unindexed assets, WebDAV sync with conflict resolution, stopped-app Share Inbox, private draft recovery, and notebook/files import-export.

However, the current widget layout exposes operational complexity directly on primary surfaces:
- Library stacks five independent transfer/recovery panels above or beside the notebook list.
- Browser and Editor compress primary actions, sync, theme, language, and legal controls into a 144dp horizontally scrolling AppBar strip.
- Theme and language controls are duplicated across all three top-level screens.
- Folder navigation relies on a raw path string plus `Root`/`Up` buttons instead of interactive breadcrumbs.
- Editor formatting controls live in a dense top toolbar/menu rather than near the user's thumbs while typing.
- Critical warnings and recovery flows appear as long inline text blocks or stacked modal dialogs.

**Redesign Objective:** Deliver a calm, editorial, content-first mobile experience (Minimalism & Swiss Style) that makes everyday reading, writing, searching, and organizing effortless—while keeping 100% of VNote's safety, durability, security, and recovery guarantees honest and unbypassable.

---

## 2. Reference Note-Taking App Patterns & VNote Departures

We adopt proven mobile interaction idioms from leading note-taking apps and explicitly diverge where VNote's architecture requires stronger guarantees:

| Reference App | Adopted Pattern | VNote-Specific Departure & Rationale |
|---|---|---|
| **Obsidian Mobile** | Keyboard-docked scrollable Markdown formatting accessory bar (`Undo/Redo`, headings, inline formatting, lists, link, attachment); fast search-first browsing. | No live sidebar file tree beside an open note—`vxcore` enforces a single active owner (`NotebookBrowser` catalog and `NotebookSession` editor are mutually exclusive). No arbitrary plugin/script execution inside preview. |
| **Bear** | Calm editorial canvas, high-contrast typography, inline `#tag` chips for filtering, clean bottom sheets for secondary actions. | VNote notebooks have real folder hierarchies + notebook-scoped tag definitions (`vxcore`), so tags are managed via a dedicated Tag Editor sheet rather than inline `#hashtag` parsing. |
| **Apple Notes** | Minimal top AppBar (back, title, 2–3 icons), clear folder breadcrumbs, uncluttered home hub, non-intrusive overflow menus (`⋯`). | No silent implicit auto-save on back navigation. VNote separates `Received`, `Draft-durable`, and `Saved` watermarks (`ADR 0003`) and retains an explicit 4-way exit barrier when dirty. |
| **Notion Mobile** | Structured bottom sheets for item actions and settings; collapsible accordions for advanced configuration (applied to WebDAV connection settings). | No cloud-first optimistic edits or silent merges. All sync is explicit WebDAV foreground coordination (`ADR 0005`), and destructive recycle/delete warnings remain explicit because core recycle can fall back to permanent deletion. |

---

## 3. Non-Negotiable Architectural & Platform Invariants

Every redesigned screen and interaction must uphold these runtime contracts:

1. **Single Active Owner (`docs/architecture.md`, `notebook_workspace.dart`)**
   - The app is always in exactly one primary state: **Library** (`workspace == null`), **Notebook Browser** (`workspace != null, session == null`), or **Note Editor** (`session != null`).
   - There is never a live catalog alongside an open editor. On wide viewports (`>= 1000dp`), the left context pane (`AdaptiveWorkspace`) is strictly read-only informational context.
2. **Honest Durability Watermarks (`ADR 0003`, `editor_session.dart`)**
   - `Received` (in-memory mirror) ≠ `Draft-durable` (private `drafts/` journal) ≠ `Saved` (committed to notebook disk via core API).
   - Never display a green "Saved" badge until the native committed prefix matches the current source.
   - Closing or reopening a dirty note always invokes the explicit exit barrier (`Save & Close` / `Keep Private Draft` / `Discard Unsaved Changes` / `Cancel`).
   - Final editor-close dispatch is irreversible for its epoch; if native close fails and exposes `restartRequired`, prioritize **Copy Received Source** + restart guidance and hide unsafe save/reopen/recovery/close actions.
3. **Fixed Platform-View Slots (`adaptive_workspace.dart`)**
   - `AdaptiveWorkspace` and `AdaptiveEditorPanes` keep fixed ancestor and `Stack`/`Offstage` slots so resizing or toggling Source ↔ Preview never reparents the WebView or native preview platform view.
4. **Capability-Gated Editing & Preview (`ADR 0004`)**
   - Native security policy proof must succeed before source or preview markup is delivered to any WebView surface.
   - **Target UX vs Currently Supported Platform Behavior:** Android requires WebView 152+, verified WebView deny-proxy proof, and positive per-document `Connection-Allowlist` enforcement (`ADR 0004`) to qualify for the full Source + Preview flows described below. Capability-gated platforms (or Android environments failing any of those proofs) render the explicit unavailable state until native proof is established.
5. **Lifecycle Reservations & Resume Reconciliation (`notebook_library.dart`, `ADR 0005`, `ADR 0006`)**
   - WebDAV sync, Share Inbox imports, and Notebook/Cohort/Resource transfers are **foreground-coordinated** (no guaranteed background execution), **but backgrounding does not immediately release an active transfer reservation**.
   - On foreground resume, `NotebookLibrary` installs a real writer barrier, drains admitted saves and sync, reconciles importing claims and Share Inbox receipts, and only then releases the lifecycle epoch.
   - Interrupted system pickers, retained private staging, and resume-reconciliation phases must be visible and recoverable in the Activity & Recovery Hub without fabricating completion.
6. **Filetype & Protection Boundaries (`editor_session.dart`, `notebook_browser.dart`)**
   - Core classifies each note as Markdown, plain text, or unsupported/encrypted/missing.
   - Plain-text notes install no Markdown parser: hide Markdown formatting controls and Preview toggle for plain-text notes.
   - Missing, encrypted, or unsupported files remain visible in the browser with clear status badges and open a read-only explanation sheet instead of entering the editor.

---

## 4. Information Architecture & Navigation Topology

### 4.1 Primary Flow

```mermaid
flowchart TD
    L[Library Home] -->|Tap Notebook| B[Notebook Browser]
    L -->|Attention Banner / Activity Icon| AH[Activity & Recovery Hub]
    L -->|FAB: + Add Notebook| NA[Add / Connect / Import Sheet]
    L -->|Settings Icon| SET[Settings & Legal Sheet]

    B -->|Tap Supported Note| E[Note Editor]
    B -->|Tap Search Bar| S[Notebook-Wide Search & Tag Filter]
    B -->|Tap Sync Pill| SY[WebDAV Sync Sheet]
    B -->|Overflow: Share Inbox| SI[Share Inbox Sheet]
    B -->|Dual FAB| NB[New Note / New Folder / Import Files]

    E -->|Mode Toggle - Markdown Only| P[Isolated Preview]
    E -->|Attachment Icon| R[Resources & Attachments Sheet]
    E -->|Back / Close| XB{Dirty Exit Barrier}
    E -->|Reopen| RB{Reopen Barrier}
    XB -->|Save / Keep Draft / Discard| B
    RB -->|Save / Keep Draft / Discard| E
    P -->|Linked Note Tap + Confirm| LD[Retain Durable Draft -> Browser -> Target Note]
```

### 4.2 Structural Simplifications
- **Attention Banner + Activity & Recovery Hub**: When zero pending shares, unresolved drafts, or staged/interrupted transfers exist, Library Home displays only the user's notebooks. Whenever any operational item exists—or resume reconciliation is in progress—a single high-visibility **Attention Banner** appears at the top of Library Home and opens the tabbed **Activity & Recovery Hub** (`Inbox` | `Drafts` | `Transfers`).
- **Centralized Settings & Legal**: Remove duplicated Theme, Language, and Legal buttons from Browser and Editor AppBars. Place them in a single **Settings & Legal** sheet accessible from Library's top-right icon and from Browser/Editor overflow (`⋯`) menus.
- **No Horizontally Scrolling AppBars**: Every AppBar has at most 1 leading control, 1 title/subtitle block, and 2–3 trailing icon buttons (≥48dp each, ≥8dp gap).

---

## 5. Screen-by-Screen & Sheet-by-Sheet UX Specification

### 5.1 Library Home (`NotebookLibraryScreen`)

**AppBar**: Title `Notebooks` | Trailing: `Activity Hub` icon (with numeric badge when items need attention, subtle spinner during resume reconciliation) + `Settings` icon.

**Body**:
1. **Lifecycle / Stale Banner** (conditional):
   - Shown during foreground resume reconciliation (*"Reconciling background transfers & inbox…"*), when library state is stale (*"Library refresh needed"* + `Refresh` CTA), or when a transfer reservation is active (*"Transfer in progress — notebook opening paused"*).
2. **Attention Banner** (conditional, shown when `inboxCount + draftCount + transferCount > 0`):
   - Concise summary (e.g., *"2 incoming shares · 1 draft needs review · 1 interrupted import"*) with `Review ›` CTA opening the **Activity & Recovery Hub** directly to the highest-priority tab.
3. **Notebook List** (single column on `< 1000dp`; 2-column grid with `maxCardWidth = 420dp` on `>= 1000dp`):
   - Each card displays: monogram/notebook vector icon, display name, sync/storage subtitle (`Local managed` or `WebDAV · <status>`), and trailing `⋯` button.
   - Unavailable notebooks render with a dashed error/warning border, muted title, and concise status (*"Unavailable · Tap for details"*).
   - **Tap Card**: Opens notebook into `NotebookBrowser` (disabled with clear tooltip/caption if busy, stale, closed, or transfer-reserved).
   - **Card `⋯` / Long-Press Menu**: `Open`, `Export…`, `Refresh`.
4. **Empty State** (0 notebooks): Clean vector illustration + 3 direct action cards: *Create Local Notebook*, *Connect WebDAV Notebook*, *Import Notebook*.
5. **Primary FAB**: `+ Add Notebook` opens a 3-option sheet:
   - *Create local notebook* → Name dialog → creates and lists notebook.
   - *Connect WebDAV notebook* → HTTPS URL + Username/Password form → clone/import flow with sealed publication receipt.
   - *Import notebook* → Choose *Notebook Backup ZIP* or *Notebook Folder* (explicitly notes existing notebooks are never overwritten or merged).

**Export Comparison Sheet** (triggered from Notebook `⋯` → `Export…`):
- Explicit upfront disclosures (per `ADR 0006` and `NotebookLibraryScreen`):
  - Exports capture **saved disk content only**; if dirty drafts exist, the user must first decide whether to save or export saved content without unsaved draft text.
  - **Both ZIP formats are unencrypted** — warn users before sharing or saving to external storage.
- Side-by-side / stacked choice cards with concise, scannable bullet lists:
  1. **Notebook Backup (ZIP)**: Includes saved notes, attachments, tags/config, and recycle content. Preserves protected/encrypted items **without decryption** (required when a notebook contains protected content). Excludes unsaved editor text and local sync state.
  2. **Files & Assets (ZIP)**: Preserves raw folder hierarchy and file bytes. Omits notebook identity, tags/config, `vx_notebook`, and recycle data. **Refuses the entire export if the notebook contains protected content**, warns that references to omitted or external data may not resolve, and is explicitly labeled *"Not a full VNote backup"*.

---

### 5.2 Activity & Recovery Hub (Tabbed Sheet from Library)

Replaces the five stacked inline panels previously cluttering Library Home. Only tabs with active items (or recent settled receipts) show badges; users can still inspect any tab.

1. **Inbox Tab (`ShareInboxPanel`)**
   - Lists pending incoming deliveries (file count, byte size, duplicate badge, status) and collapsible settled receipts.
   - Actions per pending delivery: `Import to Folder…` (select managed notebook root or eligible browsed folder + new child folder name), `Continue / Retry` (for `importing` / interrupted records), `Share Original Bytes` (whenever retained bytes exist), `Discard` (confirmation required).
   - Actions per eligible settled receipt with retained bytes (applies to both Activity Hub Inbox and Browser Share Inbox sheet): confirmed **`Import Another Copy`** (per `ADR 0006` — preserves the original settled receipt, creates a fresh pending delivery, and requires a new destination selection before import), confirmed **`Dismiss Duplicate`** (for settled receipts carrying a retained duplicate candidate — preserves the original settled receipt), and **`Share Original Bytes`** wherever retained bytes exist.
   - Footer cleanup actions (each with explicit confirmation): `Forget Settled History` (explicitly warns that forgetting settled history removes duplicate-delivery protection for previously imported shares) and `Clean Up Outgoing Shares` (warns of recipient completion uncertainty and platform-specific cleanup risk).
2. **Drafts Tab (`DraftRecoveryPanel`)**
   - Lists unresolved or quarantined private drafts with notebook/note identity and acknowledged revision.
   - Tapping an item opens an inspection sheet with segmented **Draft** vs **Base** read-only text views + status metadata.
   - Actions: `Restore as New Capture` (after disk revalidation; never overwrites disk automatically), `Export Draft Text`, `Export Raw Journal`, `Keep Disk & Discard Draft` (destructive confirmation). Quarantined/invalid source is never fabricated.
3. **Transfers Tab (Notebook Import, Cohort/Files Staging, Export Staging, Retained Resource Transfers)**
   - Unified list of in-progress, interrupted (e.g., interrupted system picker or backgrounded transfer), or recoverable staging items grouped by type.
   - Each card shows exact lifecycle state, safe actions only: `Cancel` (when safe), `Retry / Resume / Reselect`, `Validate & Import`, `Finish WebDAV Connection Recovery`, `Change Child Folder Name` (cohort eligible stages), `Share` / `Save As` (export staging with external-provider verification warning), `Open Existing Notebook`, or `Discard Staging & Leftovers`.
   - Ambiguous targets remain clearly marked *Quarantined until reconciled*.

---

### 5.3 Notebook Browser (`NotebookBrowser`)

**AppBar**: Leading `‹` (Return to Notebooks) | Title: Notebook display name | Trailing: **Sync Status Pill** (`Off` / `Ready` [configured, not proof of connectivity] / `Synced <timestamp>` [only after a verified saved-snapshot sync] / `Syncing` / `Conflicts (N)` / `Recovery`) + Overflow `⋯` (`Rename Notebook`, `Share Inbox` with badge, `Refresh Folder`, `Settings & Legal`).

**Top Sub-Header**:
1. **Inline Search Bar**: *"Search saved notes or filter by #tag…"* (tapping activates **Notebook-Wide Search Mode**).
2. **Interactive Breadcrumbs**: Horizontally scrollable trail (`Root › Folder A › Subfolder B`). Tapping any segment navigates directly; system back closes Search first, then navigates to parent folder (does not pop from notebook root).

**Folder & Note List**:
- Folders listed cleanly with vector folder icon + name + trailing `⋯`.
- Notes listed with file-type icon (Markdown vs plain text), title, assigned tag chips (compact), and trailing `⋯`.
- Missing, encrypted, or unsupported entries display distinct non-color-only badges (`Missing`, `Encrypted`, `Unsupported`) and open an informational sheet on tap.
- Refresh/mutation banners: If a structural mutation succeeded but refresh failed, display a clear stale-data banner (*"Action applied, but folder list could not refresh — tap Refresh"*); never imply rollback.

**Item Action Sheet (`⋯` or Long-Press)**:
- **Note**: `Edit Tags`, `Rename`, `Move to Folder…`, `Delete`.
- **Folder**: `Rename`, `Move to Folder…`, `Delete`.
- **Move Folder Picker**: Drill-down folder selector that excludes and disables the source folder and all descendants.
- **Tag Editor Sheet**: Shows currently assigned chips at top (including undefined existing assignments if present), filterable checklist of notebook tag definitions below, and an inline `+ Create tag "<query>"` action (honors separate tag creation before `Save` commits assignment). Handles stale snapshots with `Reload`.
- **Delete Confirmation Sheet**: Structured warning box: *"Core recycling may fall back to permanent deletion. There is no mobile undo or restore."*

**Notebook-Wide Search Mode** *(distinct from in-note find)*:
- Scope caption: *"Searches saved Markdown and plain-text notes across this notebook (excludes unsaved editor input)."*
- Controls: Search input, `Aa` case-sensitivity toggle, Submit/Cancel/Clear, and horizontally scrollable **Tag Filter Chips** (async-loaded with inline `Retry` chip on failure).
- Results: Card per match showing note title, parent folder path, line number, and snippet. Explicitly displays `No matches`, `Results limited`, `Skipped notes` count, and error states. Tapping a result opens that note directly.

**Bottom Dual Action Pill** (safe-area padded):
- Secondary: `+ Folder / Import` → opens sheet (`New Folder`, `Import Files`, `Import Files ZIP`, `Import Folder` — concisely explaining new child folder creation, preserved paths/bytes, generated node IDs, and no VNote-ID rewrite).
- Primary: `+ New Note` → Name dialog → creates and opens note.

---

### 5.4 Note Editor & Isolated Preview (`NotebookEditor` & `NotebookPreview`)

**AppBar**:
- Leading `‹` (routes through Exit Barrier if dirty).
- Title: Note filename + **Durability Subtitle Pill** (`Saved` · `Draft safe` · `Unsaved` / `Saving…` · `Error`). Tapping the subtitle opens the **Document Info & Revisions** popover (`Received`, `Draft`, `Saved` revision numbers, autosave status, line endings, and sync status).
- Trailing (max 3 icon buttons on compact viewports `< 600dp` so title retains legible width down to `320dp`):
  - **Mode Toggle icon** (`visibility_outlined` / `edit_outlined` — Markdown notes only; hidden for plain text). On wide editor panes (`>= 1000dp`, nominal viewport `>= 1320dp`), expands to a 3-mode selector (`Edit` / `Split` / `Preview`, requiring Phase 4 extension of `AdaptiveEditorPanes` from boolean `showPreview`).
  - **Resources icon** (`attach_file_outlined`, opens Resources & Attachments sheet).
  - **Overflow `⋯`** (`more_vert`): `Find in Note` (`search_outlined`, Phase 4 v1 requirement — read-only match highlighting & next/prev navigation, Find-and-Replace out of scope), `Save Now`, `Reopen Note`, `WebDAV Sync`, `Document Info`, `Settings & Legal`. (Keeping `Find in Note` in Overflow preserves the global 3-trailing-icon AppBar cap across all viewports.)

**Canvas (`AdaptiveEditorPanes`)**:
- Source (CodeMirror WebView) and Preview (native isolated viewer) always remain in fixed `Stack`/`Offstage` slots.
- **Capability-Gated & Faulted Surface States** (`ADR 0004`, `editor_session.dart`, `notebook_session.dart`):
  - **Preview Unavailable (Editor Functioning):** Keep Source editing active and replace only the Preview pane with an explicit *Preview Unavailable* card (no permissive WebView fallback). Standard exit/retention barriers (`Save`, `Keep Draft`, `Discard`) remain available because `canFlushSource` is true.
  - **Transient Busy States (Loading / Flushing / Saving / Closing):** When `canFlushSource` is temporarily false solely because an ordinary load, flush, save, or close is in progress (`editor_session.dart`), disable dependent actions with calm in-progress feedback—never present fault, discard, or restart guidance.
  - **Editor Transport Unavailable / Faulted:** When native policy proof fails or the editor transport is genuinely faulted/uncontrollable, never offer `Keep Draft` (quiescence cannot complete) and never imply unreceived input was retained. Render an **Unavailable / Faulted Editor Card** offering only valid paths: `Copy Received Source` (if loaded), valid recovery/retry actions, explicit **Failed-View Discard** where permitted (`notebook_session.dart`), and restart guidance to inspect any previously durable private drafts under Library → Drafts.

**Keyboard-Docked Bottom Accessory Bar** (Source mode, rises smoothly with `viewInsets.bottom`):
- Height `48dp`, touch targets `>= 44×44pt / 48×48dp`, `8dp` gaps.
- **Left pinned**: `Undo` (`undo_outlined`), `Redo` (`redo_outlined`).
- **Center scrollable** *(Markdown notes only; hidden for plain-text notes)*:
  - `H` (Heading `H1`–`H6` popover), `B` (Bold), `I` (Italic), `` ` `` (Inline Code), `</>` (Code Block), `”` (Quote), Bullet List (`format_list_bulleted`), Numbered List (`format_list_numbered`), Task List (`check_box_outlined`), Insert Link (`link_outlined` — dialog for relative note, `#heading`, or `https://`), Insert Image/Attachment (`image_outlined` — opens Resources sheet).
- **Right pinned**: `Save` pill (accent-filled when unwritten changes exist; muted outline when clean).

**Isolated Markdown Preview (`NotebookPreview`)**:
- Compact read-only status strip: `Read-only · Rev N` + `Refresh` button + preparation progress/error banner.
- Reading typography: `Atkinson Hyperlegible` / system sans, `65ch` max measure on wide panes.
- **Link Navigation** (`ADR 0004`):
  - Same-note `#fragment` → smooth in-place scroll.
  - Linked note → confirmation sheet (*"Keep draft & open `<target>`?"*) → verifies notebook identity → closes preview → retains durable draft → returns through browser → opens linked note.
  - External URL → confirmation sheet displaying the **safely formatted, validated destination origin** plus an explicit unencrypted `HTTP` warning when applicable → opens external browser.
  - Attachment link → confirmation sheet explicitly disclosing that **another application or external provider will receive a copy of the attachment bytes** before export.
**Dirty Exit / Reopen Barrier Sheet** (replaces cramped dialog):
- Clean sheet listing current durability state + 4 explicit actions:
  1. **Save & Close** (Primary CTA)
  2. **Keep Private Draft & Close** (Secondary)
  3. **Discard Unsaved Changes** (Destructive, separated)
  4. **Cancel**

**Editor Failure, Resync & `restartRequired` Recovery Card**:
- Anchored cleanly over the editor surface when a WebView crash, timeout, save conflict, or close failure occurs.
- Offers exact valid recovery actions only: `Retry Open`, `Recover Editor View`, `Retry Save / Reconcile`, `Copy Received Source`, or **Resync Choice** (comparing *Received Source* vs *Live Editor Source*, noting the unchosen copy is retained as recovery evidence).
- When `restartRequired` is true: prioritizes **Copy Received Source** and restart instruction, removing all unsafe save/reopen/recovery/close buttons.

---

### 5.5 Contextual Sheets

1. **Resources & Attachments Sheet (`ResourcePanel`)**
   - Top bar: `+ Add Image` (Markdown only) and `+ Add File`.
   - Grouped into **Tracked Attachments** and **Unindexed Assets**, showing byte size and missing-file status.
   - **Insertion Eligibility & Guards**: Each row shows a 1-tap `Insert` primary button **only when eligible** (file exists on disk, no blocking transfer is in-flight, and no unresolved resource intent/quarantine blocks insertion); missing files disable `Insert` and surface status/recovery instead. Image insertion (`Insert as Image`) is restricted to Markdown notes; plain-text notes only expose `Insert as Link` where permitted. Inserting encodes validated relative URL segments at the current cursor and explicitly separates committed file changes from subsequent source insertion (if cursor is stale, the already-published asset remains available for reuse).
   - Row `⋯` menu: `Insert as Link`, `Insert as Image` (Markdown only), `Save As / Export`, `Track` / `Untrack (keep file)`, `Rename` (tracked only), `Remove File` (confirmation warning that links may break, source is not rewritten, recycle may fail, and no restore exists).
   - **Transaction / Recovery Banner** (when active/ambiguous/failed): `Cancel Transfer` (shown whenever cancellation is supported by the active transaction), `Inspect`, `Refresh`, `Retry / Recover`, `Share Retained Copy`, `Discard Private Staging`, `Abandon Recovery Record` (explicitly states live files remain untouched). Busy transactions block sheet dismiss while keeping `Cancel Transfer` reachable when supported.
2. **WebDAV Sync Sheet (`NotebookSyncPanel`)**
   - Top Status Card: Human-readable status badge (`Off`, `Ready`, `Queued`, `Conflicts (N)`, `Recovery Needed`, `Unsupported Backend`, `Invalid Endpoint`, `Missing/Unknown Credentials`, `Unregistered Config`, `Orphan Cleanup`) plus **localized active operation-phase progress** while running (`Staging` → `Network` → `Reserving` → `Applying` → `Refreshing` → `Settling`, including cancellation/reconciliation feedback per `notebook_sync.dart`), last successful saved-snapshot sync timestamp (when available), explicit note *"Configured is not proof of connectivity; sync captures saved files only"*, and primary `Sync Now` / `Cancel Sync` + `Refresh Status` buttons.
   - **Conflicts Section** (shown first when `conflicts > 0`): Compact cards with path, conflict type, pagination (100/page), and 1-tap **selection pills** (`Keep Local`, `Keep Remote`, and `Keep Both` only when capability-supported). Selections accumulate across pages and submit via a sticky footer CTA **`Resolve Selected (N)`** (`Clear Selection` secondary). Partially successful batches explicitly display **per-file failure messages** on unresolved conflict cards while removing succeeded items; stale owner-generation choices are cleared automatically.
   - **Connection & Settings Accordion** (expanded on initial setup; collapsed once configured):
     - Canonical `https://` endpoint, Username, Password (obscured, cleared on submit/dispose, autofill-compatible; stored secrets never displayed), Foreground Auto-Sync toggle (*"Runs in foreground only — no guaranteed background sync"*).
     - Actions: `Enable / Update Connection` (endpoint change requires baseline-retirement confirmation), `Update Credentials`, `Recover Sync`, `Disable Sync` (confirmation noting local & remote notebooks remain intact).
3. **Share Inbox Sheet (`ShareInboxPanel` from Browser)**
   - Same delivery/receipt experience as the Activity Hub's Inbox tab (including confirmed `Import Another Copy`, confirmed `Dismiss Duplicate` on eligible settled receipts, and `Share Original Bytes` wherever retained bytes exist), with pre-selected destination context for the currently browsed folder.
   - **Distinct Gating Banners** (matching `share_inbox_panel.dart` & `notebook_library.dart`, while keeping eligible `Continue Import` actions available):
     - *Open Editor*: *"Close the open note to import incoming shares."*
     - *Active Transfer*: *"Wait for the current transfer to finish before starting a new import."*
     - *Retained Transfer Needing Recovery*: *"Return to Notebooks → Activity Hub (Transfers) to recover or discard the retained transfer first."*
4. **Settings & Legal Sheet (`LicenseSheet` + Theme/Locale)**
   - **Appearance**: `System` / `Light` / `Dark` / `High Contrast`.
   - **Language**: `System` / `English` / `简体中文`.
   - **Legal & Open Source Notices**: Bundled LGPL/GPL terms, CodeMirror editor notices, native `vxcore` & dependency notices, and Flutter/plugin licenses page (handles asset-load errors cleanly).

---

## 6. Nested Adaptive Layout Strategy (`AdaptiveWorkspace` + `AdaptiveEditorPanes`)

`apps/vnote_mobile/lib/app/adaptive_workspace.dart` evaluates two nested breakpoints (`workspaceWideBreakpoint = 1000dp`):
1. `AdaptiveWorkspace` shows the `320dp` **read-only context rail** when `viewportWidth >= 1000dp`.
2. `AdaptiveEditorPanes` splits Source and Preview side-by-side when its **own available width** `>= 1000dp`.

Because the context rail reserves `320dp`, the exact viewport matrix is:

| Viewport Width | Workspace Context Rail (`320dp`, Read-Only) | Library Layout | Browser Layout | Editor Pane Width & Layout |
|---|---|---|---|---|
| `320dp – 999dp` (e.g., `375dp`, `999dp`) | Hidden (`Offstage`) | Single-column cards | Full-width list | `320–999dp` → Single pane (`Edit` or `Preview` toggle) |
| `1000dp – 1319dp` (e.g., `1000dp`, `1319dp`) | Visible (`320dp` read-only summary: active owner notice, notebook/note metadata, sync status) | 2-column grid (max `420dp`/card) | Centered list (max `840dp`) | `680–999dp` → Single pane (`Edit` or `Preview` toggle; cannot split yet) |
| `>= 1320dp` (nominal when insets don't reduce editor width; e.g., `1320dp`, `1440dp`) | Visible (`320dp` read-only summary) | 2-column grid | Centered list (max `840dp`) | `>= 1000dp` → **True Split View** (`Edit` \| `Split` \| `Preview` via Phase 4 3-mode state) inside fixed `Stack` slots |

Every breakpoint transition (`999 ↔ 1000` and `1319 ↔ 1320`) must preserve platform-view identity without reparenting WebView or Preview children.

---

## 7. Capability-to-Screen Traceability Matrix

| VNote Capability (`apps/vnote_mobile`) | Redesigned Surface | Scope Status | Notes / Restrictions |
|---|---|---|---|
| Notebook list, create, open, refresh, unavailable state | Library Home | Implemented → Redesigned | Gated by stale/busy/transfer reservation |
| Notebook export (Backup ZIP vs Files & Assets ZIP) | Library → Card `⋯` → Export Sheet | Implemented → Redesigned | Saved content only; explicit comparison |
| Notebook import (Backup ZIP / Folder) & WebDAV Connect | Library → `+ Add Notebook` Sheet | Implemented → Redesigned | Never overwrites/merges existing notebooks |
| Share Inbox (pending deliveries, duplicate, `Import Another Copy`, settled, cleanup) | Activity Hub (`Inbox`) & Browser Sheet | Implemented → Redesigned | Distinct open-note vs transfer-reservation banners; resume-reconciled |
| Draft Recovery (inspect draft/base, restore, export, discard) | Activity Hub (`Drafts`) | Implemented → Redesigned | Never overwrites disk automatically |
| Transfer Staging (notebook/cohort/export/resource recovery) | Activity Hub (`Transfers`) | Implemented → Redesigned | Preserves reservations across lifecycle |
| Folder navigation, create note/folder, rename, move, delete | Notebook Browser + Item Sheet | Implemented → Redesigned | Move excludes descendants; permanent-delete warning |
| Import files / files ZIP / folder into new child folder | Browser → `+ Folder / Import` Sheet | Implemented → Redesigned | Preserves paths/bytes; generates node IDs |
| Notebook-wide search (case sensitivity, tag filter, snippets) | Browser → Inline Search Mode | Implemented → Redesigned | Saved notes only; distinct from in-note find |
| Tag definitions, create tag, assign/unassign tags | Browser → Tag Editor Sheet | Implemented → Redesigned | Create + Save remain separate core ops |
| Markdown editing, undo/redo, formatting, link dialog | Note Editor + Keyboard Accessory Bar | Implemented → Redesigned | Formatting & preview hidden for plain text |
| Plain-text editing (no Markdown parser) | Note Editor (Minimal Bar) | Implemented → Redesigned | Fixed by core load envelope |
| Durability watermarks, Save now, Reopen, Dirty Exit Barrier | Editor Status Pill + Exit Sheet | Implemented → Redesigned | 3-state honest durability; `restartRequired` path |
| Isolated Markdown Preview & link/attachment confirmation | Editor Mode Toggle + Preview Pane | Implemented → Redesigned | Capability-gated (`ADR 0004`); fixed slots |
| Resources (tracked/unindexed, add, insert, rename, remove) | Editor → Resources Sheet | Implemented → Redesigned | Busy transaction blocks dismiss |
| WebDAV Sync setup, credentials, auto-sync, paginated conflicts | Browser/Editor Sync Pill → Sync Sheet | Implemented → Redesigned | Foreground-only; endpoint-change confirmation |
| Theme (Light/Dark/HC), Language (`en`/`zh_CN`), Legal notices | Unified Settings & Legal Sheet | Implemented → Redesigned | Consolidated from 3 duplicated AppBars |
| In-note search (find & next/prev within active note) | Editor AppBar → Find Bar | Required by v1 contract (new UI) | Required by `docs/mobile-client-plan.md`; scheduled for Phase 4 |
| In-note find-and-replace, custom note sorting, offline full-text index | *Out of scope for UX redesign* | Excluded from v1 | Not required by v1 contract unless separately approved |

---

## 8. Accessibility, Localization & Quality Requirements

- **Contrast**: ≥4.5:1 for all normal text and ≥3:1 for icons/control borders in Light, Dark, and High-Contrast themes independently.
- **Touch & Focus**: ≥44pt (iOS) / ≥48dp (Android) hit areas, ≥8dp spacing, logical screen-reader focus order, descriptive `Semantics` labels on all icon buttons, decorative icons wrapped in `ExcludeSemantics`.
- **Dynamic Type & Reduced Motion**: Layouts reflow cleanly up to `2.0x` text scale; animations honor `MediaQuery.disableAnimations`.
- **Localization**: Full parity across `app_en.arb` and `app_zh.arb` (System / English / 简体中文); avoid fixed-width pills or buttons that clip longer translated labels.
- **No Gesture Conflicts**: Avoid horizontal edge-swipes on list rows so iOS swipe-back and Android predictive back work reliably.

---

## 9. Phased Flutter Implementation Roadmap

To keep diffs minimal, testable, and reviewable, implementation will proceed in four incremental phases:

1. **Phase 1 — Theme Tokens, App Shell & Unified Settings Sheet**
   - Implement semantic `ThemeData` / `ThemeExtension` mapped from `design-system/vnote-mobile/tokens.json` (Light, Dark, High-Contrast).
   - Introduce unified `SettingsSheet` (Theme, Language, Legal Notices) and remove duplicated AppBar controls.
   - Verify `AdaptiveWorkspace` and `AdaptiveEditorPanes` invariants at `999dp`, `1000dp`, `1319dp`, and `1320dp`.
2. **Phase 2 — Library Home & Activity/Recovery Hub**
   - Refactor `NotebookLibraryScreen` into clean Notebook Cards + conditional Attention Banner + `+ Add Notebook` sheet + Export comparison sheet.
   - Move `ShareInboxPanel`, `DraftRecoveryPanel`, and import/export/cohort/resource staging into the tabbed `ActivityRecoveryHub` sheet.
   - Update `notebook_library_test.dart`, `share_inbox_test.dart`, and transfer tests.
3. **Phase 3 — Notebook Browser, Breadcrumbs & Unified Search/Tags**
   - Replace raw path + Root/Up with interactive scrollable breadcrumbs.
   - Consolidate entry menus into clean bottom sheets (`ItemActionSheet`, streamlined `TagEditorSheet`, structured `DeleteConfirmationSheet`).
   - Refactor inline Search & Tag Filter mode and dual bottom action pill (`+ New Note` / `+ Folder / Import`).
   - Update `notebook_workspace_test.dart`.
4. **Phase 4 — Editor Canvas, Keyboard Accessory Bar, Preview, In-Note Find & Contextual Sheets**
   - Move Markdown formatting controls into the keyboard-docked bottom accessory bar (hidden for plain text).
   - Extend `AdaptiveEditorPanes` from boolean `showPreview` to a 3-mode state (`Edit` / `Split` / `Preview`) while keeping fixed `Stack`/`Offstage` slots, and add v1 **In-Note Find** bar.
   - Implement honest 3-state durability status pill + Document Info popover + 4-way Dirty Exit Barrier sheet + distinct Reopen / Linked-Note Draft Retention flows + capability-gated unavailable surface card.
   - Polish `ResourcePanel` (eligibility-guarded `Insert`, `Cancel Transfer`, grouped sections) and `NotebookSyncPanel` (top status card with saved-snapshot timestamp, paginated selection + `Resolve Selected (N)` batch submit with per-file error display, collapsible connection accordion).
   - Update `editor_session_test.dart`, `resource_transfer_test.dart`, and `sync_integration_test.dart`.

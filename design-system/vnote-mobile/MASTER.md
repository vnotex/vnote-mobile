# Design System Master File — VNote Mobile

> **LOGIC:** When building a specific screen or sheet, first check `design-system/vnote-mobile/pages/[page-name].md`.
> If that file exists, its rules **override** this Master file.
> Otherwise, strictly follow the rules below and `design-system/vnote-mobile/tokens.json`.

---

**Project:** VNote Mobile (`apps/vnote_mobile`, Flutter Material 3)
**Category:** Knowledge Base / Markdown Note-Taking Mobile App
**Style:** Minimalism & Swiss Style — calm, editorial, content-first, high contrast, crisp 1dp borders over heavy shadows
**Token File:** `design-system/vnote-mobile/tokens.json` (W3C DTCG 2025.10)
**Design Dials:** Variance 4/10 (Balanced / Modern) | Motion 5/10 (Standard) | Density 6/10 (Standard)
**UX Specification:** [`docs/ux-redesign.md`](../../docs/ux-redesign.md)

---

## 1. Semantic Color Tokens (Light, Dark & High-Contrast)

Every color must be resolved via `Theme.of(context).colorScheme` or a `ThemeExtension` mapped from `tokens.json` — never hardcoded per-screen hex values. All normal text pairs target **≥4.5:1** contrast; icons and control borders target **≥3:1**.

| Semantic Role | Light (`color.light.*`) | Dark (`color.dark.*`) | Usage |
|---|---|---|---|
| `background` | `#F8FAFC` | `#0F172A` | App canvas / scaffold background |
| `foreground` | `#1E293B` | `#F8FAFC` | Primary text, headings |
| `card` | `#FFFFFF` | `#1E293B` | Elevated surfaces, notebook cards, bottom sheets |
| `card-foreground` | `#1E293B` | `#F8FAFC` | Card primary text |
| `muted` | `#EAEFF3` | `#273449` | Search bar fill, subtle chips, secondary pills |
| `muted-foreground` | `#475569` | `#CBD5E1` | Secondary metadata, timestamps, breadcrumbs |
| `border` | `#E2E8F0` | `#334155` | Subtle decorative 1dp dividers and card hairlines |
| `control-border` | `#77869B` | `#718198` | Meaningful interactive control outlines (inputs, outlined buttons, checkboxes; ≥3:1 against canvas & card) |
| `primary` | `#475569` | `#94A3B8` | Neutral slate structural emphasis |
| `on-primary` | `#FFFFFF` | `#0F172A` | Text/icon on `primary` |
| `accent` | `#2563EB` | `#60A5FA` | Primary CTAs, active tabs, links, in-flight indicator |
| `on-accent` | `#FFFFFF` | `#0F172A` | Text/icon on `accent` |
| `success` | `#047857` | `#34D399` | Disk-saved durability, synced status |
| `warning` | `#B45309` | `#FBBF24` | Draft-safe (unwritten to disk), attention banners, encrypted/HTTP caution |
| `destructive` | `#DC2626` | `#F87171` | Permanent delete, discard changes, sync/recovery error |

**High-Contrast Overrides** (paired with Flutter `highContrastTheme` / `highContrastDarkTheme`):
- Light HC: `#FFFFFF` background, `#000000` ink, `#003EB8` accent, `#0F172A` 1.5dp borders.
- Dark HC: `#000000` background, `#FFFFFF` ink, `#93C5FD` accent, `#E2E8F0` 1.5dp borders.

**Durability Watermark Semantics** (`semantic.durability.*`):
- Never use color alone — always pair the status dot with a concise text label:
  - `Saved` (`success`) — committed to notebook disk.
  - `Draft safe` (`warning`) — private draft journal is durable, not yet saved to notebook disk.
  - `Unsaved` / `Saving…` (`accent`) — volatile or in-flight write.
  - `Recovery needed` / `Error` (`destructive`) — explicit user action required.

---

## 2. Typography

- **UI Chrome (`font.ui`)**: Platform system sans (`SF Pro` on iOS, `Roboto` on Android) with `FontFeature.tabularFigures()` for revision numbers, byte counts, and badge counts.
- **Preview Reading (`font.reading`)**: `Atkinson Hyperlegible` (bundled or fallback to system sans) for high-legibility long-form reading; max line measure `65ch` on tablet/landscape.
- **Markdown / Plain-Text Source (`font.mono`)**: `JetBrains Mono` / platform monospace, base `16sp`, line-height `1.5`.
- **Dynamic Type / Text Scaling**: All UI layouts must support `MediaQuery.textScalerOf(context)` up to `2.0x` without clipping or horizontal overflow; never fix text container heights.

| Role | Size | Weight | Line Height |
|---|---|---|---|
| Screen Title | 20–22sp | 700 | 1.25 |
| Section / Sheet Title | 17sp | 600 | 1.3 |
| Card / Row Title | 15sp | 600 | 1.35 |
| Body / Editor Base | 16sp | 400 | 1.5 |
| Metadata / Breadcrumb | 12–13sp | 400–500 | 1.35 |
| Chip / Badge | 12sp | 600 | 1.2 |

---

## 3. Spacing, Touch Targets, Radii & Adaptive Breakpoints

### Spacing Rhythm (`space.*`, 4/8dp grid)
- `xs = 4dp` (tight icon-to-label gaps)
- `sm = 8dp` (minimum gap between adjacent touch targets, chip spacing)
- `md = 16dp` (standard screen horizontal inset on phone, card padding)
- `lg = 24dp` (section separation, sheet vertical padding)
- `xl = 32dp` (empty-state spacing, wide-screen gutters)
- `2xl = 48dp` / `3xl = 64dp` (bottom scroll clearance above FABs / docked bars)

### Touch Targets & Radii
- **Touch targets**: minimum **44pt on iOS** (`touch.min-ios`) and **48dp on Android** (`touch.min-android`); expand hit areas (`MaterialTapTargetSize.padded` + `BoxConstraints(minWidth: 48, minHeight: 48)`) when visual icons are 20–24dp.
- **Target spacing**: minimum **8dp** (`touch.gap-min`) between adjacent tappable controls.
- **Radii**: `sm = 8dp` (buttons, inputs, chips), `md = 12dp` (banners, list tiles, search bar), `lg = 16dp` (cards, modal bottom sheets), `pill = 999dp` (status pills, FABs).
- **Safe Areas**: Every screen header, bottom bar, docked keyboard toolbar, and modal sheet must apply `SafeArea` / `MediaQuery.viewPaddingOf(context)` + `viewInsetsOf(context)` so nothing collides with notches, status bars, home indicators, or soft keyboards.

### Nested Adaptive Breakpoints (`layout.*`)
Matches `apps/vnote_mobile/lib/app/adaptive_workspace.dart`:
- **Minimum viewport width**: `320dp` (`min-viewport`).
- **Workspace context rail**: shown when viewport width `>= 1000dp` (`workspace-wide-breakpoint`), reserving `320dp` (`context-rail-width`) for the **read-only informational context pane**.
- **Editor split view** (`AdaptiveEditorPanes`): splits Source and Preview side-by-side only when the **editor's own available width** `>= 1000dp`. Because the workspace rail reserves `320dp`, `1320dp` (`editor-split-viewport-min`) is the nominal viewport threshold when horizontal insets do not reduce the editor's available width. Between `1000dp` and `1319dp` (or whenever editor pane width `< 1000dp`), the context rail is visible while the editor remains single-pane (`Edit` or `Preview`) inside fixed `Stack` slots.

---

## 4. Flutter Component & Interaction Standards

- **Icons**: Single consistent outlined vector icon family (Material Symbols Rounded / Material Outlined). **Zero emojis** as structural icons. Every icon-only button requires `Semantics(label: ...)` / `tooltip`. Decorative icons adjacent to visible labels must use `ExcludeSemantics`.
- **No Horizontally-Scrolling AppBars**: AppBars contain at most 1 leading control, 1 title/subtitle, and 2–3 trailing icon buttons. Secondary actions live in bottom sheets or overflow menus (`⋯`).
- **Gesture Safety**: Avoid full-screen horizontal swipes that conflict with iOS edge-back and Android predictive-back gestures. Use tap, `⋯` overflow, and long-press for row actions; provide button alternatives for every gesture.
- **Feedback & Motion (`motion.*`)**:
  - Press feedback: `100ms` ripple/opacity/tint without layout-shifting scale transforms.
  - Standard transitions: `200ms` `Curves.easeOutCubic`.
  - Bottom sheets: `250ms` enter / `180ms` exit (`exit faster than enter`).
  - Reduced motion: check `MediaQuery.disableAnimationsOf(context)` and snap immediately when enabled.
- **Forms & Credentials**:
  - Visible label paired with every input (never placeholder-only).
  - Inline error text directly beneath the failing field.
  - Password/WebDAV credential fields support paste and platform autofill/password managers (`AutofillHints.username`, `AutofillHints.password`) and clear controller buffers on dispose/submit.
- **Bottom Sheets**: Prefer `DraggableScrollableSheet` with a visible drag handle (`36×4dp`, `border` color), sticky header with close button, scrollable body, and safe-area-padded sticky footer for primary CTAs.

---

## 5. Anti-Patterns (Forbidden)

- Emojis used as navigation, status, or action icons.
- Horizontally scrolling 144px AppBar action strips that hide controls on narrow phones.
- Stacking recovery, share-inbox, import, export, and transfer cards above the notebook list when idle.
- Presenting `Received` or `Draft safe` as `Saved` to disk, or silently saving/discarding on back navigation.
- Creating a second live catalog or reparenting WebView/Preview platform views across breakpoint changes.
- Reusing light-mode gray hex values in dark mode without verifying ≥4.5:1 text contrast.
- Relying on color alone to convey sync, durability, encryption, or error state.

---

## 6. Pre-Delivery Checklist (Mobile Flutter)

Before merging any UI implementation phase:
- [ ] All colors come from semantic `ThemeData` / `tokens.json` (no ad-hoc hex in feature widgets).
- [ ] Light, Dark, and High-Contrast themes tested independently; text contrast ≥4.5:1, icons/borders ≥3:1.
- [ ] Touch targets ≥44pt (iOS) / ≥48dp (Android) with ≥8dp gaps; zero emoji icons.
- [ ] `SafeArea` and keyboard `viewInsets` verified on small phone (`375px`), large phone, and landscape.
- [ ] Adaptive breakpoints tested at `999dp`, `1000dp`, `1319dp`, and `1320dp` without reparenting WebView/Preview slots.
- [ ] `MediaQuery.disableAnimations` (reduced motion) and `2.0x` text scaling verified without clipping.
- [ ] Screen reader focus order matches visual order; icon buttons have accessible labels; decorative icons excluded.
- [ ] All destructive warnings, capability-gated states, and durability barriers remain explicit and unbypassable.

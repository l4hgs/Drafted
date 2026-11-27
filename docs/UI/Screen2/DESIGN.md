---
name: Pastel Tactile Editorial
colors:
  surface: '#fcf9f0'
  surface-dim: '#dcdad1'
  surface-bright: '#fcf9f0'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f6f3ea'
  surface-container: '#f1eee5'
  surface-container-high: '#ebe8df'
  surface-container-highest: '#e5e2da'
  on-surface: '#1c1c17'
  on-surface-variant: '#444748'
  inverse-surface: '#31312b'
  inverse-on-surface: '#f3f1e8'
  outline: '#747878'
  outline-variant: '#c4c7c7'
  surface-tint: '#5f5e5e'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#1c1b1b'
  on-primary-container: '#858383'
  inverse-primary: '#c8c6c5'
  secondary: '#695f23'
  on-secondary: '#ffffff'
  secondary-container: '#efe097'
  on-secondary-container: '#6d6327'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#330e21'
  on-tertiary-container: '#aa748a'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#e5e2e1'
  primary-fixed-dim: '#c8c6c5'
  on-primary-fixed: '#1c1b1b'
  on-primary-fixed-variant: '#474746'
  secondary-fixed: '#f2e399'
  secondary-fixed-dim: '#d5c780'
  on-secondary-fixed: '#211c00'
  on-secondary-fixed-variant: '#50470c'
  tertiary-fixed: '#ffd8e6'
  tertiary-fixed-dim: '#f3b6ce'
  on-tertiary-fixed: '#330e21'
  on-tertiary-fixed-variant: '#66394d'
  background: '#fcf9f0'
  on-background: '#1c1c17'
  surface-variant: '#e5e2da'
typography:
  display-hero:
    fontFamily: Epilogue
    fontSize: 44px
    fontWeight: '700'
    lineHeight: 48px
    letterSpacing: -0.03em
  display-hero-mobile:
    fontFamily: Epilogue
    fontSize: 34px
    fontWeight: '700'
    lineHeight: 38px
    letterSpacing: -0.025em
  headline-lg:
    fontFamily: Epilogue
    fontSize: 30px
    fontWeight: '600'
    lineHeight: 36px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Epilogue
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 30px
    letterSpacing: -0.02em
  headline-editorial-italic:
    fontFamily: Epilogue
    fontSize: 28px
    fontWeight: '400'
    lineHeight: 34px
    letterSpacing: -0.01em
  title-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '700'
    lineHeight: 24px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 24px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '500'
    lineHeight: 20px
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 13px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.01em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '700'
    lineHeight: 14px
    letterSpacing: 0.02em
rounded:
  sm: 0.5rem
  DEFAULT: 1rem
  md: 1.5rem
  lg: 2rem
  xl: 3rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-tablet: 1.25rem
  gutter-desktop: 1.5rem
  margin: 1.25rem
  margin-tablet: 2rem
  margin-desktop: 3rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2.25rem
---

## Brand & Style

This design system pairs the tactile intimacy of printed indie magazines and stationery with high-polish mobile interaction design. It is built for lifestyle, social curation, events, and creative discovery apps that reject cold, corporate minimalism in favor of warmth, playful charm, and distinct personality.

The aesthetic philosophy draws on tactile paper goods, soft color-blocked surfaces, and bold modern typography:
- **Warmth over Clinical Neutrals**: Surfaces are grounded in rich vanilla cream, soft buttery yellows, dusty blush, sage green, and airy periwinkle.
- **Expressive Contrasts**: Deep charcoal ink grounds the pastel palette, giving punchy hierarchy through solid pill buttons, stark typography, and floating dock bars.
- **Organic Geometry**: Perfectly rounded capsules live comfortably alongside tilt-angled sticky cards, wavy stamps, and playful blobs, creating an inviting, hand-crafted rhythm.

## Colors

The palette operates on a modular "color-room" logic: full screens or major card clusters adopt one primary pastel identity while retaining global charcoal mechanics.

### Palette Architecture
- **Primary Ink (`#1A1A1A`)**: Soft charcoal/licorice for headlines, tactile action pills, icon glyphs, and bottom navigation bars. Avoid harsh `#000000`.
- **Vanilla Base (`#FAF7EE` / `#F9F5EC`)**: The foundational canvas color mimicking premium untreated book stock.
- **Buttery Pastels**:
  - Yellow Tone (`#FCEDA2`, accent `#FDF3A7`): Optimistic daytime mood, primary feature highlights, and hero panels.
  - Dusty Blush (`#F2B5CD`, accent `#F8C6D8`): Event details, social highlights, and intimate interactive badges.
  - Sage Matcha (`#A6C285`, accent `#BDD39B`): Secondary card decks, status chips, lists, and serene structural segments.
  - Periwinkle Sky (`#9BB7E2`, accent `#ADC6EB`): Informational chips, secondary geometric floating objects, and badges.
- **Subtle Surface Tint (`#F0EAD6`)**: Used for muted pill backgrounds, search bars, and soft nested container dividers.

## Typography

The type pairing merges the architectural editorial flair of **Epilogue** with the warm, human legibility of **Plus Jakarta Sans**.

- **Editorial Rhythm**: Headlines intentionally combine standard weights with cursive or light italics within the same block (e.g., "Activities *just for your* taste") to create an expressive, print-like cadence.
- **Microcopy Discipline**: Labels, tab bars, tags, and small timestamps rely on bold, generous tracked sans-serif forms for immediate glanceability against soft pastel fills.

## Layout & Spacing

Layouts follow a breathable 4-column structure on mobile, scaling to 8 columns on tablet and 12 columns on desktop. Content rests inside spacious pastel zones and floating pill capsules.

- **Edge Margins**: 20px (`1.25rem`) horizontal margins on mobile provide edge clearance for thumb gestures while floating pills and bottom docks remain detached from the frame.
- **Rhythmic Stacking**: Vertical gaps between card layers and groups default to `space-md` (16px), expanding to `space-xl` (36px) between major editorial sections.
- **Floating Overlays**: Pill-shaped bottom navigation bars and floating circular action buttons sit anchored 16px to 24px above viewport bottoms, leaving the canvas background subtly visible beneath.

## Elevation & Depth

This system avoids realistic drop shadows or heavy blur layers. Depth is constructed through **tonal paper layering and low-altitude ambient contacts**:

- **Tonal Stacking**: Depth is achieved primarily by placing high-saturation or deeper pastel cards over warm vanilla backgrounds, or layering pale pill elements inside colored section panels.
- **Paper Contact Shadow**: Elevated interactive elements (such as bottom dock islands and floating action buttons) use an ultra-diffused, warm shadow: `0 8px 24px -4px rgba(26, 26, 26, 0.08)`.
- **Flat Cut-Outs**: Stickers, tilted cards, and category labels sit flat against parent surfaces, relying on silhouette contrast and color shifts rather than elevation to signify clickability.

## Shapes

The shape system is built on exaggerated pill curvatures and playful organic geometries:

- **Pill Philosophy (`roundedness: 3`)**: Buttons, tags, segment selectors, bottom nav bars, and search inputs use full pill profiles (`border-radius: 9999px`).
- **Feature Cards**: Main containers and modular panels feature large radii (`rounded-2xl` to `rounded-3xl`, 24px–32px), creating a friendly, soft edge.
- **Organic Accent Forms**: Small decorative stamp badges and sticky notes feature organic scallops, floral edges, or slight rotational offsets (-2° to +4°) to evoke tangible paper cutouts.

## Components

### Buttons
- **Primary Pill**: Background `#1A1A1A`, text `#FAF7EE`, rounded full pill (`9999px`), height 48px–52px. Accompanied by directional icons or arrows.
- **Secondary / Soft Pill**: Pastel tone surface (e.g., `#FAF7EE` on colored cards or `#FCEDA2` on cream) with `#1A1A1A` text and subtle hover scaling (1.02x).
- **Icon Circles**: Circular action buttons (`44px x 44px`) with minimal border stroke or pale neutral tinting.

### Chips & Badges
- **Category Pills**: Height 32px, padding horizontal 16px, pill-shaped. Available in neutral white/cream or palette-specific tints (Blush `#F2B5CD`, Sage `#A6C285`).
- **Organic Stamp Badges**: Flower-burst, star, or postage-stamp silhouettes containing dates, key events, or short tags.

### Floating Bottom Navigation Bar
- A detached floating pill centered at the bottom of the screen.
- Deep charcoal `#1A1A1A` container with soft rounded icon actions in `#FAF7EE`.
- Integrated protruding circular FAB (Primary Action Button) interrupting the pill bar for quick capture and creation.

### Cards & Stacked Lists
- **Stacked Color Cards**: Whole module blocks wrapped in Sage Matcha or Soft Pink, containing internal list items designed as pale rounded sub-bars with Chevron right indicators.
- **Tilted Note Cards**: Square-proportioned pastel notes positioned with slight organic rotations (`2deg`), containing concise dates, event titles, and metadata.

### Form Inputs & Checkboxes
- **Input Fields**: Soft, pill-shaped or 20px-rounded text containers filled with pale cream `#FAF7EE` or translucent white, paired with charcoal placeholder text.
- **Selectors & Radio Pills**: Circular day or date pickers arranged in horizontal scroll sequences; selected state transitions dynamically to deep charcoal `#1A1A1A` with white typography.
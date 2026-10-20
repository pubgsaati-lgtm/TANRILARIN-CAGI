# Platinum community menu

Uses the approved generated PNG directly: assets/ui/platinum/community.png.
Live Godot labels, OptionButtons, status values and actions overlay its original
1536 x 1024 art coordinates. The canvas scales uniformly and centers; different
aspect ratios retain margins instead of stretching the artwork.

Cinzel headings and Source Sans 3 body text are bundled with SIL OFL licenses.
Fonts originate from google/fonts (ofl/cinzel and ofl/sourcesans3). MSDF rendering
and linear filtering preserve text when scaling the fixed artwork layout.

Existing SocietyPanel controls, six pages and action signals are retained.
Doctrine options retain original principle IDs and descriptions; repeated
principles cannot be submitted, declared doctrine remains locked. Other pages
use a scrollable content surface within the shared frame. This change does not
redesign the world HUD, conversation UI or economy/save logic. Card illustrations
are decorative artwork; labels and descriptions identify the actual selections.

Verification: Godot 4.7.1 full regression 104/104; focused final run 7/7 including
PlatinumSocietyTest (Turkish glyph coverage, original action payloads, duplicate
selection blocking, six navigation buttons, immutable doctrine, canvas bounds).
GPU preview captures all six pages and 1280x720 using PreviewPlatinum.gd and an
isolated test profile. Final card text spacing was also checked in GPU capture.

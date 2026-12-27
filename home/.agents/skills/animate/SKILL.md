---
name: animate
description: Build web animations from scratch — deciding whether to animate, purpose, tool, GPU properties, easing/duration or spring, interruption, and reduced motion. Use when asked to animate a UI element, add motion, or build a transition. For critiquing existing motion use review-animations.
---

# Building Animations

**Precedence:** Repository `DESIGN.md` and design-system kit tokens win over the default values below (e.g., if the kit uses `translate-y-px` on press or plain cross-fades for in-place swaps, follow the kit).

Two failure modes, and the first is worse:
1. **Animating something that shouldn't animate.** Producing zero lines of motion is a success when the gate says no.
2. **Animating the right thing with the wrong ingredients** — `ease-in` on an entrance, `scale(0)`, keyframes on a toast, or sluggish durations.

Never present motion options as a menu. Make the call, state the reasoning in one line, and write the code.

## Hard Rules

1. **Run the sequence in order.** Steps 1 and 2 gate everything.
2. **Extend the codebase's tokens, don't fork them.** If `--ease-out` or a duration scale exists, use it; otherwise pull exact values from the tables below.
3. **Reduced motion and hover gating ship with the animation**, never as a follow-up.
4. **Cheapest tool that works.** Don't add a motion library for a simple transition. Use the repo's headless UI primitives (e.g. Base UI) instead of hand-rolling dialogs, drawers, or popovers.

## The Build Sequence

### 1. Should this animate at all?

| Frequency | Decision |
| --- | --- |
| 100+ times/day (keyboard shortcuts, command palette toggle) | **No animation. Ever.** Stop here. |
| Tens of times/day (hover effects, list navigation) | Near-imperceptible only — fast and subtle, or nothing |
| Occasional (modals, drawers, toasts) | Standard animation |
| Rare / first-time (onboarding, success, celebration) | The delight budget lives here |

**Keyboard-initiated actions never animate.** If the request fails this gate, say so plainly and offer an instant state change or static affordance.

### 2. What is the purpose?

Name one before continuing: **Feedback**, **Spatial consistency**, **State indication**, **Preventing a jarring change**, **Explanation** (marketing/onboarding only), or **Delight** (rare/first-time only). Data the user is actively reading or acting on should not move for style.

### 3. Pick the tool — cheapest that works

| Need | Tool |
| --- | --- |
| Hover, press, color, class/attribute state toggle | **CSS transition** |
| Entry animation on mount, no JS state | **CSS `@starting-style`** |
| Predetermined motion that must stay smooth while busy loading | **CSS animation** (compositor) |
| Programmatic control with CSS performance, no library | **WAAPI** (`element.animate()`) |
| Springs, layout animations, exit animations, gestures | **Motion** (`motion.dev`) |

### 4. Pick the properties

- **`transform` and `opacity` only.** (`clip-path` is sanctioned for reveals/tabs; measured `height` only for accordions; `filter: drop-shadow()` beats animating `box-shadow`, and keep animated `blur()` under `20px`.)
- **Never `scale(0)`.** Start from `scale(0.9–0.97)` + `opacity: 0`.
- **`transform-origin` at the trigger** for popovers, dropdowns, menus, tooltips (`var(--transform-origin)` in Base UI). **Modals are exempt** (stay centered).
- **Prefer percentages in `translate()`** (`translateY(100%)`) over hardcoded pixels.
- **Motion 14.2+** hardware-accelerates `x`/`y`/`scale`/`rotate` on HTML elements; on older versions, animate the full `transform` string when the main thread is busy.
- **Never drive a child's transform from an inherited CSS variable on a parent** (causes a style-recalc storm across descendants). Set `transform` directly on the element.

### 5. Easing and duration — or a spring

| Situation | Easing |
| --- | --- |
| Entering or exiting | `ease-out` |
| Moving / morphing on screen | `ease-in-out` |
| Hover / color change | `ease` |
| Constant motion (marquee, progress) | `linear` |

**Never `ease-in` on UI.** Use strong custom curves when the repo has no motion tokens:

```css
--ease-out: cubic-bezier(0.23, 1, 0.32, 1);        /* strong ease-out for UI */
--ease-in-out: cubic-bezier(0.77, 0, 0.175, 1);    /* on-screen movement */
--ease-drawer: cubic-bezier(0.32, 0.72, 0, 1);     /* iOS-like drawer curve */
```

| Element | Duration |
| --- | --- |
| Button press feedback | 100–160ms |
| Tooltips, small popovers | 125–200ms |
| Dropdowns, selects | 150–250ms |
| Modals, drawers | 200–500ms |

**UI animations stay under 300ms** (modals, drawers, sheets, toasts are the exceptions).

Reach for a **spring** for momentum drags, interruptible gestures, or elements that should feel alive:

```js
{ type: "spring", duration: 0.4, bounce: 0 }    // critically damped UI default
{ type: "spring", duration: 0.5, bounce: 0.2 }  // momentum / drag release only (0.1–0.3)
```

### 6. Interruption and exit

- **Transitions (or springs), never `@keyframes`**, for anything triggered rapidly (toasts, toggles, menus).
- **Exit the way it entered** (symmetric axis makes swipe-to-dismiss intuitive).
- **Asymmetric timing** where the user is deciding: slow/linear on hold-to-confirm, snappy `ease-out` on release.

### 7. Reduced motion and pointer gating

```css
@media (prefers-reduced-motion: reduce) {
  .element { animation-name: fade; } /* keep opacity/color, drop movement */
}
@media (hover: hover) and (pointer: fine) {
  .element:hover { /* hover motion only on fine pointers */ }
}
```

## Companions (load on demand)

- **[RECIPES.md](RECIPES.md)** — Ready-to-build component recipes (button press, dropdown, tooltip, modal, drawer, toast, accordion, stagger, hold-to-confirm, tab indicator, scroll reveal, drag-to-dismiss).
- **[CHOREOGRAPHY.md](CHOREOGRAPHY.md)** — Multi-element motion: casting Lead/Support/Decoration/Static, non-uniform staggers, `AnimatePresence mode="popLayout"`, view swaps, and `useAnimate` sequences.
- **[GESTURES.md](GESTURES.md)** — Drag, swipe, Base UI Drawer (`data-swiping`, `data-base-ui-swipe-ignore`), Track vs Release split, and Apple spring/momentum/rubber-band physics.

## Self-check before finishing

- No `transition: all`, no `scale(0)`, no `ease-in`, no keyboard/100+-per-day motion, no layout property animation, no ungated `:hover` motion, no missing `prefers-reduced-motion`, no parent CSS-var transform storms.
- Report briefly after the code: gate result (frequency + purpose), ingredients (tool/properties/curve/duration), and any feel-checks that require viewing in a browser.

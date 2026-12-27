---
name: review-animations
description: Review animation and motion code for feel, interruptibility, GPU performance, and removal hazards. Default to flagging; approval is earned.
disable-model-invocation: true
---

# Reviewing Animations

**Precedence:** Repository `DESIGN.md` and design-system kit tokens win over the default heuristics below (for example, when `DESIGN.md` specifies plain cross-fades for in-place content swaps or a specific press transform, do not flag kit-compliant code).

For exact reference values (curves, durations, spring defaults, recipes, choreography, gestures), load `../animate/SKILL.md` (and its `CHOREOGRAPHY.md` / `GESTURES.md` companions as needed).

## The Ten Standards

1. **Justified motion:** Clear purpose (feedback, spatial consistency, state indication, preventing a jarring jump, explanation, or rare delight).
2. **Frequency-appropriate:** Keyboard-initiated and 100+/day actions get **no** animation. Tens/day gets minimal motion.
3. **Responsive easing:** `ease-out` / custom strong curve on enters/exits; **never `ease-in`** on UI.
4. **Sub-300ms UI:** Except modals, drawers, sheets, and toasts (or repo token overrides).
5. **Origin & physicality:** Trigger-anchored popovers/menus/tooltips use trigger `transform-origin` (`var(--transform-origin)` in Base UI; modals stay centered). Never `scale(0)`.
6. **Interruptibility:** Rapidly triggered or gesture-driven UI uses CSS transitions or springs — never `@keyframes`. State updates on click, never on `animationend`.
7. **GPU-only properties:** `transform` and `opacity` (`clip-path` and accordion `height` excepted). Flag `width`/`height`/`margin`/`padding`/`top`/`left`, animated `box-shadow` (use `filter: drop-shadow()`), `blur() > 20px`, React `setState` per frame, and parent CSS-variable transform storms.
8. **Accessibility:** `prefers-reduced-motion` drops movement while keeping opacity/color; hover motion gated with `@media (hover: hover) and (pointer: fine)`.
9. **Asymmetric timing:** Deliberate hold/press actions slower; system cancel/response snappy.
10. **Cohesion:** Matches product personality; when unsure whether motion earns its keep, delete it.

## Escalation Triggers (Flag Hard Unless `DESIGN.md` Overrides)

- `transition: all`
- `scale(0)` entrances (or unmotivated pure-fade panel entrances when `DESIGN.md` does not specify cross-fade)
- `ease-in` on any UI interaction
- Animation on a keyboard shortcut, command-palette toggle, or 100+/day action
- UI duration `> 300ms` without justification
- `transform-origin: center` on a trigger-anchored popover/dropdown/tooltip
- `@keyframes` on toasts, toggles, or rapidly toggled elements
- Animating layout properties (`width`/`height`/`margin`/`padding`/`top`/`left`) or `box-shadow`
- Motion `x`/`y`/`scale` shorthands under load before Motion 14.2, or `layout`/`layoutId` animations running during heavy route/data work (move to CSS/WAAPI)
- Driving child transforms from an inherited CSS variable on a parent
- Missing `prefers-reduced-motion` or ungated `:hover` motion
- `isAnimating` guards that eat clicks, or closing overlays without `pointer-events: none`
- Uniform `i * 0.1` staggers, or animating a container *and* staggering its children (`../animate/CHOREOGRAPHY.md`)

## Interruption Check & Cause Map

When testing in a browser (slowed in DevTools Animations panel, then full speed), interrupt at ~30% and ~70%, toggle 5×/s, press Escape mid-open, and click behind a closing overlay:

| Symptom | Cause | Fix |
| --- | --- | --- |
| Jumps to fully open then closes | `@keyframes` restarts from frame 0 | CSS transition + `@starting-style` / `data-starting-style` |
| Restarts from zero on every click | Changing `key` or re-applied `initial` | Keep mounted and toggle state |
| Clicks ignored mid-motion | `isAnimating` guard or disabled trigger | Delete the guard |
| New view waits for old view | `AnimatePresence mode="wait"` | `mode="popLayout"` |
| Page blocked while closing | Closing overlay intercepts pointer | `pointer-events: none` immediately on close |
| Flickers/vanishes after quick toggles | Stale timeout or `animationend` unmount | Cancel timers and verify current state before unmount |

## Performance Diagnosis Order

1. Non-composited properties (`width`/`height`/`margin`/`top`, `box-shadow` → `filter: drop-shadow()`, `border-radius`).
2. Main-thread contention during navigation/fetching/hydration → move from rAF/Motion `layout` to CSS or WAAPI.
3. React `setState` inside rAF / `pointermove` / `scroll` → write `ref.current.style` or `useMotionValue`.
4. Degrades as content grows → inherited CSS variable on parent; set `transform` directly.
5. Animated `blur() > 20px` (especially Safari).
6. 1px start/end shift → add `will-change: transform` on the animating element only after observing it.

## Remedial Preference Hierarchy

1. **Delete the animation** (check Removal Hazards below first).
2. **Reduce** (shorter duration, smaller transform, fewer properties).
3. **Fix easing** → **Fix origin/physicality** → **Make interruptible** → **Move to GPU/compositor** → **Asymmetric timing** → **Reduced motion & hover gating**.

### Removal Hazards (Before Deleting Motion)

- **Orphaned hidden start states:** remove `opacity: 0` / `initial={{ opacity: 0 }}` / `animation-fill-mode: forwards` with the animation so elements don't stay invisible.
- **Animation waits:** delete `onAnimationEnd`, `transitionend`, and duration-matched `setTimeout` callbacks.
- **`AnimatePresence` `onExitComplete`:** move cleanup to the close handler since unmount becomes immediate.
- **`layout` hiding a shift:** if removing `layout`/FLIP exposes a real layout shift, keep or flag the layout bug separately.
- **Focus & tests:** move focus immediately instead of in an animation callback; update tests waiting on animation classes.
- **Orphan cleanup:** downgrade `motion.div` → `div`, delete unused `@keyframes`, empty `AnimatePresence` wrappers, and dead imports.

## Required Output Format

### 1. Findings table (one row per issue, citing `file:line`)

| Before | After | Why |
| --- | --- | --- |
| `transition: all 300ms` (`Menu.tsx:18`) | `transition: transform 200ms var(--ease-out)` | `all` animates unintended properties off-GPU |

### 2. Verdict

Group remaining notes by tier (omit empty tiers): **Feel-breaking**, **Missed simplifications**, **Performance**, **Interruptibility & timing**, **Origin & cohesion**, **Accessibility**.

Close with **Block** (feel-breaking regression, keyboard/high-frequency animation, `scale(0)`/`ease-in`, or easy GPU fix) or **Approve**.

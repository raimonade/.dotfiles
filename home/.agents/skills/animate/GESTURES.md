# Gesture-Driven Motion & Physics

Load this when building or fixing drag, swipe, fling, bottom sheets, snap points, or hold-to-confirm interactions. Prefer the repo's drawer/sheet primitive (e.g. `@base-ui/react/drawer`) over hand-rolling focus traps, snap points, and velocity dismissal.

## Track vs. Release (Never Mix Them)

- **TRACK phase (pointer down):** Position maps **1:1** to the pointer via `useMotionValue` or direct `element.style.transform` writes. **No easing, no duration, no spring, no React `setState` per move, no parent CSS variables.**
- **RELEASE phase (pointer up):** Finish with a **spring seeded with release velocity** (or a CSS transition for CSS-only components). **Never `@keyframes`** on anything a gesture can touch — the user must be able to catch and reverse it mid-flight.

## Rules & Patterns

- **Dismiss on distance OR velocity:** check both `info.offset` (~40–50% travel) and `info.velocity` (> ~500px/s) in `onDragEnd`.
- **Bounce belongs only on momentum release:** `bounce: 0.1–0.3` after a drag/flick; `bounce: 0` when closed by a button press.
- **Linked values from one source of truth:** derive backdrop opacity / background scale via `useTransform(y, [0, height], [1, 0])` so they never drift on interruption.
- **Disable `dragMomentum={false}`** in Motion when `onDragEnd` hands release to your own spring:
  ```jsx
  <motion.div
    drag="y" style={{ y }} dragConstraints={{ top: 0 }} dragElastic={0.2} dragMomentum={false}
    onDragEnd={(_, info) => {
      if (info.offset.y > threshold || info.velocity.y > 500) dismiss();
      else animate(y, 0, { type: "spring", duration: 0.5, bounce: 0.2, velocity: info.velocity.y });
    }}
  />
  ```
- **Base UI Drawer specifics:**
  - Full-width edge sheet: `cubic-bezier(0.32, 0.72, 0, 1)` over `500ms`.
  - Small floating drawer: override to `200ms cubic-bezier(0.165, 0.84, 0.44, 1)` (backdrop + popup + inner content in the same timing family).
  - Disable transition while swiping: `.DrawerPopup[data-swiping] { transition: none; }`.
  - Interactive children inside drawer: mark `data-base-ui-swipe-ignore` (or `data-base-ui-swipe-ignore="x"` on horizontally scrolling rows).
- **Hold-to-confirm is asymmetric:** `linear` during hold (honest progress), fast `ease-out` on cancel/release.
- **Touch hygiene:** `touch-action` on the perpendicular axis (`touch-action: pan-x` for vertical drag), ≥ 44×44px hit targets (via `::before` if needed), gate `:hover` with `@media (hover: hover) and (pointer: fine)`. Under `prefers-reduced-motion`, keep 1:1 tracking and remove momentum bounce/flings.

## Physics Reference (Apple Fluid Interfaces)

- **Damping & response defaults:** Move/reposition `(damping: 1.0, response: 0.4)`, Rotation `(0.8, 0.4)`, Drawer/sheet `(0.8, 0.3)`. Decompose 2D motion into independent X and Y springs.
- **Velocity handoff:** Motion takes absolute px/s; APIs expecting relative velocity use `gestureVelocity / (targetValue - currentValue)`.
- **Momentum projection** (choose snap point from projected resting position, not release position):
  ```js
  // decelerationRate: 0.998 normal scroll feel, 0.99 snappier
  function project(initialVelocityPxPerSec, decelerationRate = 0.998) {
    return (initialVelocityPxPerSec / 1000) * decelerationRate / (1 - decelerationRate);
  }
  ```
- **Rubber-banding past bounds:**
  ```js
  function rubberband(overshoot, dimension, constant = 0.55) {
    return (overshoot * dimension * constant) / (dimension + constant * Math.abs(overshoot));
  }
  ```
- **Reduced transparency:** respect `@media (prefers-reduced-transparency: reduce)` when animating translucent glass/blur surfaces.

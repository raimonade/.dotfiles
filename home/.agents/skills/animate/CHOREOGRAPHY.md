# Choreographing Multi-Element Motion

Load this when two or more elements move in response to the same event (staggered lists, hero entrances, view swaps, multi-step flows, layout morphs). Good choreography cuts moving parts and runs the remainder in parallel; sequence only when order carries meaning.

## Hard Rules

1. **One entrance per container.** Never animate a parent panel's entrance *and* stagger its children.
2. **Never stagger high-frequency or keyboard-triggered UI** (dropdowns, menu rows, command palettes, tab content, everyday lists).
3. **Uniform stagger (`delay: i * 0.1`) is forbidden.** Equal gaps feel like a metronome; vary delay and travel by importance.
4. **Choreography never blocks interaction.** Visible controls must be clickable immediately.
5. **Every sequence must survive interruption.** Stop in-flight animations before starting new ones (`useAnimate`); await `Promise.all(...)` before resuming an idle loop after hover-out.

## 1. Cast Every Element

| Role | Treatment |
| --- | --- |
| **Lead** (title, new view, acted-on item) | Moves first, travels the most |
| **Support** (subtitle, CTAs, rest of list) | Follows with shorter, smaller motion |
| **Decoration** (badges, accents, dividers) | Fade only, or static |
| **Static** (containers whose content moves) | Does not animate |

## 2. Choose the Pair Relationship

- **Together (default):** Same visual object or moment → same start and timing family (`MotionConfig` or shared CSS custom property).
  - **Exiting items leave layout immediately:** use `AnimatePresence mode="popLayout"` (or `position: absolute` at current coords) so siblings close the gap *while* the exiting item fades, and view crossfades don't stack.
- **Overlap (stagger):** Order carries reading/causal meaning and overlap looks good.
  - Product UI: **30–80ms** steps, total **≤ ~300ms** (stagger only the first handful of a long list). Marketing/first-run: 100–150ms steps on 0.5–0.6s entrances.
  - Shrink delays as the group goes on (or pass `ease` to Motion's `stagger()`). Follow importance, not raw DOM order.
- **Sequence:** Only when overlap looks broken (dual-axis container morph between two dense views → `mode="wait"` or duplicate-view crossfade; checkbox draw → checkmark draw). Overlap the handoff slightly so it reads as one gesture.
- **Carry:** When children can't be tuned directly (e.g. `layoutId` flying into a target), animate the **parent** so children ride along.

## 3. Distance, Direction, Exits & Reduced Motion

- **Scale duration by distance** when container deltas vary: `fadeDuration = clamp(0.15s, Δheight / 500, 0.27s)`. Scale bounce inversely with element size.
- **Direction matches mental model:** Forward slides left (enters from right), Back slides right. Pass `custom={direction}` on **both** `AnimatePresence` and the child so exits read the latest direction.
- **Exits are simultaneous, shorter, and simpler** (no reverse-stagger) and leave along their entry axis.
- **Sync accents to impact:** bursts/sparkles land in the final ~20% (`times: [0.7, 0.9]`), and repeat clicks skip hover buildup.
- **Reduced motion:** collapse delays and movement; keep a simultaneous opacity fade (or jump frames for step-by-step illustrations).

---
name: design
description: Apply to anything that produces or reviews interface - wireframe, mockup, prototype, high fidelity, screen or layout change. Wireframe is faithful in size and position; high fidelity is pixel perfect.
version: 1.0.0
---

# br4zz4:design

Every design deliverable follows one of two contracts. Name which one before drawing. In doubt, wireframe.

| | Wireframe | High fidelity |
|---|---|---|
| Structure, order, size and position | same as the real screen | same as the real screen |
| Screen edges (peeking columns, fixed bars, cut content) | required | required |
| Text | real, at real size and line height | real, in the real font |
| Colour, shadow, gradient, final icons | out: layered greys, 1px lines, neutral font; the primary colour on what changes | identical to the app |
| Deviation allowed outside the requested change | 1px, for rounding | none |

**Wireframe is about size and position, not style.** **High fidelity is pixel perfect.** Both hold on every width the product supports; check at least one desktop and one narrow mobile width.

## Wireframe: greys show the layers

- Use several greys, one per layer: page, container (column, panel, modal), surface (card, item), control (button, field). A flat grey with outlines only is not enough.
- Every container the app has is a layer, the outer ones too: the area around the columns or cards needs its own grey, visibly different from the page and from what it holds.
- Shape is part of size and position: keep real heights, paddings, gaps and radii.
- Keep the greys light. A wireframe has no dark mode: theme belongs to high fidelity, and near-black reads as dark mode.
- Colour marks only what the change adds or alters, so it reads at a glance. Use the primary colour of the product's design system. With no colour defined yet, or a primary that is black, grey or red, fall back to purple (`#6d28d9`). Say so in a legend.
- Everything inside the changed block is a shade of that colour: background, text, borders, buttons and samples. Nothing grey or white stays inside it. An existing container that only gains a block stays grey; colour the new block.

## Measure before drawing

Never draw an existing screen from memory. Take numbers from the first source available:

1. A capture of the running app, at the target width.
2. A screenshot the user attached, for structure and proportion only; take numbers from the code.
3. The code: open the view and its partials, follow each class to the stylesheet, apply the media queries of each width, resolve variables and do the arithmetic. Then check the scripts that change the initial state (collapsed panel, active tab, scroll position).

Record a **measurement table** next to the deliverable: element, value per width, source (file and line, or capture). Cover the main blocks, the edges and everything the change touches. A value without a source is marked "estimated".

A new screen starts from the frame and components of the closest existing one. Name it.

## Draw the whole screen

- Include what is at the edges: side panels that peek, collapsed neighbours, headers, bottom bars, content cut by the fold or by horizontal scroll.
- What takes the full width or height in the app takes it in the deliverable.
- Change only what was asked. The rest stays as measured.

## Review

Compare deliverable and reference at each width, side by side or overlaid.

- Against a wireframe: structure, order, size, position and edges. Style is not a finding.
- Against high fidelity: everything. Any difference is a finding.
- Each finding names the element, the width, the expected value, the found value and the source.
- If you could not measure something, say so. Never report it as matching.

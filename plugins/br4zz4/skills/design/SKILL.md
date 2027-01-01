---
name: design
description: Apply to anything that produces or reviews interface - wireframe, mockup, prototype, high fidelity, screen or layout change. Wireframe is faithful in size and position; high fidelity is pixel perfect.
version: 1.3.0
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

## Wireframe: use the sheet, write no colour

[wireframe.css](wireframe.css) applies the colour rules below, so they are not yours to decide. Put `<html data-wireframe>` on the deliverable and inline the sheet in a `<style>` (if the platform already injects it for that attribute, the attribute is enough). Your own CSS holds only structure, sizes, spacing, radii and position.

| Class | Use |
|---|---|
| `wf-box` | every container and surface; its tone follows the nesting |
| `wf-change` | the block the change adds or alters; everything inside turns into shades of the highlight |
| `wf-primary` | the main action |
| `wf-fill` | solid marks: dot, bar, avatar |

Set `style="--wf-accent:#hex"` on `<html>` when the product has a primary colour that is not black, grey or red. Draw icons as inline SVG with `currentColor`.

## Navigable where it changes

The deliverable is a clickable prototype of everything being altered. Every control inside the changed blocks responds to a click and leads to its next screen or state. What is grey is static context: it does nothing. A harness that jumps between screens goes in an element with `data-check="ignore"`.

## Wireframe: greys show the layers

- Use several greys, one per layer: page, container (column, panel, modal), surface (card, item), control (button, field). A flat grey with outlines only is not enough.
- Every container the app has is a layer, the outer ones too: the area around the columns or cards needs its own grey, visibly different from the page and from what it holds.
- Shape is part of size and position: keep real heights, paddings, gaps and radii.
- All text reads clearly on its background, status colours included: pale red or green on a light tone is a defect.
- Keep the greys light. A wireframe has no dark mode: theme belongs to high fidelity, and near-black reads as dark mode.
- Colour marks only what the change adds or alters, so it reads at a glance. Use the primary colour of the product's design system. With no colour defined yet, or a primary that is black, grey or red, fall back to purple (`#6d28d9`). Say so in the message that delivers it, never in a box drawn on the screen.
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

## Consistency and UX

These apply to what the change adds or alters, in wireframe and high fidelity, at every width. Follow the product's own patterns and design system first; these fill what it leaves open.

**Layout**
- Use the width the screen has. No narrow column beside empty space: give the room to the content, a second column or a side panel.
- Short blocks with no order between them may sit side by side, one column on narrow screens. Rows with controls that are read and compared go one below the other.
- Sibling items share alignment, width, height and internal positions. Indent only for a real parent and child.
- Group related items under the name of the stage or subject they belong to.
- A viewer or tool opened over the screen (live preview, catalogue, comparison) takes the whole screen: its content stretches to the bottom and its navigation stays at the foot.
- A live preview of the choices sits beside them when there is room, and after them on narrow screens.
- On narrow screens reduce the size of samples and centre them in their container.
- Scrollbars and other native parts follow the theme of the surface they are on.

**Controls and actions**
- Every field, slider and toggle shows the name of what it sets, and its current value.
- Show only the options that apply to the item, with help text and placeholders about that item.
- The same action opens the same component everywhere in the product.
- An action the person must take is a visible control with a text label, placed with the item it acts on. Hover is never the only way: click, touch and keyboard focus reach the same content.
- Targets are at least 24x24px (44px on touch), and focus is visible.
- The shape tells the choice: round mark for one, square box for several. With a limit, state it in the question and disable the rest once it is reached.
- What does something looks like a button; a bare link is for navigation. A reference link never looks like the place to choose.
- The confirmation sits at the right end of its block. No floating or sticky bar unless asked.
- No button on its own with no context: give it a heading or message that says what it starts.
- When the whole card stands for an item, the whole card toggles it.
- Labels read as natural speech. Reread each one out loud.

**Flows in steps**
- Each step says what to do on it, before the content.
- Optional items start unchecked, with how many are out and one control to mark them all and undo it.
- Parts hidden behind tabs are announced (how many, numbered), start at the basic one and have a button to the next.

**Detail and disclosure**
- Long or secondary content starts collapsed, with its title and a one-line description still visible.
- A side panel that explains the current item: on wide screens it follows hover (after a short delay) and focus, stays until another item takes it, does not change while the person is typing in it, and is visible without scrolling.
- On narrow screens the same detail opens inside the item, the button label says whether it shows or hides, and the title is not repeated.

**Truth**
- Names, roles, texts and rules come from the product and its code. Do not invent them; if the person asks for something the product does not do today, say so.
- A correction from the person applies to every similar place, not only to the one they pointed at.
- When the screen shows something that must run for real (a build, a preview of a branch), say what in the prototype is simulated and write down what has to run, outside the screen.
- The screen shows only the product. Do not draw your own legend, explanation box, usage instructions or simulation notice on it, docked or floating. Use the viewer's notes field when the platform has one.

## Proportion, standard and hierarchy

Everything you draw or change is proportional, standard and ranked. These apply to wireframe and high fidelity, at every width.

**Standard first**
- Before sizing anything, find the closest component the product already has and copy its height, padding, gap, radius, icon size, type and states. Name it next to the deliverable.
- The design system's own scale wins. Use the Fibonacci scale below only for what it leaves open.
- Same role, same size: controls in one group share height, radius and icon size. A new value needs a reason you can state.

**Fibonacci scale**
- Spacing, padding and gaps: 2, 3, 5, 8, 13, 21, 34, 55px.
- Control and bar heights: 34px on pointer screens, 55px for a large main action. Touch targets stay at 44px or more, even off the scale.
- Radii: 3, 5, 8, 13px. A nested radius is the outer radius minus the padding between them.
- Text: 13px body and 21px title; 11px for captions. Never shrink below the product's smallest text to make something fit.
- Related widths: neighbours of different rank sit about 1:1.6 apart (55/89, 89/144), 1:2 or 1:3 when the gap in rank is large.

**Hierarchy**
- Before drawing, rank the parts: primary (what the person came to do), secondary (changes the context of the primary) and support (window and view controls). Write the ranking down.
- The rank must show without reading: the primary gets the most width or weight, secondary is clearly smaller, support is the smallest and quietest. Two parts of different rank never look the same.
- One primary per block. When all stand out, none does.
- Separate groups with more space than inside them (13px between groups, 3 or 5px within), adding a divider when a bar or row has three or more groups.
- A control with two lines puts the current value on top and, smaller, what it is and the position below ("3/5 items"). Controls that open a list show the same caret.

**Floating chrome**
- A floating bar or tool floats over the content: do not reserve a strip for it. Keep it compact and let the person collapse or hide it.
- Explanatory text shown by a viewer can be collapsed by the person and brought back from the same place.
- Size it by its role: it is support, so it stays compact next to the content it controls.

**Check it**
- Squint at the screenshot: the order you see first, second and third matches the ranking.
- List every height, gap, radius and width you introduced; each comes from the product, the scale or a stated reason.

## Design system

When creating or extending one, pick components from [components.md](components.md). The product's existing design system comes first.

1. **Existing screens:** inventory the components and values already in use and keep their names. **From scratch:** first ask what the product is, who uses it, on which devices, the brand colour and font, and light or dark.
2. Suggest a subset for what the screens need and let the person drop any of it or add others. Record what was chosen and what was left out. Do not build or bring back a left out one without asking.
3. Define the foundations before the components: colour, type, spacing, radius, border, shadow, icons, motion. Store them as [design tokens](https://www.designtokens.org/tr/2025.10/).
4. For each chosen component record variants, sizes, states (hover, focus, disabled, loading, error, empty, as they apply), narrow screen behaviour, and when to use it.

### Files in the repository

The design system and the example screens are siblings. A path the project already configures wins.

```
docs/design/
  ds/                         the design system
    README.md  index.html
    tokens/  fonts/  icons/  base/
    components/
      atoms/<name>/
      molecules/<name>/
      organisms/<name>/
  examples/<screen-type>.html one model per screen type
```

Levels follow [Atomic Design](https://atomicdesign.bradfrost.com/chapter-2/): atom (cannot be split: button, field, icon), molecule (a few atoms with one job: search field, card), organism (a whole block of the screen: header, table). Every component has one.

Each component folder:

| File | Holds |
|---|---|
| `<name>.html` | the component alone, default state: no title, no explanation, no sample list |
| `states/<state>.html` | the component alone in that state (hover, disabled, error) |
| `<name>.css`, `<name>.js` | its style, and behaviour only if it has any |
| `doc.html` | the documentation page: shows the files above, never a copy of their markup |

A bigger component and an example screen use the smaller component's files, not a copy. To compare an implementation with the design system, read `<name>.html` and `states/`, not `doc.html`.

Example screens are not the design system. They show how components go together: follow their structure and components, never their texts or data, which are invented.

References: [The Component Gallery](https://component.gallery/components/) compares each component across design systems; [GOV.UK Design System](https://design-system.service.gov.uk/) shows how to separate styles, components and patterns, with usage guidance; [ARIA Authoring Practices](https://www.w3.org/WAI/ARIA/apg/patterns/) defines keyboard and screen reader behaviour.

## Check before showing

Run the check on every wireframe before anyone sees it, with one `--click` per screen or state it can reach:

```sh
node <this skill's folder>/check.mjs wireframe.html --click '<selector>' --shots shots/
```

It runs at 1280px and 390px and fails on horizontal scroll, cut controls, a control with no visible shape, content off centre in a control, text with contrast below 4.5, text characters used as icons, a control inside the change that does nothing, a grey control that navigates, colour outside the change, grey or white inside it, layers with the same tone and dark mode. Fix every finding and run it again until it says `ok`. Then open the screenshots and look at them: the check does not know if the screen matches the real one. Do not ask the person to find what the check finds. If it cannot run, verify each item by hand and say so.

## Review

Compare deliverable and reference at each width, side by side or overlaid.

- Against a wireframe: structure, order, size, position and edges. Style is not a finding.
- In both: every rule of "Consistency and UX" and of "Proportion, standard and hierarchy".
- Against high fidelity: everything. Any difference is a finding.
- Each finding names the element, the width, the expected value, the found value and the source.
- If you could not measure something, say so. Never report it as matching.

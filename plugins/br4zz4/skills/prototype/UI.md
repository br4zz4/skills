# UI Prototype

Build **several radically different UI variations** in one **standalone HTML file**, switched from a floating bar at the bottom of the screen. The user flips between variants, chooses one (or mixes parts of several), and discards the others.

A prototype is an artifact, never a route or preview of the app. It opens by double-click and depends on nothing running.

When the doubt is about logic or state instead of appearance, this is the wrong branch. See [LOGIC.md](LOGIC.md).

## When this is the right shape

- "How should this page look?"
- "Let me see a few options for this dashboard before I commit to one."
- "Try a different layout for the settings screen."
- Whenever the user would otherwise lose a day choosing between three fuzzy mockups imagined in their head.

## The artifact

One self-contained file:

- HTML with CSS and JS inline. No build step, no server, no external dependency, no import from the app.
- Fake data embedded in the file.
- Three variants to start, five at most.
- A floating bar switches between them.

"Or similar" means another static artifact that opens with no setup, such as a single SVG or Markdown file. Prefer HTML.

## Pick the fidelity

The contract of each fidelity, how to measure and how to review live in `br4zz4:design`. Read it before drawing. Variants differ only where the request is open; the rest of the screen, edges included, stays as measured.

Decide how finished the variants must be, from the wording of the request:

- **Wireframe** (default, and the choice when in doubt): the request says "wireframe", "sketch", "layout idea", "options", "how could it look", or says nothing about finish. Faithful to the real screen in size and position, with no style: light layered greys, no dark mode, neutral font, and shades of the primary colour on what changes. For an existing screen, measure it from the app or the code before drawing. All the rules below still apply: 3 radically different variants and the floating switcher.
- **High fidelity**: the request says "high fidelity", "hi-fi", "pixel perfect", "same as the app", "visually production-ready", or asks for detail and finish. Pixel perfect against the app. **Before drawing anything**, read the screen's code and the design system (components, tokens, theme, spacing, typography, icons, empty/loading/error states, responsiveness). Then reproduce them faithfully inside the HTML: copy the real tokens, colours, typography, spacing, icons, and markup into the file, and cover the empty, loading, and error states. Never import or mount the app's components, and never invent a parallel style.
- **Doubt between the two → wireframe.**

State the assumed fidelity in the plan line of step 1.

## Process

### 1. State the question and pick N

Start with **3 variants**. Past 5, variants stop being radically different and become noise, so that is the ceiling.

Put the plan in one line at the top of the file:

> "Three wireframe variants of the orders index, in one standalone HTML file."

Name the fidelity (`wireframe` or `high fidelity`) in this line.

It holds up whether or not the user is available to push back.

### 2. Generate radically different variants

Draft each variant against these constraints:

- The screen's purpose and the data it shows, as fake data.
- The chosen fidelity: wireframe keeps style out but keeps real sizes and positions, while high fidelity replicates the app's real tokens, markup, and states, and finish is the point.
- A clear label per variant, such as `A (Table)`, `B (Sidebar layout)`, `C (Timeline)`.

Variants have to be **structurally different**: another layout, another information hierarchy, another main affordance, and not just another palette. Three lightly modified card grids are wallpaper, not a UI prototype. When two drafts end up too close, redo one and add explicit guidance like "do not use a card grid".

### 3. Build the floating switcher

Make a small bar with a fixed position at the bottom centre of the screen, made of three parts:

- **Left arrow**: goes to the previous variant, wrapping around.
- **Variant label**: shows the active variant's key and name, for example `B (Sidebar layout)`.
- **Right arrow**: goes forward, wrapping around.

Behaviour:

- A click on an arrow shows the matching variant and writes the key to the URL hash (`#variant=B`), so the state is shareable and survives reloads. Read the hash on load; default to `A`.
- Keyboard: `←` and `→` cycle too, except while an `<input>`, `<textarea>`, or `[contenteditable]` has focus.
- Make it stand apart visually from the page (a high-contrast pill with a light shadow, for instance) so it clearly isn't part of the design being judged.

### 4. Hand it over

Start no server and open no browser. Reply with a short hand-over first: the file path, the variant keys, and the question the prototype answers. The feedback that matters most tends to be **"the header from B, with the sidebar from C"**, because that is the design they actually want.

The **last line of the reply** is ONLY the URL `file:///absolute/path/to/prototype.html`, as plain text: no backticks, no code block, no quotes, no markdown link, no prefix, and no punctuation after it. Spaces in the path become `%20`. The user opens it with ctrl+click in the terminal; the agent still starts no server and opens no browser.

### 5. Capture the answer and clean up

Place the file near the module or screen it explores, with `prototype` in the name (for example `docs/prototypes/<name>.html`, or the repo's equivalent folder). It lives on the throwaway worktree and branch, never on main.

After a variant wins, record the answer (which one, and why), then preserve the prototype as the [SKILL](SKILL.md) prescribes:

- Fold the winning decision into the real code, rewritten properly.
- The HTML stays on the throwaway branch as the primary source. Main receives only the validated decision.

## Anti-patterns

- **Prototype as an app route or preview.** A prototype is a standalone file, never a page, route, or flag inside the app.
- **Depending on the running app.** No server, no build, no imports from the codebase, no real data loading.
- **Skipping the polish in high fidelity.** "Skip the polish" holds for wireframes only; in high fidelity, finish and fidelity to the app's design system are the point.
- **Inventing a parallel style in high fidelity.** Read the app's design system and copy its tokens and markup into the file.
- **Variants distinguished only by colour or copy.** That is a tweak and not a prototype. Real variants disagree about structure.
- **Too much code shared across variants.** A common header is acceptable, but a common layout defeats the exercise, since each variant needs freedom to discard the layout.
- **Putting the prototype on main.** The file goes to the throwaway branch; main keeps only the decision.

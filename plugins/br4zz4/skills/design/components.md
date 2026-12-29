# Component catalog

Menu of components for a design system, following [The Component Gallery](https://component.gallery/components/). Open a component's link to compare real implementations and other names for it. It is a menu, not a checklist: take only what the product needs.

APG links give the expected keyboard and screen reader behaviour.

## Actions

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Button](https://component.gallery/components/button/) | Trigger an action | Not for navigation; one primary per area | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/button/) |
| [Button group](https://component.gallery/components/button-group/) | Keep related actions together | Too many options: move some into a menu | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/toolbar/) |
| [Link](https://component.gallery/components/link/) | Go to another page or place | Not for actions that change data | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/link/) |
| [Dropdown menu](https://component.gallery/components/dropdown-menu/) | Offer a short list of actions from one trigger | Not a form field; for that use select | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/menu-button/) |
| [Segmented control](https://component.gallery/components/segmented-control/) | Switch between two to five views or modes | Longer labels or more options: tabs or select |  |

## Forms

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Form](https://component.gallery/components/form/) | Collect and submit related data | Ask only what is needed; keep values after an error |  |
| [Fieldset](https://component.gallery/components/fieldset/) | Group fields under one question | Needs a legend |  |
| [Label](https://component.gallery/components/label/) | Name a field | A placeholder is not a label |  |
| [Text input](https://component.gallery/components/text-input/) | One line of free text | Set the input type and autocomplete |  |
| [Textarea](https://component.gallery/components/textarea/) | Several lines of text | Show any limit before it is hit |  |
| [Search input](https://component.gallery/components/search-input/) | Find content by term | Needs an empty result state |  |
| [Select](https://component.gallery/components/select/) | Pick one from a medium list | Up to five options: radios; very long: combobox | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/listbox/) |
| [Combobox](https://component.gallery/components/combobox/) | Type to filter and pick from a long list | Costly to make accessible; prefer native controls | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/) |
| [Checkbox](https://component.gallery/components/checkbox/) | Pick none, one or many | Not for settings applied at once: use toggle | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/checkbox/) |
| [Radio button](https://component.gallery/components/radio-button/) | Pick exactly one of a few visible options | Do not use for on and off | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/radio/) |
| [Toggle](https://component.gallery/components/toggle/) | Turn a setting on or off with immediate effect | Not inside a form that needs submit | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/switch/) |
| [Slider](https://component.gallery/components/slider/) | Pick a value or range where precision matters little | Show the value; allow typing when exactness matters | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/slider/) |
| [Stepper](https://component.gallery/components/stepper/) | Adjust a small quantity up or down | Large numbers: a text input | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/spinbutton/) |
| [Rating](https://component.gallery/components/rating/) | Give or show a score | Needs a text equivalent |  |
| [Color picker](https://component.gallery/components/color-picker/) | Choose a colour | Offer presets and a hex field |  |
| [Date input](https://component.gallery/components/date-input/) | Type a known date, such as a birth date | Say the expected format |  |
| [Datepicker](https://component.gallery/components/datepicker/) | Choose a date near today or by weekday | Always allow typing too |  |
| [File upload](https://component.gallery/components/file-upload/) | Send files | Show limits, progress and errors per file |  |
| [Rich text editor](https://component.gallery/components/rich-text-editor/) | Write formatted content | Heavy; use textarea unless formatting is required |  |

## Navigation

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Header](https://component.gallery/components/header/) | Identity and main navigation at the top | Keep it the same across pages | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/landmarks/) |
| [Footer](https://component.gallery/components/footer/) | Secondary links and legal text | No primary actions | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/landmarks/) |
| [Navigation](https://component.gallery/components/navigation/) | Move between main areas | Mark the current item | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/landmarks/) |
| [Breadcrumbs](https://component.gallery/components/breadcrumbs/) | Show position in a hierarchy | Useless in flat sites | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/breadcrumb/) |
| [Pagination](https://component.gallery/components/pagination/) | Split a long set into pages | Keep the page in the URL |  |
| [Tabs](https://component.gallery/components/tabs/) | Switch panels of the same context | Not for steps in sequence | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/tabs/) |
| [Tree view](https://component.gallery/components/tree-view/) | Browse nested items | Deep trees get hard on narrow screens | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/treeview/) |
| [Skip link](https://component.gallery/components/skip-link/) | Let keyboard users jump to the content | First focusable element |  |

## Content

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Card](https://component.gallery/components/card/) | Summarise one item of a set | Make clear what is clickable |  |
| [List](https://component.gallery/components/list/) | Present sibling items | Use real list markup |  |
| [Table](https://component.gallery/components/table/) | Compare records across columns | Decide the narrow screen layout; editable cells are a grid | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/table/) |
| [Accordion](https://component.gallery/components/accordion/) | Collapse sections to shorten a page | Do not hide what everyone needs | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/accordion/) |
| [Carousel](https://component.gallery/components/carousel/) | Rotate through a few pieces of media | Often missed; never autoplay without pause | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/carousel/) |
| [Hero](https://component.gallery/components/hero/) | Introduce a page with a headline and one action | Marketing pages, not tools |  |
| [Heading](https://component.gallery/components/heading/) | Title a page or section | Keep levels in order |  |
| [Quote](https://component.gallery/components/quote/) | Highlight words from a source | Name the source |  |
| [Avatar](https://component.gallery/components/avatar/) | Identify a person or account | Fallback to initials |  |
| [Badge](https://component.gallery/components/badge/) | Short status or category | Colour is not the only signal |  |
| [Icon](https://component.gallery/components/icon/) | Support a label or save space | Needs an accessible name when alone |  |
| [Image](https://component.gallery/components/image/) | Show a picture | Alt text, or empty alt when decorative |  |
| [Video](https://component.gallery/components/video/) | Play recorded content | Captions and controls |  |
| [File](https://component.gallery/components/file/) | Represent an attachment or download | Show type and size |  |
| [Separator](https://component.gallery/components/separator/) | Divide groups of content | Try spacing first |  |
| [Stack](https://component.gallery/components/stack/) | Space children evenly in one direction | A layout helper, not a visible component |  |

## Feedback

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Alert](https://component.gallery/components/alert/) | A message that must be noticed, in place | Too many and none is read | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/alert/) |
| [Toast](https://component.gallery/components/toast/) | Brief confirmation that goes away | Never the only place for an error or an action |  |
| [Progress bar](https://component.gallery/components/progress-bar/) | Show how much of a task is done | Unknown duration: spinner |  |
| [Progress indicator](https://component.gallery/components/progress-indicator/) | Show the current step of a sequence | Label the steps |  |
| [Spinner](https://component.gallery/components/spinner/) | Short wait of unknown length | Long waits need text |  |
| [Skeleton](https://component.gallery/components/skeleton/) | Hold the layout while content loads | Match the final shape |  |
| [Empty state](https://component.gallery/components/empty-state/) | Explain why there is nothing and what to do | Differ first use, no results and error |  |

## Overlays

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Modal](https://component.gallery/components/modal/) | A short task or confirmation that blocks the page | Trap and return focus; not for long forms | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/) |
| [Drawer](https://component.gallery/components/drawer/) | A side panel for detail or a secondary task | Becomes full screen or bottom sheet on mobile |  |
| [Popover](https://component.gallery/components/popover/) | Extra content anchored to a control | Opens on click, closes on Escape |  |
| [Tooltip](https://component.gallery/components/tooltip/) | Name or hint for a control | No essential or interactive content | [pattern](https://www.w3.org/WAI/ARIA/apg/patterns/tooltip/) |

## Utilities

| Component | Use for | Watch out | APG |
|---|---|---|---|
| [Visually hidden](https://component.gallery/components/visually-hidden/) | Text for screen readers only | Not for focusable controls unless shown on focus |  |

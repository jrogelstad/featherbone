# Status badges: colored ovals in place of status icons

Status: plan, nothing built. Written 2026-11-22.

## Goal

Every document's status shows as a small colored oval carrying the status
word, in lists and on forms, instead of an icon. The color comes from the
display styles in SupplyChain's Common module, so one place decides what
"warning" looks like.

## The color map (decided with John, 2026-11-22)

| Style | Color | Statuses |
| --- | --- | --- |
| `WARNING` | orange | Draft, Pending, Unexploded, Incomplete, Unposted, Shipping, Receiving |
| `ACTIVE` (new) | green | Active, Back order, In process, Won |
| `DISABLED` | gray | Inactive, Closed, Cancelled, Lost, Shipped, Received, Issued, Void |
| `HIGH` | red | On hold, Error |
| `EMPHASIS` | blue | Sent |

Rules that go with it:

- **Error, then On hold, beat the ordinary status.** A held work order shows a
  red "On hold" badge, not its Active badge. This is how the icons already
  behave (`error`, then `front_hand`, then the status icon).
- Shipping (sales order) and Receiving (purchase order) are orange until the
  shipment or receipt is posted; Closed is gray after.
- Quote engineering review (the status added for configured products): Pending
  review orange, Approved green, Rejected red, Not required shows nothing.
- The sales order and work order **plan status** keeps its colored icons. It is
  a second indicator beside status, not the status.

## What exists today

- **Display styles** are records (`Style`: name, color, background color, font
  weight, underline), shipped in `common/styles.json`. `WARNING` (#ffa500) and
  `HIGH` (#ff0000) are in Common; `DISABLED` (#c0c0c0) is in Core's data;
  `EMPHASIS` is blue (#0000ff). A green exists as `ALT-EMPHASIS` (#008000);
  `ACTIVE` is a new, separate style so its meaning is not tied to emphasis.
- **Status icons** are calculated properties named `statusIcon`, `format:
  "icon"`, with a `.style` function naming the style and a `.title` function
  holding the label. The client draws them in `formats.icon.tableData`
  (`client/core.js`), and `table-widget.js` `handleStyle` tints the cell.
- Forms and sheets reference the property by name (`attr: "statusIcon"`), four
  times in SupplyChain's `forms.json` and in the sheet columns of JobShop's
  `workbooks.json` (Make 5, Items 3, Alerts, Buy, Execute, Sell and Ship 2
  each, Count, Settings and Stock 1 each).

## Design

### Featherbone (Core)

1. **New property format `badge`.** A string property, usually calculated,
   whose value is the label. It draws an oval holding the label text, colored
   from the property's `style` (the existing hook, so no new wiring in models).
   Like `icon`, it has a read-only editor so forms can show it with `attr`.
   Added next to `formats.icon` in `client/core.js`, the table cell and the
   form field both use it.
2. **Look.** Text and border take the style's color; the fill is a light tint of
   the same color, so one style gives one badge in light and dark mode. Gray
   needs the most care: #c0c0c0 text on white fails contrast, so the badge uses
   a darker mix of the style color for the text while the fill and border keep
   the true hue. The style's `hasBackgroundColor`, weight and underline are not
   used by badges. CSS goes in `featherbone.css` beside the existing icon rules,
   with dark-mode values.
3. **Why not a new style kind.** The styles already carry a color, and badges
   only need that. Nothing in the `Style` feather changes, and existing text
   uses of `WARNING` and `HIGH` look the same as today.
4. **Tests.** Unit tests for the format (label shown, empty value shows
   nothing, style applied, readonly), and the color mix for each of the five
   styles against light and dark backgrounds.
5. Version bump (Core 3.0.0-alpha.30) with a CHANGELOG entry and the upgrade
   note, since a new format needs the client rebuilt and installs pick it up.

### SupplyChain, Common

1. Add the `ACTIVE` style (green) to `common/styles.json`.
2. One shared helper, so no document repeats the map: given a status label it
   returns the style name from the table above (`f.statusStyle(label)`), and a
   second helper builds the calculated badge property for a model from its
   label function. Every document then states only how it finds its label and
   its override (error, on hold).
3. Keep the property names (`statusIcon`) in the first pass. Forms and sheets
   then keep working unchanged apart from column width, and the rename to
   `statusBadge` can be one separate pass. The name is misleading once it holds
   a badge; the cost of renaming now is the four forms plus about twenty sheet
   columns in JobShop.

### SupplyChain, per document

| Document | File (calculated property) | Statuses and labels | Overrides |
| --- | --- | --- | --- |
| Product (item) | `stock/module.js` `item` | Pending, Active, Inactive | none |
| Sales order | `sell/module.js` `salesOrder` | Incomplete, Pending, Active, Shipping, Back order, Closed | On hold |
| Sales order line | `sell/module.js` `salesOrderLine` | Pending, Active, Closed | On hold |
| Work order | `make/module.js` `workOrder` | Unexploded, Pending, Active, In process, Closed | Error, On hold |
| Work order operation | `make/module.js` `woop` | Pending, Active, In process, Closed | On hold |
| Work order requirement | `make/module.js` `woReq` | Pending, Active, In process, Closed | manual add shown as a warning |
| Purchase order | `buy/module.js` `purchaseOrder` | Pending, Active, Receiving, Back order, Closed | none |
| Purchase order line | `buy/module.js` `purchaseOrderLine` | Pending, Active, Back order, Closed | none |
| Shipment | `stock/module.js` `shipment` and `ship/module.js` | Pending, Shipped, Void | On hold |
| Invoice | `bill/module.js` `invoice` | Active, Closed | none |
| Receipt, work order issue | `stock/module.js`, `make/module.js` | Pending, Received; Pending, Issued | none |

The labels already exist in each model's `.title` function and in the
`dataList` of each status property, so the badge reads the label the user
already sees.

Not converted unless you say so: the operation completion, outside process,
proposed-cost and physical-count indicators, and the shipment **pack** status
(Not started, Partial, Complete). They are not documents on your list.
"Unposted" lives in accounting (journals), which also is not on the list.

### JobShop

The sheets name the columns, so no column changes are needed, but each icon
column is about 40 pixels wide and a badge is as wide as its word ("Back
order", "Pending"). The Sell, Buy, Make, Items, Ship and Execute sheets need
their status column widened, about 100 pixels. Done in `workbooks.json`, one
pull request.

### Configurator (quotes)

- `Quote` and `QuoteLine` get a `statusBadge`-style calculated property for
  Draft, Sent, Won and Lost, with the engineering review status as its own
  badge beside it, per the rules above. The review-status column and form field
  added earlier switch from text to the badge format.
- The Quotes sheets and the quote form pick up the badge; the generated build
  script carries the width change.

## Order of work

Each step is its own branch and pull request, in this order:

1. Core: the `badge` format, CSS, tests, version and changelog.
2. SupplyChain Common: `ACTIVE` style and the shared helpers, with tests.
3. SupplyChain documents, one module per branch: sell, buy, make, stock and
   ship, bill. Merge after Core and Common.
4. JobShop: widths.
5. Configurator: quote badges.

Core and SupplyChain have to land together or the badge format is unknown to an
older client; the helpers fall back to the icon when the format is missing.

## Done when

- Every document above shows an oval badge in its list and on its form, with
  the colors in the table.
- A held or errored document shows red.
- Light and dark mode both read; gray text passes contrast.
- No status is shown by an icon alone anywhere on the list.

## Open points

- Keep the `statusIcon` property names for now, or rename in the same pass?
- Pack status, operation completion, outside process, proposed cost and
  physical count: leave as icons, or badge them too?
- "Unposted": which document should carry it? Journals in accounting is my
  guess.

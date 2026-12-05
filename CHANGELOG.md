# Changelog

Notable changes to Featherbone. Dates are the day the work landed on
`master`.

## Unreleased

* **Installed packages survive a redeploy.** Every package installed on the
  server (from the console or `install.js --package`) is also kept in the
  manager's `"$package"` table, `node_modules` included, and a server that
  finds one missing from `modulesDir` -- as after a NodeChef redeploy --
  puts it back at boot without npm. A copy failing its checksum is logged
  and skipped; removing a package removes its copy. `packageStore: false`
  turns it off. The table is made on first install; reinstall to pick up
  the code (`Core` 3.0.0-alpha.32). Packages installed before this are not
  in the store until installed again.

* **Fixed: the upgrade could hang forever.** Reading the business date waited
  on a lock the installer's own open transaction held on the settings table,
  and the installer was waiting for that read, so `install.js --manager` (and
  any instance upgrade) sat idle. The read now gives up after 200 ms and
  treats it as no business date. Reinstall (`Core` 3.0.0-alpha.31).

* **Status can show as a colored oval.** A new property format, `badge`,
  draws its value (usually a status word from a calculated property) as an
  oval colored by the property's `style`, in lists and on forms, so a model
  names a display style and nothing more. The fill, border and text are made
  from the style's color, which keeps gray, orange and green readable in light
  and dark mode. An empty value draws nothing. Client only, nothing to
  reinstall (`Core` 3.0.0-alpha.30). See `docs/status-badge-plan.md`.
* **An instance can pin "today".** A new global setting, `businessDate`
  (`yyyy-mm-dd`, empty by default), makes `f.today()` and `f.now()` answer
  with that date in the browser and on the server, so a demo anchored on a
  fixed date no longer needs every date moved forward by hand. New
  documents, date defaults, revision pickers, currency effective dates and
  the dashboard's as-of use it; `created`, `updated`, sessions and locks keep
  the real time. A banner on every screen says when it is on. The settings
  screen refuses to set it on a production instance (clearing it, or saving
  the value already stored, is always allowed); the demo data loader writes it
  straight to the settings row from its anchor. **Run
  `node install.js --instance <name>`** (new settings property; `Core`
  3.0.0-alpha.29). See `docs/business-date-plan.md`.
* **Building an instance from the one you are signed in to.** The build
  took a connection on the caller's own instance to say who was asking,
  and then ended that instance's connection pool, because Postgres
  copies a database only while nothing is connected to it. `pool.end()`
  waits for every connection still lent out -- that one included, and it
  could not go back until the build it had been lent to returned -- so
  cloning the instance the administrator was signed in to, usually the
  only source an installation has, hung there and stayed hung. The
  instance was left holding a pool that had been ended, so every request
  to it answered "Cannot use a pool after calling end on the pool" until
  the server was restarted. The build now reads the caller's name and
  organization without holding a connection at all; a pool leaves the
  cache before it is ended rather than after, so the next request builds
  a fresh one; and a source that still has connections of its own is
  reported as that, rather than as Postgres's "source database ... is
  being accessed by other users".
* **Building an instance only offers sources it can be built from.** The
  Create dialog on the Instances screen listed every database on the
  cluster: it concatenated the unregistered databases the Register dialog
  offers, which answer a different question, onto the cluster's templates.
  Choosing one that is not a Featherbone database -- another application's
  database on the same server -- cloned it without complaint and then
  failed several steps later inside the clone with `relation "$settings"
  does not exist`, leaving behind a tenant row and a provisioning record
  for a database the rollback had already dropped, which the server then
  reported as unreachable at every start. The dialog now offers the
  cluster's templates and this installation's own instances, and starts on
  the first of those rather than on a template that need not be in the
  list at all; the build itself refuses a source that is neither, before it
  writes anything. Client change: restart the server.
* **Adding and removing a package shows that it is working.** Unpacking a
  package and running npm for its libraries can take several seconds with
  nothing on screen. The platform console's "Packages on this server" now
  shows what it is doing and a moving bar for Add package and Remove until
  the server answers, and the Modules page's Install shows a "Processing"
  note in the corner the same way. `node install.js --package` names the
  package and says each slow step ("Unpacking ...", "Installing its
  libraries with npm"). Client change: restart the server.
* **Install can install a package's libraries on Windows.** It ran `npm`
  by that name, but on Windows npm is `npm.cmd`, which Node cannot start
  without a shell, so any package with dependencies (SupplyChain) failed
  with "spawnSync npm ENOENT". Windows now runs `npm.cmd` through a shell;
  elsewhere nothing changes. Nothing to run on an existing installation.
* **A package is found however many folders it is wrapped in.** A zip
  downloaded from a repository holds one folder named after it, and
  extracting that zip makes another around it; Install found the package
  only in a zip wrapped once, and not at all when a folder (rather than a
  zip) was named, or when it was wrapped twice -- "No readable
  manifest.json". The nearest folder holding a `manifest.json` is now the
  package, up to four folders down, for a zip, an `npm pack` tarball or a
  folder alike. A package's own subfolders carry manifests too and are
  never mistaken for packages; two packages at the same depth are still
  refused. A package refused for any reason now also clears away the
  folder it was unpacked into, which it used to leave in the temporary
  directory. Nothing to run on an existing installation.
* **Node 24 or newer is required.** The floor was 20 (`engines` in
  `package.json`, the README, the test README). Every installation runs 24
  or later, so the older versions are no longer kept working for. Nothing
  changes in the code; npm will now warn when it installs on an older Node.
* **The server starts and answers on Node 26.** It called `res.writeHeader`,
  an old alias of `writeHead` that Node 26 removed, so the first request for
  the instance picker, a download or a passkey step crashed the whole server
  with "res.writeHeader is not a function". All eleven calls (`server.js`,
  `services/webauthn.js`) now say `writeHead`, which every supported Node
  has. Nothing to run on an existing installation.
* **A fresh install works on Postgres 15 and later.** Run as a superuser
  (`node install --username postgres ...`), the installer made the manager
  database as that superuser and then built its tables as the service
  account, which Postgres 15 refuses: ordinary roles can no longer create
  in a database's `public` schema. A database that is not installed yet
  is now handed to the service account first, on 15 and later only. The
  failure was also hidden: `scripts/tables.js` ignored the error of about
  twenty of its statements, so the install reported "current transaction
  is aborted" instead of the cause; it now reports the cause. The install
  also no longer creates a Postgres role `everyone` or grants it, which
  nothing has read since memberships moved to `role_membership` and which
  the service account may not create. The service account is also made
  able to create databases (`CREATEDB`, nothing wider), which the
  Instances screen and `--instance` need and the installer never gave it;
  an account an earlier install made gets it the next time the installer
  runs with superuser credentials, and until then `--instance` without
  them says so instead of "permission denied". Nothing else to run on an
  existing installation.
* **A database can take over its own authorizations.** A new setting,
  `isLocalAuthorization` in the global settings (off by default), says who
  owns the grants on feathers. Off, nothing changes: the grants packages
  declare are the ones in force and an install or upgrade rewrites them.
  On, an install or upgrade leaves the grants of a feather that is already
  here alone, so what an administrator set is not undone; a feather a
  package brings new still starts with what the package declares. Also,
  a feather saved with no grants listed on an update now leaves its grants
  as they are, which the note in `scripts/services.js` always said it did
  but which revoked them all. **Run `node install.js --instance <name>`**
  (new settings property; `Core` 3.0.0-alpha.28).
* **The CAD viewer's drawing fits its box.** The viewer drew at its own
  default size, 800 by 600, in a box made 520 high, so the bottom of the
  drawing and its axes marker spilled over the file drop box below. It is
  told the size of the box once the model is drawn.
* **A package can give its workbooks their grants.** The `authorizations`
  in a package's `workbooks.json` were ignored on install, so a new
  database had workbooks only a super user could open. They are now given
  to a workbook the package creates, naming any role that is missing. A
  workbook that already exists keeps the grants it has, so an upgrade
  never undoes a change an administrator made.
* **A reader can leave a note.** `Note…` on a list cell needed update
  permission on the record, so a buyer could not tell production a part
  would be late on a work order. A note is kept apart from the record and
  changes nothing in it, so reading the record is enough. A format for
  everyone still needs update.
* **A spinner while a CAD drawing loads.** The CAD viewer shows a spinner
  and a short note over its canvas while a dropped file is read and while
  the viewer builds the model, so it is clear the page is working.
* **No scroll bar in the wait spinner.** The large spinner shown while a
  record saves turned inside a dialog that scrolls, and the swing of its
  rotated ring made the dialog grow a scroll bar. The ring now clips its
  own overflow.
* **A list can give its rows in an order of its own.** A table shows the
  rows in the order `displayOrder()` returns when the list has one, so a
  child array shown as a tree can follow its levels without being
  reordered (a child array's order is part of what is saved).
* **A tree list can name its indent column.** `createList` takes
  `indentColumn`, the attribute whose cell carries the chevron and the
  indent of an `indentOn` tree; without it the first column does, as
  before.
* **Module routes called with a trailing slash.** SupplyChain's client
  calls several routes (convert planned purchase, plan supply, count
  create and post, inventory report, bill of lading) with a trailing
  slash, which found no route and answered 404. The slash is ignored.
* **A feather that inherits `CadModel` links to its own page.** The link a
  model writes to itself (and the one the form fills in before the first
  save) now names the record's own feather, not `CadModel`, so a package
  feather such as SupplyChain's `EngineerCadModel` opens on its own form.
* **A STEP import keeps what a bill of material needs.** Each node of an
  imported model carries `source_name`, the name its file gave it before a
  repeat among its siblings was made unique ("Knob (2)" is "Knob"), and a
  leaf that is one of several solids of a part is marked `body`. The viewer
  ignores both.
* **A STEP import keeps the assemblies below the first level.** The
  STEP reader (occt-import-js) flattens everything under the first level of
  an assembly, so a sub-assembly's parts arrived as a bare list of solids.
  The import now reads the file's own product structure (`cad.stepAssembly`)
  and puts the parts back under the assemblies they belong to, when the file
  and the reader agree on what is there; otherwise the model comes in as
  before. `source_name` keeps a name as the file wrote it, slashes included
  ("3-PLYWOOD-BIRCH-3/8"), though the viewer's own name and id still have
  them replaced.
* **Resource links to a page in the app open in place.** A resource
  link whose `resource` is a route in Featherbone itself (a CAD model's
  `#!/edit/cad_model/...`) now opens the way a link to any other record
  does, in the same window, instead of in a new tab. Links to files and
  web pages still open in a new tab, and Ctrl, Cmd or Shift click still
  opens an app link in one. Back or Done on the page it opens returns to
  where the link was followed, not to the home page. The link under the field now draws its icon
  the way lists do, so a CAD model's cube shows there too, and a link
  with no icon shows a document rather than the word "resource".
* **3D models, as records.** A new core feather, `CadModel`, inherits
  `ResourceLink`, so a model is offered wherever a link to a drawing is
  chosen (a product's drawing, an item document) and opening that link
  goes to the model's own page, which draws it with three-cad-viewer.
  Drop a STEP, STL or three-cad-viewer `.json` file on the page, or
  choose one: it is read in the browser (STEP by occt-import-js, which is
  WebAssembly and loads only when a model is opened), and the record
  keeps the shapes, its `revision` (a whole number, 1 or more), `units`
  and the file's name. SolidWorks `.sldprt` and `.sldasm` are not read;
  the page says to Save As STEP, and a `.slddrw` to save the PDF. The
  shapes are kept as JSON text in `model`, up to 4.5 MB: the server
  camel-cases the keys of any object property it returns and drops those
  starting with an underscore, which breaks the viewer's snake case
  format. The navigation lives in the module that wants it (JobShop puts
  it under Engineering). Adds `three-cad-viewer` and `occt-import-js`
  (the latter LGPL-2.1, loaded as a separate file). Run `npm install`,
  restart and `node install.js --instance <name>`. Core
  3.0.0-alpha.27.
* **A list's row menu is no longer hidden behind its totals row.** The
  menu had no layer of its own, so the list's sticky header and footer
  painted over its middle. Client only, no install. Core
  3.0.0-alpha.26.
* **The row menu of a list inside a form opens at the click.** A right-click
  in a child list (order lines, say) opened its menu far down the
  screen: it was positioned absolutely against the form's tab instead
  of the window. It is now fixed to the click, so every list agrees.
  Client only, no install. Core 3.0.0-alpha.25.
* **The format dialog's choices line up.** Apply to, Who and Where now
  sit in one grid, so the first option of each is above the next, and
  the usual choice -- the default -- is on the left: Whole row, Everyone
  and Everywhere, then Cell, Just me and Just here. Client only, no
  install. Core 3.0.0-alpha.24.
* **Upload is a menu item, not a button.** On a resource link field the
  Upload action now sits in the field's own menu (the label button, after
  Search, Open and New) instead of a button beside the input, and is
  disabled with the reason on hover when the field is read only. Dropping
  a file on the field still works. Client only, no install. Core
  3.0.0-alpha.23.
* **Resource links take a file again.** Dropping a file on a resource
  link field, or the new Upload button beside it (and in the cell
  menu), uploads it to the instance and links it, as it did before
  upload was switched off for want of storage that survives a deploy.
  A name the instance already holds, or a file over `fileUploadMaxMB`,
  is reported rather than failing silently. Core 3.0.0-alpha.22, no
  install.
* **The list format dialog remembers its choices.** Saving a format
  remembers its target (cell or row), who it is for and where it
  applies, per user and per browser, and the next dialog opens there;
  with nothing remembered it opens on the whole row, for everyone,
  everywhere. A format already showing on the cell still opens on its
  own settings. A choice only counts where it can: no "just here" in a
  list with no place of its own, no "everyone" without update
  permission. Also fixes the cell menu demanding update permission for
  `Format…`, which kept read-only users from the private formats they
  are allowed: `Format…` needs only a readable record, `Note…` still
  needs update. Client only, no install. Core 3.0.0-alpha.21.
* **Uploaded files are kept in the instance's database.** `/do/upload`
  used to write to `files/upload`, which a redeploy wipes on a host that
  rebuilds its file system, and which every instance on the server
  shared. The bytes now go into a `"$file"` table in the instance, are
  served at `/<db>/files/upload/<name>` to its signed-in users (ETag,
  images and PDFs inline, anything else as a download), and are refused
  above `fileUploadMaxMB` (new setting, 25 by default) with a 413 the
  widget now reports. `overwrite` is honoured at last. The client builds
  every upload address with `f.uploadUrl`. A name the instance does not
  hold is still looked for in `files/upload`, and the old
  `/files/upload/<name>` route stays for links already made. Printing
  reads the logo from the table and prints without one, with a log
  line, when the instance does not hold it. **Run `node install.js
  --instance <name>` on each instance** (self upgrade does it) to create
  the table. Adds a regression suite, `test/api/file-uploads.test.js`.
  Core 3.0.0-alpha.20.
* **About, and a REST API reference.** An Info button beside the bell
  on every screen opens an About dialog: what Featherbone is, the
  framework version, each module the instance deployed (sub-modules
  under their package, collapsed until opened) and the software
  underneath (Node.js, PostgreSQL, Express, node-postgres, Mithril, the
  operating system).
  Its REST API button opens `/<db>/api`, where Redoc renders the
  instance's own OpenAPI document from `GET /<db>/openapi.json`. That
  document is assembled on request from core's `openapi.json` (which
  replaces the stale `server/api-base.json`), a path set and schema for
  every feather in the instance's catalog, and the `openapi.json` each
  deployed module carries beside its manifest, its paths prefixed the
  way module routes are. Each source is its own tag group. A unit test
  fails when a route the server mounts is missing from core's document,
  or the document names one it doesn't mount. This replaces the old
  plumbing: the installer no longer tries to write `api.json` into a
  sibling `featherbone-docs` checkout, and the server no longer offers a
  root `/api.json`.
  Adds `redoc` (3.0.1) as a dependency: run `npm install`.
* **`npm run build:client` builds the production client.** It bundles and
  minifies every module script `index_debug.html` names into
  `client/clientmin.js` and writes `index.html` to match, so the two pages
  can no longer drift. The bundle had not been rebuilt since 2.2.0 and was
  missing nine components (the ribbon, the toolbar, the dashboard, the Users
  and Instances screens, the connection banner and four more), so none of
  them appeared without `"debug": true`; `index.html` also lacked the print stylesheet. A unit
  test fails when `index.html` is not what the debug page produces, or a
  client file is left out of the bundle. Rebuild after changing anything
  under `client/` (`npm run build:client -- --check` says whether it is
  due). Adds `esbuild` as a dev dependency.
* **The dashboard can be drilled into.** Clicking a row on a measure
  tile opens the records that add up to it, in a modal list with a
  worksheet's manners: search (with a clear), sort, filter, export,
  print, and a totals footer that adds up to the figure that was
  clicked. The list is a copy of a worksheet's configuration, never a
  reference to one, so reconfiguring or deleting a worksheet cannot
  break drilling in. It is a view onto figures rather than a place to
  work: no edit mode, no import, and none of the inspiring worksheet's
  own actions. Double-clicking a row opens that record as its own page,
  with the back button; coming back to the board brings the list back
  with it. A source offers all this by answering `drillFor(tile, row)`;
  one that says nothing leaves its rows as they were. SupplyChain's
  revenue tiles answer it first, listing the invoice lines behind a
  figure by customer, product, product category, product group or site.
* **Tiles move and resize in steps half the size.** The board is 24
  columns by 16 rows rather than 12 by 8, so a tile that was a little
  too big or a little too small for its contents can be made to fit.
  Nothing on screen changes size: saved layouts, the working draft,
  the tiles a package ships and the defaults a module registers are all
  in the old units and are scaled on the way in, and a layout saved from
  now on records the board it was saved on.
* **Inventory joins the dashboard.** Value and quantity on hand, grouped
  by product, product category, product group or product source, and an
  Inventory Value metric with the balance a year earlier beside it and
  twelve month-end balances as its history. Inventory is a balance
  rather than a flow, so its tiles have no period to choose: they say
  what is on hand at the reporting date (SupplyChain).
* **A package can carry its own icon**, a sibling `icon.png`, `.jpg`,
  `.jpeg` or `.svg` beside its manifest, which replaces the Featherbone
  quill in the ribbon and in the browser tab. It travels with every
  export, the way a package's title does, because it says which
  application this is rather than being part of any one screen.
* **A package's wallpaper now blends across the whole dashboard**, title
  bar and As-Of line included, rather than stopping at the tile grid,
  and fills the page whatever shape the image is. The banner carrying
  the dashboard's name keeps a readable surface that fades out to the
  right, so the title is legible over a busy picture.
* **Exporting a module carries the dashboard layouts people built.**
  Save Layout records no module, so every layout built on the Home tab
  had a blank one and belonged to no export: a package shipped the
  wallpaper and none of the boards.
* **Lists keep their totals on screen.** The interface is drawn at a
  zoom, and a list measured the room it had in real pixels but then
  claimed it in zoomed ones, so every list was about 13% too tall for
  its window and the totals footer sat below the bottom of the screen.
* **The due-date histogram starts where the data does.** Its lookback is
  a fixed number of periods, so a report whose data began part way
  through the window opened on a run of empty columns.

* **The Users screen says what an administrator's badge reaches.** A
  platform administrator wore "platform" and "admin" at once, which said
  the same thing twice now that the tiers are a hierarchy. There is now
  one badge for the highest authority the person holds, and hovering it
  says what that authority covers -- every organization, or the named
  organization and every instance it owns. Needs `"debug": true` until
  `clientmin.js` is rebuilt.
* **A platform administrator administers every instance.** Being a super
  user inside an instance was raised from the owning organization's own
  appointments, and a platform administrator is appointed over no
  organization, so one could create, clone and drop an instance and still
  not read a row in it. Sign-in and profile creation now recognise the
  platform tier as well. A suspended platform administrator inherits
  nothing, and anyone already marked a super user keeps it. ADR-001
  revision 5.
* **An organization administrator's profile is corrected at sign-in.**
  Being made a super user of the organization's instances happened only
  when someone was appointed or granted, so an administrator whose
  profile predates that (or who was appointed before it) still saw few
  workbooks. Signing in now raises the profile when the manager says the
  person administers the organization. It never lowers anything, and
  asks the manager at most once a minute for anyone who is not one.

* **A sign-in link that no longer works lands on the sign-in screen.**
  An emailed link (new account, invitation, password reset) that is two
  days old, or that the server can no longer honour after a restart, used
  to end on the server's own error page. It now goes to the instance's
  sign-in screen with the user name already filled in and a line saying
  the link has expired; a password or Forgot password is all that is
  left. The reason is in the server log. A two-factor confirmation code
  is unchanged. The client part needs `"debug": true` until
  `clientmin.js` is rebuilt.
* **Sign-in links no longer carry secrets.** The link mailed for a new
  account, a password reset, an invitation or a second factor is signed
  but readable by whoever holds it, and it used to carry the whole
  request behind it: a new account's password, the password just typed
  at sign-in, and the instance's Postgres credentials. It now says only
  who it is for and which database, and the instance is looked up again
  when it is used. A second-factor code travels as a keyed hash, so the
  code can no longer be read out of the link it guards. Anyone who was
  mailed one of the earlier links should treat the password it carried,
  and the database password, as exposed.
* **Install tells you how it went.** The Modules page's Install answers
  what it installed and where, and a deployment that fails says which
  package, which database, why, and that the instance is still held in
  maintenance. The page shows both as a dialog (the bundled
  `clientmin.js` is not rebuilt, so that needs `"debug": true` until it is).
* **An organization administrator is a super user in the organization's
  instances.** The platform is administered from its own console, but
  an instance is administered by the people its organization appointed,
  and who may open a workbook is set on the workbook, so they have to
  see them all. Appointing somebody raises the flag on their profile in
  every instance they reach, a profile made for them (on a grant or a
  first sign-in) has it, and standing them down lowers it. Whoever was
  made a super user some other way loses it when stood down, because the
  flag cannot say which reason put it there. Appoint again, or grant the
  instance again, to repair a profile made before this.
* **The ribbon shows a category only when you have a workbook in it.**
  Somebody who may open one workbook of a dozen categories sees one tab,
  not eleven empty ones.
* **A package's mail no longer fails for people who may not change
  Settings.** The organization's mail account is now read as the
  installation's service account, not as whoever's action sent the
  mail. Read as an ordinary user (the reporter of a ticket), the
  encrypted password comes back blank and the send failed with
  `Missing credentials for "PLAIN"`. A refused sign-in with no user
  name or password now says what to enter and where.
* **A package's mail uses the organization's account.** `sendMail`
  called from inside an instance with no server named now sends through
  the account entered under Settings, falling back to `config.json`
  only when the organization has none. Before, Tracker's notice of a
  new issue went through `config.json` alone and, on a server without
  SMTP set there, failed on "connect ECONNREFUSED 127.0.0.1:465" and
  took the save with it.
* **A package's triggers and routes work as soon as it is deployed.** A
  deployment ended without telling the database its registered code had
  changed, so a package installed on a running server did nothing until
  the server restarted (Tracker's mail on a new issue, for one).
* **A person you add is in the instance's lists straight away.** Adding
  a user, or granting an existing one an instance, now makes their
  profile (`user_account`) there at once. Before, it appeared at their
  first sign-in, so until then they were missing from the "user account"
  field on a record and every other list of people. Granting again
  repairs an account that was granted before this.
* **Routes come from the package on disk.** A module's `routes.json` is
  read per database, from the version that database deployed, instead of
  one process-wide mount per path. A package without one keeps using the
  database's `_route` rows. ADR-002 section 11.

## 3.0.0-alpha.1 — 2026-10-18

The first alpha of 3.0. Everything an installation is made of changed
shape: who a user is, where a server's code comes from, and what a
deployment does. **An installation cannot be moved to 3.0 by copying
files over 2.2.0** — see *Upgrading* below, and take a backup first,
because the identity migration is one way.

### Identity and tenancy (ADR-001)

* **Manager and instances is the only shape.** Every installation is one
  **manager** database — the registry of instances, the identities and
  the sessions — plus any number of **instance** databases holding
  application data. The manager is never routable; there is no URL for
  it. Each database carries a one row `"$db"` marker recording its kind,
  schema version and mode, and says for itself which banner to show.
* **Sign-in is by identity, and nothing else.** Passwords are verified in
  Node against the manager's `identity` table (scrypt), and
  `access_grant` is the boundary for entering an instance. No user is a
  Postgres login role any more, the service account no longer needs
  `CREATEROLE`, and the `authStrategy` setting is gone. Imported md5 and
  SCRAM verifiers are re-hashed on first sign-in, so existing passwords
  keep working.
* **An identity belongs to an organization.** The same username in two
  organizations is two people with two passwords, proved by test rather
  than asserted. Accounts lock after the fourth failed attempt, and every
  privileged change is written to `admin_audit`.
* **Three administrative tiers:** platform, organization and instance
  (a tenant super user, limited to the instance they signed in to).
* **Sign in without naming a database.** The root URL is an instance
  picker: authenticate against the manager, then choose from the
  instances your grants allow. Access to an instance is proven on entry,
  so a revoked grant shuts the door at the next one rather than at
  session expiry.
* **A platform console at `/platform`,** the one screen that crosses
  organizations: create and rename organizations, appoint their first
  administrator, open and close them, and see every instance on the
  installation with its owner, state and connection.
* **Users and Instances screens** inside each instance, for identities,
  grants, the audit trail, and registering, attaching, opening and
  closing instances.
* **Passkeys and the second factor belong to the identity** and to the
  organization: credentials and single-use challenges live in the
  manager, the signature counter is enforced, and
  `organization.isTwoFactorRequired` decides the envelope per
  organization.
* **Single sign-on through Microsoft Entra ID** (OIDC via
  `openid-client`): a provider per organization, `(issuer, subject) →
  identity` federation, and just-in-time provisioning from group claims.
  Platform administration is never a claim. *The round trip has not yet
  been run against a real directory — see Known gaps.*
* **The instance lifecycle is on screen:** resumable provisioning from a
  template, drop, and copying a quiet instance into a template. Expired
  demos are closed by the server's own hourly sweep and dropped once
  they have been expired longer than `demoGraceDays` (30 by default; 0
  never drops).
* **Multi-node:** `datasource.claimWork(key, seconds)` is the
  once-across-nodes primitive, sessions no longer resave, and tenant
  pools are bounded by `pgTenantPoolSize` and `pgTenantIdleTimeout`.

### Packages on disk (ADR-002)

* **Install and Deploy are two acts.** `install.js --package <dir|tarball>`
  registers a package on the server and touches no database;
  `--deploy <module>[@version] --instance <db>` holds that instance,
  applies the manifest, records the version and lets it go. `--packages`
  lists what the server holds. A failed deployment leaves the instance
  held, deliberately.
* **Module code comes from disk,** server services and the client script
  both, for the version that database deployed, with the old table rows
  as the fallback. A database's own catalog, routes and service registry
  are its own.
* **`ModuleNpm` is retired:** a module declares its libraries in its own
  `package.json` and they are loaded from its own version directory.
* **Maintenance is a state on the registry row.** A held instance answers
  503 with an explanation for everything but its own pages, sign-in and
  the administration routes, and only a platform administrator may sign
  in to it. Both ends audited.
* **A fleet view** on the Instances screen: what each instance carries,
  how many of its modules are behind a package the server holds, and
  Deploy for the row. A group deployment applies one version to a named
  list of instances one after another, so the outage rolls rather than
  landing on everyone at once.
* **An instance says which half it is on** — `N behind`, `N from rows`,
  `N adrift` — and a write to a disk-served module's code is refused
  rather than silently overwritten on the next load.

### The interface

The application looks and navigates differently. This is the most
visible change in 3.0 and the one an existing user meets first.

* **A ribbon replaces the vertical navigator.** Navigation is two levels
  instead of three: a row of category tabs above a ribbon of labelled
  button groups, in the manner of Office. A tab only changes which
  buttons show; it does not navigate. **Home** is a tab of its own
  (Accounts and Workbooks groups); the other tabs are categories of
  workbooks, because a demo with seventeen of them has far too many for
  one row. Worksheets become buttons in a contextual group, and the
  worksheet actions — New, Edit, Save, Delete, Undo, and the Sort,
  Filter and Aggregate list tools — move out of the toolbar above the
  grid into groups at the right end of the ribbon. The toolbar above a
  list keeps only its title and the search box.
* **A fresh style throughout,** built on CSS custom properties and
  modelled on the palette and controls of the author's other
  application, so the two are consistent rather than merely tidy. Grids
  are one table in one scroll box with a sticky header and footer, which
  is what makes a long list behave; toolbars, buttons, dialogs and form
  layout were reworked to match.
* **Dark mode,** following the operating system's preference.
* **Icons are IconPark SVGs** served through `f.icon(name, class)` from a
  name map, rather than an icon font. A name the map does not know is a
  missing icon rather than the word itself rendered as text.
* **A connection banner** that says when the server cannot be reached and
  clears itself when it can, from a lightweight `GET /api/ping` probe. It
  replaced three stacking blocking dialogs.
* **Row actions follow one pattern.** Clicking a row selects it; the
  actions are toolbar buttons at the right, enabled according to the
  selection, and the same actions appear on right-click. A button that
  does not apply stays where it is and is disabled, so the toolbar does
  not jump.
* **A disabled button says why on hover,** which plain Pure CSS prevents
  and this does not.

### Operations

* **Self upgrade at startup** (new in this alpha). A hosted installation
  is deployed by restarting the process, and often has nowhere to type
  an upgrade. Two switches, `selfUpgradeManager` and
  `selfUpgradeInstances`, run `install.js --manager` and
  `install.js --instance <name>` themselves before anything reads a
  database, for the manager and for every registered instance whose Core
  version is behind this checkout's. Off by default; a restart of a
  current installation runs nothing. See the README.
* **Settings an organization owns travel with it, not with one
  database.** A customer's letterhead and mail account used to drift
  between production, test and demo; a property marked
  `isOrganization` in its definition now lives against the
  organization in the manager instead, read and written through the
  same `/settings/<name>` every caller already used, with the screen
  staying put in the Home tab's Global group. Nothing is migrated: an
  organization with no row yet is answered from the instance's own
  values, which it still keeps a full copy of. The mail password is
  encrypted at rest in the manager the same way it was in the
  instance. **The logo** is a pointer now, not a `ResourceLink`
  relation -- a URL, or the name of a file uploaded to this server --
  on its own **Logo** tab between Address and SMTP Credentials. The
  box is a drop zone in the style of the Import / Export screens: drag
  an image onto it or use the **Choose File** control inside it, and
  the image replaces the prompt so you can see what is in use. Until
  one is set it shows the bundled Featherbone logo, which is also what
  printed forms fall back to; **Clear** returns to that, and a web
  address can still be pasted instead. Uploading is behind the
  existing `fileUpload` flag. A definition change, so run
  `node install.js --instance <name>` after upgrading or the tab shows
  a plain text box.
* **Upgrade, on demand, from the screen.** A restart is not the only
  way to bring Core current: the Instances screen and the platform
  console's fleet view each carry an **Upgrade** button beside
  **Deploy**, applying the checkout's own manifest to one instance (or,
  ticked on the fleet view, several in a row). The instance is held
  while it runs and let go after, audited both ways; a failure leaves
  it held rather than retrying. The fleet view's own **Core** column
  says which version each instance carries and whether it is behind,
  separately from **Carries**, which is the modules'.
* **Upgrade and Deploy show real progress.** Both screens poll a percent
  complete while the install runs, against a process id the caller
  chooses up front, so a long upgrade or deploy — fleet-wide ones
  especially — doesn't sit there looking stalled.
* **Every setting can come from the environment,** which is how a hosted
  installation is configured.
* **The edition is the platform's to set,** not the instance's. An
  edition decides what an instance offers, never what is possible.
* **Node 20 or newer** is required.

### Fixed

Among others: a tenant administrator could reset a user's password in
another tenant (the defect that started ADR-001); the instance registry
only ever grew, so a dropped instance kept its pool and its `LISTEN`
connection; eleven services each built their own pool for one database,
so "give up this database" could not work; two nodes creating the claim
table at the same instant raced; overlapping registry refreshes could
wait on a lock the same process held; an unauthorized password change
was applied before being refused; a failed install exited 0; a
package's own record now wins over a colliding one on natural key; and
the Instances screen's **Upgrade** button, though fully wired up
underneath, was never added to its toolbar or context menu, so it
could not be reached; and uploaded files could not be fetched back at
all -- `/files/upload/<name>` answered 500 ("Deserialize user function
requires a tenant") because the session middleware read `files` as the
name of an instance, which also broke `ResourceLink` attachments. They
now answer 200 to a signed-in session and 401 to anyone else.

### Upgrading from 2.2.0

Moving an installation from before identities needed
`scripts/migrate-identities.js`, which has since been removed because every
installation in use has been moved. To upgrade one that has not, run that
script from the `v3.0.0-alpha.1` tag first (take a backup: there is no way
back), then upgrade this version with `node install.js --manager` and
`node install.js --instance <name>`, or the self upgrade switches.

### Known gaps

* The single sign-on round trip has not been proved against a real
  directory. Everything that decides who a subject is, is tested;
  discovery, PKCE, the state and nonce round trip and the id-token
  checks are `openid-client`'s and have not been run here against Entra
  ID.
* API tokens are not modelled, and a highly-available topology for the
  manager is an open operations question. Both are out of scope for this
  alpha.
* Adding a feather property in the *middle* of its property list gives
  the new column the displaced property's type. Append new properties at
  the end.

## 2.2.0 and earlier

Not recorded here.

/*
    Framework for building object relational database apps
    Copyright (C) 2027  Featherbone LLC

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/
/*jslint browser, unordered*/
/*global f, m*/
/**
    The dashboard board that fills the Home tab, the tiles that sit on it,
    and the Refresh action behind the Home ribbon's button. Draws with the
    marks in dashboard-draw.js.

    The board is DASH_COLS wide, a fixed edge with nowhere outside it to
    go, so cell width is always the viewport's width divided by DASH_COLS.
    DASH_ROWS is a floor, not a ceiling: it is how tall an empty or lightly
    used board still stands, but a tile that needs more room pushes
    whatever is below it straight down (pushDown) rather than being
    refused or reshuffling the rest of the board, and the board scrolls
    vertically to show whatever that runs past DASH_ROWS. Cell height
    follows the same division, just against the scrolling frame's height
    rather than the board's own, which can now exceed it (see
    syncBoardRowHeight). Below a narrow breakpoint the grid is abandoned
    and tiles stack in one column, which is the single sanctioned
    exception to the column rule (see the CSS).

    **Three things a module contributes, all open-ended.**

    A *KPI* (`dashboardKpis`) is one number with an optional comparison and
    history, shown as a row in a KPI tile:

        {
            key:    unique string
            module: who contributed it
            name:   what the row is called
            better: "higher" (default) or "lower"
            unit:   "money", "count" or "percent"; optional
            format: (Number) -> String
            load:   () -> Promise of {value, comparison, comparisonLabel,
                    spark, pending, pendingLabel}
            drillFor: (tile) -> list configuration or null; optional
        }

    `drillFor` is what a measure source's own `drillFor` is, minus the row:
    a metric is a single figure, so the records behind it depend only on the
    reporting date the tile is showing. A KPI that says nothing is a metric
    row that does not respond to a click.

    What `drillFor` answers -- for a metric, or for a measure source's row
    -- is a drill-down descriptor:

        {
            feather: what to list
            title:   what the figure was
            icon:    optional
            config:  {columns, aggregates, filter}, shaped as a worksheet
            drillFor:   (record) -> another descriptor, optional: a
                        further drill from the row selected in this one
            drillLabel: what to call that, optional ("Drill down")
            drillIcon:  optional
        }

    or a function that returns one, or a promise of one. A function is
    called only when the row is clicked: for records that have to be got
    ready first -- a balance at a date, built from the ledger -- which is
    not something to do for every row of every tile each time the board is
    drawn. Answering nothing, then, is a click that opens nothing; failing
    shows the failure.

    A further drill opens in place of the list it came from, with a Back
    button to return to it; opening a record from any of them and coming
    back to the board puts the whole trail back.

    `pending` is expected but not yet landed (open orders), drawn as a
    paler extension of the bar.

    Stored targets (`$dashboard_target`) are a number or a signed percent
    of the comparison. Key Metrics tiles use them, else the comparison.

    A *source* (`dashboardSources`) feeds a grouped measure tile -- a measure
    broken down by some dimension, which is figure 8-1's "Revenue YTD by
    region" and everything shaped like it:

        {
            key:         unique string
            module:      who contributed it
            name:        what the measure is called
            format:      {amount, compact, units} formatters, all optional
            formatFor:   (tile) -> the same, for a source whose measures
                         are not all the same kind of number; optional,
                         wins over `format`
            headingFor:  (tile) -> String, optional, names a tile from its
                         own options
            defaultTile: a tile to put on the default layout, or omitted
            options:     what this source may be asked for, or omitted
            betterFor:   (tile) -> "higher" | "lower", optional
            load:        (tile) -> Promise of {rows, total, asOf,
                         refreshedAt, comparison, comparisonLabel,
                         needsRefresh}
        }

    `options` is how a source tells the Add Tile dialog what questions to
    ask about it, so the framework can offer "Revenue YTD by region" or
    "Bookings MTD by customer" without knowing that revenue, bookings,
    regions or customers exist:

        [{
            key:     the tile property this sets, e.g. "dimension"
            label:   what to call it on the dialog
            choices: [{value, label}]
            default: the value to start on, optional
        }]

    A source with no `options` can still be put on the board; it simply
    arrives as its `defaultTile` with nothing to choose. Whatever the
    dialog collects is handed straight back to `load` as tile properties,
    so a source that invents a new option needs no change here.

    where each row is `{key, label, amount, units, comparison,
    unitsComparison, target, pctOfTotal, spark}`. `target` is where the
    row should be and `comparison` is where it was: different questions,
    drawn as different marks, and a row may carry either, both or
    neither.

    `needsRefresh` is how a source says its aggregates have never been
    built, which is a different thing from an error and is shown as an
    instruction rather than a failure.

    A *schedule* (`dashboardSchedules`) feeds the due-date histogram: open
    orders by the date they are due, as of the reporting date.

        {
            key:    unique string
            module: who contributed it
            name:   what the orders are, e.g. "Sales"
            sequence: order among schedules, optional
            format: {amount, compact, units} formatters, all optional
            load:   ({asOf, bucket}) -> Promise of {asOf, rows: [{period,
                    late, amount, units}]}
        }

    `bucket` is "day", "week" (Monday) or "month"; `period` is the
    bucket's first day as YYYY-MM-DD; `late` means due before the
    reporting date. The tile does the bucketing, so schedules side by side
    always line up.

    A schedule may also say what stands behind a bar:

            drillFor: ({asOf, bucket, from, to, late, label}) ->
                      descriptor or null; optional

    `from` and `to` are the first and last due dates the bar counts,
    inclusive, as YYYY-MM-DD: a whole period, or -- for the period the
    reporting date falls in, which is drawn as two bars -- the part due
    before the reporting date (`late`) or the part from it on. `label` is
    the period as the axis says it. The descriptor is the same as a
    source's or a KPI's (see below), and may be a function, built on the
    click.

    A KPI may say `better: "neither"` (no alert either way),
    `isStandard: false` (not on the composed board, only by choice) and
    `group` (its heading in the Add Tile picker, else its module).

    A *refresher* (`dashboardRefreshers`) is a routine that rebuilds those
    aggregates, run by the ribbon's Refresh button:

        {
            key:      unique string
            module:   who contributed it
            label:    what Refresh says it is working on
            run:      () -> Promise of whatever the service returns
            describe: (outcome) -> String, optional, for the status line
        }

    `comparison` and `spark` are optional throughout, and absent means
    absent: a KPI with no comparison draws no marker rather than a zero, and
    if NO KPI in a tile has one the whole percentage column disappears and
    the tile falls back to name-and-number -- the plain badge John described
    as the standard form. The same degradation runs through the measure tile:
    no comparison anywhere means bullets become plain ranked bars. That is
    the point, not an edge case: targets and history are not to be a
    prerequisite for the dashboard being worth looking at.

    **The reporting date.** The board reports as of a date, which is today
    unless it has been pinned to a fixed one. Pinning is what makes a demo
    database worth looking at -- sample data sits in its own years, and a
    board stuck on the real today shows a year-to-date of nothing and no
    prior-year comparison to mark. It is a property of the layout, passed
    down to every tile, and a source is free to ignore it. Sources that
    honour it resolve the date server side, so what a tile shows does not
    depend on the clock of the browser asking.

    Layouts are held in code here for now, composed from whatever has
    registered. They become records (a feather, per-user, shareable,
    shippable in a package) in the next increment.
*/
const DASH_COLS = 24;
const DASH_ROWS = 16;

/*
    The board tiles used to sit on, and what a layout is assumed to have
    been authored on when it does not say (`grid`). Doubling the board
    halves the step a tile moves and resizes by, which is what a tile
    that is either a little too big or a little too small for its
    contents needs (John, Oct 2026). Everything stored -- saved layouts,
    the working draft, the tiles a package ships, the defaults a module
    registers -- is in the old units and is scaled on the way in, so
    boards come back looking exactly as they were left.
*/
const DASH_GRID_WAS = 12;
const DASH_SPARK_MONTHS = 12;

/*
    What a tile is judged against.

    A bar on its own says how big something is; it takes a reference to
    say whether that is good. Where that reference comes from is a
    property of the TILE rather than of the data, because the same
    measure is judged differently on different boards -- so the framework
    works it out from the tile's own options and every source gets it
    without having to know anything about targets.

        "auto"     each metric's stored target, else "history"
        "none"     nothing to judge against; just the figure
        "history"  the comparison the source returned -- prior year,
                   prior period, whatever that source was asked for
        "fixed"    a number somebody typed
        "growth"   a signed percentage of that comparison

    A source that returns a real stored target per row wins over all of
    this: it knows something the tile does not.
*/
const DASH_TARGET_MODES = ["auto", "none", "history", "fixed", "growth"];

// Shortfall, as a fraction of the reference, for a pale and a strong dot.
const DASH_ALERT_LEVELS = [0.02, 0.1];

/*
    What this user has chosen about the board -- which layout, and what
    date it reports as of -- lives in their profile, beside their
    worksheet column widths. So it follows them to another machine, and
    one person pinning a date or picking a layout moves nobody else's
    board.

    The `$dashboard` table holds the layouts themselves, which are the
    instance's; this is the one line saying which of them is yours.
*/
const DASH_PROFILE_KEY = "dashboard";

// Percentage scale for a KPI tile's bullets, mirroring figure 8-1: a bar is
// the measure as a percentage of its own comparison, so measures in
// different units stay comparable on one scale, and the marker sits at 100
// where the middle band begins.
const DASH_PCT_MAX = 150;
const DASH_PCT_BANDS = [1 / 3, 2 / 3];

// Nothing legible is smaller than this, so a tile that cannot be given at
// least this much is left off the board rather than drawn unreadable.
const DASH_MIN_COLS = 3;
const DASH_MIN_ROWS = 2;

let kpiRegistry = {};
let sourceRegistry = {};
// The drill-down list showing, if any -- see openDrill. One at a time:
// it is modal.
let drillViewModel = null;
// The list to put back when the board is next drawn, set when opening a
// record takes us off the board: {spec, trail}, trail being the lists it
// was drilled from, nearest last. Cleared as soon as it is honoured.
let drillOnReturn = null;
let refresherRegistry = {};
let scheduleRegistry = {};
let tileState = {};
let loadToken = 0;

// Bumped by every registration, so a board already on screen when a module
// registers late recomposes rather than sitting there missing a tile.
let registryVersion = 0;

// What Refresh is doing, or last did: {status: "idle"|"running"|"done",
// label, at, results}. Read by the ribbon button as well as the board.
let refreshState = {status: "idle"};

// The arrangement on screen. Refresh is pressed on the ribbon, which is not
// inside the board's component, so the two meet here.
let currentLayout = null;

// Every saved layout the instance has, as last fetched. Held for whoever
// is offering to switch between them; the board itself only needs one.
let savedLayouts = [];

// How long to wait after an edit before writing the working arrangement
// back to the profile, so dragging a tile across the board does not fire
// a request on every pointer move -- only once things settle.
const DASH_DRAFT_DEBOUNCE = 600;

// Pending write-back of the working arrangement; reset on every edit so
// only the last one in a burst actually goes out.
let draftTimer = null;

/**
    What this user has chosen about the board, as last loaded.
*/
function dashProfile() {
    let read = f.catalog().store().global().profileValue;

    if (!read) {
        return {};
    }
    return read(DASH_PROFILE_KEY) || {};
}

/**
    Records a choice about the board against this user.

    Never allowed to fail loudly: the board already shows what was asked
    for by the time this runs, and a preference that could not be written
    should cost the next session's convenience, not this one's work.
*/
function saveDashProfile(changes) {
    let write = f.catalog().store().global().profileSave;
    let next = Object.assign({}, dashProfile(), changes);

    if (!write) {
        return Promise.resolve();
    }
    return write(DASH_PROFILE_KEY, next).catch(function () {
        return;
    });
}

/**
    Remembers the arrangement on screen a moment after the last change, so
    a refresh midway through rearranging the board does not throw the
    arrangement away.

    This is not what `saveLayout` means by saved -- nobody has named this
    arrangement or chosen to keep it -- it is only the working copy this
    person is looking at, written to their own profile so it survives a
    reload the same way the rest of what is remembered about the board
    does. `name` ties it to the layout it is an edit of (or to nothing,
    for the composed board), so it is only ever offered back in place of
    that same starting point.
*/
function saveDraft(layout) {
    let spec = Object.assign(layoutSpec(layout), {
        name: layout.name || null
    });

    window.clearTimeout(draftTimer);
    draftTimer = window.setTimeout(function () {
        saveDashProfile({draft: spec});
    }, DASH_DRAFT_DEBOUNCE);
}

/**
    The number a row is judged against, or null where there is nothing to
    judge it against.

    Zero is a reference like any other and is not treated as absent --
    which it was, and which is why a metric standing at 1 against 0 a
    year ago drew no bar at all. Zero is useless as a DENOMINATOR, but
    that is the caller's problem to state, not a reason to pretend the
    reference is missing.
*/
function percentFrom(reference, percent) {
    // Of the reference's size, so 10% better than -100 is -90.
    let pct = (
        Number.isFinite(percent)
        ? percent
        : 0
    );

    return reference + Math.abs(reference) * pct / 100;
}

function targetFor(tile, reference) {
    let mode = tile.targetMode || "history";
    let given = Number(tile.targetValue);
    let from = Number(reference);
    let hasReference = (
        reference !== null &&
        reference !== undefined &&
        Number.isFinite(from)
    );

    if (DASH_TARGET_MODES.indexOf(mode) === -1 || mode === "none") {
        return null;
    }
    if (mode === "auto") {
        mode = "history";
    }

    if (mode === "fixed") {
        return (
            Number.isFinite(given)
            ? given
            : null
        );
    }

    if (!hasReference) {
        return null;
    }

    if (mode === "growth") {
        return percentFrom(from, given);
    }

    return from;
}

/**
    The target a measure tile should DRAW, as against the one it is
    judged by.

    "history" means the reference is the comparison, and a measure tile
    already draws that as its marker -- so drawing a target line there
    too would put two marks in the same place and call them different
    things. Only a target that says something the marker does not is
    worth its own mark.

    A KPI tile has no such marker: its bar is the ratio to the reference,
    so it uses targetFor directly and "history" means exactly what it
    says.
*/
function drawnTarget(tile, row) {
    let mode = tile.targetMode || "history";

    if (row.target !== null && row.target !== undefined) {
        return Number(row.target);
    }
    if (mode === "fixed" || mode === "growth") {
        return targetFor(tile, row.comparison);
    }
    return null;
}

/**
    What a tile's target should be called, so a legend says where the
    mark came from rather than always claiming "prior year".
*/
function targetLabel(tile, fallback) {
    let mode = tile.targetMode || "history";
    let given = Number(tile.targetValue);
    let said = fallback || "prior year";

    if (mode === "fixed") {
        return "target";
    }
    if (mode === "growth" && Number.isFinite(given)) {
        return percentText(given, said);
    }
    return said;
}

function percentText(given, said) {
    if (given < 0) {
        return Math.abs(given) + "% below " + said;
    }
    return given + "% above " + said;
}

// Stored targets by metric key, as last fetched.
let storedTargets = {};

/**
    Fetches stored targets. A failure keeps the last set.
*/
function loadTargets() {
    return f.datasource().request({
        method: "GET",
        path: "/dashboard-targets"
    }).then(function (rows) {
        let next = {};
        let list = rows || [];

        list.forEach(function (row) {
            next[row.metric] = row;
        });
        storedTargets = next;
        m.redraw();
    }).catch(function () {
        return;
    });
}

/**
    Applies Targets dialog changes; an entry with no basis removes the
    target. Reloads afterwards either way.
*/
function saveTargets(changes) {
    let given = changes || [];
    let list = given.slice();
    let failed = [];

    function next() {
        let one = list.shift();
        let request;

        if (!one) {
            return Promise.resolve();
        }
        request = (
            one.basis
            ? {
                method: "PUT",
                path: "/dashboard-target/" + encodeURIComponent(one.metric),
                body: {
                    amount: one.amount,
                    basis: one.basis,
                    better: one.better || null
                }
            }
            : {
                method: "DELETE",
                path: "/dashboard-target/" + encodeURIComponent(one.metric)
            }
        );
        return f.datasource().request(request).catch(function (err) {
            failed.push(one.metric + ": " + (err.message || String(err)));
        }).then(next);
    }

    return next().then(loadTargets).then(function () {
        if (failed.length) {
            return Promise.reject(new Error(failed.join("\n")));
        }
    });
}

// Which way is good: the stored target's say, the metric's, else higher.
function betterFor(kpi) {
    let stored = storedTargets[kpi.key];

    return (stored && stored.better) || kpi.better || "higher";
}

/**
    What a Key Metrics row is judged against, and its label. "auto" (the
    default) uses the stored target, else the comparison.
*/
function kpiReference(tile, row) {
    let mode = tile.targetMode || "auto";
    let stored = storedTargets[row.kpi.key];
    let said = row.comparisonLabel || "prior year";
    let from = Number(row.comparison);
    let hasReference = (
        row.comparison !== null &&
        row.comparison !== undefined &&
        Number.isFinite(from)
    );

    if (mode === "auto" && stored) {
        if (stored.basis === "fixed") {
            return {aim: Number(stored.amount), label: "target"};
        }
        return {
            aim: (
                hasReference
                ? percentFrom(from, Number(stored.amount))
                : null
            ),
            label: "target, " + percentText(Number(stored.amount), said)
        };
    }

    return {
        aim: targetFor(tile, row.comparison),
        label: targetLabel(tile, said)
    };
}

// Alert level 0-2 for how far short of aim, honouring lower-is-better.
function alertLevel(value, aim, better) {
    let n = Number(value);
    let gap;

    if (
        better === "neither" ||
        aim === null ||
        aim === undefined ||
        aim === 0 ||
        !Number.isFinite(n) ||
        !Number.isFinite(Number(aim))
    ) {
        return 0;
    }
    gap = (n - aim) / Math.abs(aim);
    if (better === "lower") {
        gap = -gap;
    }
    if (-gap >= DASH_ALERT_LEVELS[1]) {
        return 2;
    }
    if (-gap >= DASH_ALERT_LEVELS[0]) {
        return 1;
    }
    return 0;
}

function alertTitle(level, better, against) {
    let said = (
        better === "lower"
        ? "above "
        : "below "
    ) + against;

    if (level === 2) {
        return "Well " + said;
    }
    return "A little " + said;
}

/**
    Puts every row's history on the same months, zero-filling gaps, so a
    row missing a month isn't drawn shifted.
*/
function alignedHistory(rows) {
    let months = [];

    rows.forEach(function (row) {
        let history = row.spark || [];

        history.forEach(function (point) {
            if (point.month && months.indexOf(point.month) === -1) {
                months.push(point.month);
            }
        });
    });
    months.sort();

    return rows.map(function (row) {
        let by = {};
        let history = row.spark || [];

        history.forEach(function (point) {
            by[point.month] = Number(point.amount);
        });
        if (!months.length) {
            return history.map(function (point) {
                return Number(point.amount);
            });
        }
        return months.map(function (month) {
            return by[month] || 0;
        });
    });
}

/**
    The pinned reporting date this user last chose, or null for "today".
*/
function storedAsOf() {
    return dashProfile().asOf || null;
}

/**
    Whether this user has said anything about the reporting date.

    Having chosen "Now" is a choice, and a different thing from never
    having been asked -- the first has to override a layout that carries
    a date of its own, and the second must not.
*/
function hasChosenAsOf() {
    return Object.prototype.hasOwnProperty.call(dashProfile(), "asOf");
}

/**
    The date a layout reports as of, as a Date: its own, or today.

    Parsed as local midnight rather than handed to `new Date("2027-05-31")`,
    which reads the string as UTC and so lands on the 30th for anyone west
    of Greenwich -- a reporting date that is off by one for half the world
    is worse than no reporting date at all.
*/
function asOfDate(layout) {
    let pinned = layout && layout.asOf;
    let when = (
        pinned
        ? new Date(String(pinned) + "T00:00:00")
        : f.shiftToBusinessDate(new Date())
    );

    if (!Number.isFinite(when.getTime())) {
        return f.shiftToBusinessDate(new Date());
    }
    return when;
}

/**
    A pinned reporting date, said the way the board says it.
*/
function asOfText(value) {
    let when = new Date(String(value) + "T00:00:00");

    if (!Number.isFinite(when.getTime())) {
        return String(value);
    }
    return when.toLocaleDateString([], {
        day: "numeric",
        month: "long",
        year: "numeric"
    });
}

/**
    Registers a KPI descriptor. Later registrations of the same key win, so
    a module may override a framework KPI deliberately.
*/
function registerKpi(kpi) {
    if (kpi && kpi.key) {
        kpiRegistry[kpi.key] = kpi;
        registryVersion += 1;
    }
}

function listKpis() {
    let keys = Object.keys(kpiRegistry);
    let sorted = keys.sort();

    return sorted.map(function (key) {
        return kpiRegistry[key];
    });
}

/**
    Registers a grouped measure source. See the file comment for its shape.
*/
function registerSource(source) {
    if (source && source.key) {
        sourceRegistry[source.key] = source;
        registryVersion += 1;
    }
}

function listSources() {
    let keys = Object.keys(sourceRegistry);
    let sorted = keys.sort();

    return sorted.map(function (key) {
        return sourceRegistry[key];
    });
}

/**
    Registers a due-date schedule. See the file comment for its shape.
*/
function registerSchedule(schedule) {
    if (schedule && schedule.key) {
        scheduleRegistry[schedule.key] = schedule;
        registryVersion += 1;
    }
}

// By `sequence` where given, then key, so side-by-side order is stable.
function listSchedules() {
    let all = Object.keys(scheduleRegistry).map(function (key) {
        return scheduleRegistry[key];
    });

    return all.sort(function (a, b) {
        let x = a.sequence || 0;
        let y = b.sequence || 0;

        return (
            x === y
            ? a.key.localeCompare(b.key)
            : x - y
        );
    });
}

/**
    Registers an aggregate refresh routine for the Refresh button to run.
*/
function registerRefresher(refresher) {
    if (refresher && refresher.key) {
        refresherRegistry[refresher.key] = refresher;
        registryVersion += 1;
    }
}

function listRefreshers() {
    let keys = Object.keys(refresherRegistry);
    let sorted = keys.sort();

    return sorted.map(function (key) {
        return refresherRegistry[key];
    });
}

/**
    Lays tiles out in the order given, each taking the first free space big
    enough for it, scanning left to right and top to bottom.

    A tile that will not fit at its asked-for size is shrunk rather than
    refused, down to the legibility floor above; one that will not fit even
    then is left off. Tiles therefore cannot overlap and cannot run off the
    board's sides -- DASH_COLS is a real edge -- but running past DASH_ROWS
    is fine, since that is only where an empty board starts, not where it
    ends (the board scrolls). Nothing is shrunk to make room any more: a
    tile always fits somewhere, by scanning far enough down an otherwise
    empty column if nothing nearer is free. Used to build a layout from
    nothing -- composing the default board, loading a saved one, adding a
    tile to it -- where there is no existing arrangement worth preserving
    yet. Editing or dragging an existing tile uses `pushDown` instead
    (below), which disturbs only what is actually in the way.
*/
function placeTiles(wanted) {
    let taken = {};
    let placed = [];

    function isFree(col, row, cols, rows) {
        let down = 0;

        if (col + cols - 1 > DASH_COLS) {
            return false;
        }
        while (down < rows) {
            let across = 0;

            while (across < cols) {
                if (taken[(row + down) + ":" + (col + across)]) {
                    return false;
                }
                across += 1;
            }
            down += 1;
        }
        return true;
    }

    function claim(col, row, cols, rows) {
        let down = 0;

        while (down < rows) {
            let across = 0;

            while (across < cols) {
                taken[(row + down) + ":" + (col + across)] = true;
                across += 1;
            }
            down += 1;
        }
    }

    function findSpot(cols, rows) {
        let row = 1;
        // Not a real limit -- a spot always turns up well before this,
        // since an empty row has room for anything DASH_COLS wide or
        // narrower -- just a backstop against scanning forever.
        let limit = 2000;

        while (row <= limit) {
            let col = 1;

            while (col <= DASH_COLS) {
                if (isFree(col, row, cols, rows)) {
                    return {col, row};
                }
                col += 1;
            }
            row += 1;
        }
        return null;
    }

    wanted.forEach(function (tile) {
        let cols = Math.min(tile.cols || 8, DASH_COLS);
        let rows = tile.rows || 6;
        // A saved layout says where its tiles go. Honoured when the spot
        // is free and on the board, and packed like any other tile when
        // it is not -- a layout saved on a wider board, or one whose
        // tiles have since grown, should come back arranged rather than
        // come back broken.
        let at = (
            (tile.col && tile.row && isFree(tile.col, tile.row, cols, rows))
            ? {col: tile.col, row: tile.row}
            : findSpot(cols, rows)
        );

        if (at !== null) {
            claim(at.col, at.row, cols, rows);
            placed.push(Object.assign({}, tile, {
                col: at.col,
                cols,
                row: at.row,
                rows
            }));
        }
    });

    return placed;
}

/**
    Settles the board after one tile changes -- resized, moved, or both --
    by pushing whatever is actually in its way straight down, and nothing
    else.

    `tiles` already holds every tile at its current col/row/cols/rows,
    with `anchorId`'s entry at the spot just chosen for it (by a drag, a
    resize, or the edit dialog); that spot is honoured exactly and the
    anchor itself never moves. Every other tile keeps its own spot unless
    it overlaps the anchor or another tile that already had to move, in
    which case it drops to sit just below whatever it overlaps -- never
    sideways, never to some unrelated free cell found by scanning the
    board, which is what used to turn one edit into a reshuffle of tiles
    that were never in the way.

    Pushed tiles are processed top-to-bottom (by their own current row,
    so something already resting on a given row settles before whatever
    was below it gets a chance to land on it), and a push can cascade --
    the tile that lands below the anchor can itself now overlap the tile
    below *it* -- which the per-tile while-loop below keeps resolving
    until that tile is clear of everything settled so far.

    Columns never change and are not re-checked here: DASH_COLS is a hard
    edge with no scrolling to grow into, so the anchor's own col/cols is
    expected to already fit (callers clamp it, same as a drag already
    does). Rows have no such ceiling -- DASH_ROWS is just where the board
    starts scrolling, not a wall -- so a push is always able to resolve.

    @param {Array} tiles Every tile, the anchor already at its new spot
    @param {String} anchorId
    @return {Array} A new array, same tiles, some rows shifted down
*/
function pushDown(tiles, anchorId) {
    let byId = {};
    let settled;
    let order;

    function overlaps(a, b) {
        return (
            a.col < b.col + b.cols &&
            a.col + a.cols > b.col &&
            a.row < b.row + b.rows &&
            a.row + a.rows > b.row
        );
    }

    tiles.forEach(function (tile) {
        byId[tile.id] = Object.assign({}, tile);
    });

    settled = [byId[anchorId]];
    order = Object.keys(byId).filter(function (id) {
        return id !== anchorId;
    }).map(function (id) {
        return byId[id];
    }).sort(function (a, b) {
        return a.row - b.row || a.col - b.col;
    });

    order.forEach(function (tile) {
        let blocker = true;

        while (blocker) {
            blocker = settled.find(function (fixed) {
                return overlaps(tile, fixed);
            });
            if (blocker) {
                tile.row = blocker.row + blocker.rows;
            }
        }
        settled.push(tile);
    });

    return tiles.map(function (tile) {
        return byId[tile.id];
    });
}

/**
    The arrangement composed from whatever has registered: the framework's
    own KPI tile, then the tile each registered source asks to put on a
    fresh board. This is what a board with no saved layout shows -- install
    SupplyChain and its sales tile is simply there, with nothing to set up.

    It is also the starting point a saved layout is made from, which is why
    it stays here now that layouts are records.
*/
function composeLayout() {
    /*
        Every registered metric, not a hard-coded list. A module that
        contributes a KPI gets it on the standard board for the same
        reason a module that contributes a source gets its tile: an
        installed package should arrive showing something, not waiting
        to be found in a dialog.
    */
    let metrics = listKpis().filter(function (kpi) {
        return kpi.isStandard !== false;
    }).map(function (kpi) {
        return kpi.key;
    });
    let tiles = [{
        cols: 10,
        heading: "Key Metrics",
        id: "core-kpis",
        kpis: metrics,
        // Two rows per metric on this board (one on the board before it
        // was halved), so a tile holding several is not one that
        // silently clips the last of them.
        rows: Math.min(DASH_ROWS, Math.max(3, metrics.length + 1) * 2),
        type: "kpi"
    }];

    let offered = [];

    listSources().forEach(function (source) {
        if (source.defaultTile) {
            offered.push(Object.assign({
                id: "src-" + source.key,
                sequence: 0,
                source: source.key,
                type: "measure"
            }, defaultTileOf(source)));
        }
    });

    // A module says where its tile belongs with `sequence`; ties fall back
    // to the source key, so the order is at least stable.
    offered.sort(function (a, b) {
        if (a.sequence !== b.sequence) {
            return a.sequence - b.sequence;
        }
        return a.source.localeCompare(b.source);
    });

    offered.forEach(function (tile) {
        tiles.push(tile);
    });

    return {
        asOf: storedAsOf(),
        name: null,
        tiles: placeTiles(tiles),
        title: null,
        version: registryVersion
    };
}

/**
    A layout built from a saved record.

    A record's tiles are taken as asked for and run through the same packer
    as a composed board, so the guarantee that nothing is drawn unreadably
    small and nothing falls off the viewport holds for saved layouts too.
    `version` is stamped with the registry as it stands, so a module
    registering afterwards still recomposes the board rather than leaving
    its tile missing.
*/
function layoutFromRecord(record) {
    let config = record.config || {};

    return withNewcomers({
        asOf: config.asOf || null,
        name: record.name,
        seen: config.seen || [],
        tiles: placeTiles(toThisGrid(config.tiles, config.grid)),
        title: config.title || null,
        version: registryVersion
    });
}


/**
    A tile's place and size, moved from one board size to another.

    Positions are one-based, so a tile in column 5 of a twelve-column
    board starts at column 9 of a twenty-four-column one, not column 10.

    @private
*/
function scaleTile(tile, factor) {
    if (factor === 1) {
        return tile;
    }
    return Object.assign({}, tile, {
        col: ((tile.col || 1) - 1) * factor + 1,
        cols: Math.max(1, (tile.cols || 1) * factor),
        row: ((tile.row || 1) - 1) * factor + 1,
        rows: Math.max(1, (tile.rows || 1) * factor)
    });
}

/**
    A source's own starting tile, sized for this board.

    A module sizes its tile in whatever units it was written against;
    `defaultTile.grid` says which, and saying nothing means the board as
    it was before it was made finer.

    @private
    @param {Object} source
    @return {Object}
*/
function defaultTileOf(source) {
    let tile = source.defaultTile;

    return scaleTile(tile, DASH_COLS / (tile.grid || DASH_GRID_WAS));
}

/**
    Tiles as this board sizes them, whatever board they were authored on.

    A layout says which board it was saved on in `grid`; one that says
    nothing predates the change and is in the old units. A module's
    `defaultTile` may say the same, for a module written against the
    finer board.

    @private
    @param {Array} tiles
    @param {Number} [grid] Columns the tiles were authored on
    @return {Array}
*/
function toThisGrid(tiles, grid) {
    let factor = DASH_COLS / (grid || DASH_GRID_WAS);
    let list = tiles || [];

    return list.map(function (tile) {
        return scaleTile(tile, factor);
    });
}

/**
    What the board on screen would be saved as. Positions are included, so
    a layout comes back arranged the way it was left rather than repacked
    from scratch.
*/
function layoutSpec(layout) {
    return {
        asOf: layout.asOf || null,
        // Which board these positions are in, so a layout saved today
        // is not scaled again as though it were an old one.
        grid: DASH_COLS,
        // Which sources existed when this was saved. A source missing
        // from a layout is ambiguous on its own -- it may be one somebody
        // took off their board, or one that did not exist yet -- and the
        // difference decides whether installing a package adds a tile or
        // silently does nothing. Recording what was on offer at the time
        // settles it without asking anybody.
        seen: listSources().map(function (source) {
            return source.key;
        }),
        tiles: layout.tiles.map(function (tile) {
            let out = Object.assign({}, tile);

            delete out.version;
            return out;
        }),
        title: layout.title || null
    };
}

/**
    A saved layout plus a tile for any source that has registered since it
    was saved.

    Install a package on an instance whose default layout predates it and
    its tile appears, in whatever room is left, rather than the package
    arriving invisible. A tile somebody deliberately took off their board
    stays off, because its source was on offer when they saved.
*/
function withNewcomers(layout) {
    let known = layout.seen || [];
    let extra = [];

    listSources().forEach(function (source) {
        if (source.defaultTile && known.indexOf(source.key) === -1) {
            extra.push(Object.assign({
                id: "src-" + source.key,
                source: source.key,
                type: "measure"
            }, defaultTileOf(source)));
        }
    });

    if (!extra.length) {
        return Object.assign({}, layout, {version: registryVersion});
    }

    return Object.assign({}, layout, {
        seen: known.concat(extra.map(function (tile) {
            return tile.source;
        })),
        tiles: placeTiles(layout.tiles.concat(extra)),
        version: registryVersion
    });
}

/**
    The arrangement to show: the layout flagged as the instance's default
    if there is one, otherwise whatever the registrations compose to --
    or, if this person left that same starting point mid-edit, the
    working copy `saveDraft` last wrote rather than its clean original.

    A board that cannot reach the service still draws. Layouts are a
    convenience over a board that already works, so a failed fetch costs
    the saved arrangement and nothing else.
*/
function startingLayout() {
    return f.datasource().request({
        method: "GET",
        path: "/dashboards"
    }).then(function (rows) {
        let list = rows || [];
        let profile = dashProfile();
        let chosen = profile.layout;
        let draft = profile.draft;
        let baseName;
        // In order: the layout this user picked, the one the instance
        // calls its default, then what the registrations compose to.
        // A picked layout somebody has since deleted falls through to
        // the default rather than leaving the board empty.
        let preferred = (
            chosen
            ? list.find(function (row) {
                return row.name === chosen;
            })
            : null
        );

        savedLayouts = list;
        if (!preferred) {
            preferred = list.find(function (row) {
                return row.isDefault;
            });
        }
        baseName = (
            preferred
            ? preferred.name
            : null
        );
        // The draft only ever replaces the starting point it was an
        // edit of -- a draft left over from a layout this person has
        // since switched away from (or that was deleted) is not offered
        // in place of whatever they are looking at now.
        if (draft && draft.name === baseName) {
            return withChosenAsOf(withNewcomers({
                asOf: draft.asOf || null,
                name: baseName,
                seen: draft.seen || [],
                tiles: placeTiles(toThisGrid(draft.tiles, draft.grid)),
                title: draft.title || null,
                version: registryVersion
            }));
        }
        if (preferred) {
            return withChosenAsOf(layoutFromRecord(preferred));
        }
        return composeLayout();
    }).catch(function () {
        return composeLayout();
    });
}

/**
    A layout reporting as of the date this user picked rather than the
    one the layout was saved with.

    A layout may carry a date -- a board built for a demo, pinned to when
    the sample data lives -- and that is the right starting point. But
    once somebody has said what date they want to see, that is what they
    want to see, whichever layout they are looking at.
*/
function withChosenAsOf(layout) {
    if (!hasChosenAsOf()) {
        return layout;
    }
    return Object.assign({}, layout, {asOf: storedAsOf()});
}

/**
    Removes a saved layout.

    The service decides whether it is allowed -- a layout belongs to
    whoever saved it -- so the answer is not assumed. If the layout
    being removed is the one on screen, the choice is cleared first,
    or the board would come back asking for a layout that is gone and
    fall through to the default without saying why.
*/
function deleteLayout(name) {
    let wasShowing = currentLayout && currentLayout.name === name;

    return f.datasource().request({
        method: "DELETE",
        path: "/dashboard/" + encodeURIComponent(name)
    }).then(function () {
        if (wasShowing) {
            return saveDashProfile({draft: null, layout: null});
        }
    }).then(
        startingLayout
    ).then(function (next) {
        currentLayout = next;
        loadAll(next);
        m.redraw();
    });
}

/**
    Switches this user to a saved layout, or back to the composed board
    when given nothing, and remembers the choice.

    Choosing is deliberately not the same as editing: it records which
    arrangement this person starts from, and leaves the arrangement
    itself alone for everyone else using it.
*/
function useLayout(name) {
    let record = savedLayouts.find(function (row) {
        return row.name === name;
    });
    let next = (
        record
        ? withChosenAsOf(layoutFromRecord(record))
        : composeLayout()
    );

    saveDashProfile({
        draft: null,
        layout: (
            record
            ? name
            : null
        )
    });
    currentLayout = next;
    loadAll(next);
    m.redraw();
}

/**
    Puts a tile on the board and loads it.

    Existing tiles keep their own spots -- only a genuinely new tile needs
    one found for it -- at the first free space going (placeTiles), or
    past the bottom of everything else if nothing nearer fits. A full
    board grows taller rather than refusing the tile or shrinking it to
    something illegible. Nothing is named or shared until somebody saves
    the layout -- trying a tile out should cost nothing -- but the
    arrangement is still remembered for this person, via `saveDraft`, so
    trying it out and then reloading the page does not undo it.
*/
function addTile(tile) {
    let layout = currentLayout || composeLayout();
    let wanted = Object.assign({
        id: "tile-" + f.createId(),
        sequence: layout.tiles.length
    }, tile);
    let next = Object.assign({}, layout, {
        tiles: placeTiles(layout.tiles.concat([wanted]))
    });

    currentLayout = next;
    loadAll(next);
    saveDraft(next);
    m.redraw();
    return true;
}

/**
    Replaces one tile in place -- what the Add Tile dialog builds, for a
    tile that already exists -- instead of the delete-and-re-add this
    exists to avoid. Keeps the old spot; pushDown moves only whatever a
    size change now overlaps, straight down, rather than repacking the
    whole board around it. Only this tile reloads, so editing one tile
    does not flicker every other one on the board.
*/
function updateTile(id, patch) {
    let layout = currentLayout || composeLayout();
    let index = layout.tiles.findIndex(function (one) {
        return one.id === id;
    });
    let tiles;
    let next;
    let anchor;
    let placed;

    if (index === -1) {
        return false;
    }

    /*
        A patch that says nothing about size or place leaves both alone:
        a tile on the board has been put where it is and sized by hand,
        and editing what it SHOWS is not a reason to move or resize it,
        or to push its neighbours out of the way (John, Oct 2026).
    */
    anchor = Object.assign({}, patch, {
        col: layout.tiles[index].col,
        cols: patch.cols || layout.tiles[index].cols,
        id: layout.tiles[index].id,
        row: layout.tiles[index].row,
        rows: patch.rows || layout.tiles[index].rows
    });
    // Columns are the one edge with no give -- shift left just enough to
    // stay on the board rather than running off it, same clamp a drag
    // resize already applies to itself.
    anchor.col = Math.min(anchor.col, DASH_COLS - anchor.cols + 1);
    tiles = layout.tiles.slice();
    tiles[index] = anchor;
    next = Object.assign({}, layout, {tiles: pushDown(tiles, id)});
    placed = next.tiles.find(function (one) {
        return one.id === id;
    });

    currentLayout = next;
    tileState[id] = {status: "loading"};
    loadTile(placed, next).then(function (result) {
        tileState[id] = Object.assign({status: "ready"}, result);
        m.redraw();
    });
    saveDraft(next);
    m.redraw();
    // pushDown always resolves -- rows have nowhere to stop, so unlike
    // addTile's packer nothing here is ever dropped for lack of room.
    return true;
}

/**
    Takes a tile off the board. Not saved as a layout until somebody saves
    the layout, but kept as this person's working arrangement either way.
*/
function removeTile(id) {
    let layout = currentLayout || composeLayout();

    currentLayout = Object.assign({}, layout, {
        tiles: placeTiles(layout.tiles.filter(function (tile) {
            return tile.id !== id;
        }))
    });
    delete tileState[id];
    saveDraft(currentLayout);
    m.redraw();
}

/**
    What the Add Tile dialog needs to build itself: every source that can
    feed a measure tile, with the questions it accepts, and every KPI that
    can go in a metrics tile.
*/
function tileChoices() {
    return {
        kpis: listKpis().map(function (kpi) {
            return {
                group: kpi.group,
                key: kpi.key,
                label: kpi.name,
                module: kpi.module
            };
        }),
        schedules: listSchedules().map(function (schedule) {
            return {
                key: schedule.key,
                label: schedule.name,
                module: schedule.module
            };
        }),
        sources: listSources().map(function (source) {
            return {
                key: source.key,
                label: source.name,
                module: source.module,
                options: source.options || []
            };
        })
    };
}

/**
    Saves the board as a named layout, and shows what was saved.

    Saving is what makes an arrangement somebody else's starting point, so
    it is the one place the board writes anything shared. The reply is
    reloaded rather than assumed: the service decides whether the save was
    allowed, and the board should show what is actually stored.
*/
function saveLayout(spec) {
    let asked = spec || {};
    let name = asked.name;
    let layout = currentLayout || composeLayout();

    if (!name) {
        return Promise.reject(new Error("A layout needs a name."));
    }

    return f.datasource().request({
        method: "PUT",
        path: "/dashboard/" + encodeURIComponent(name),
        body: {
            config: layoutSpec(layout),
            isDefault: Boolean(asked.isDefault),
            label: asked.label || name
        }
    }).then(function () {
        // Named and saved for real now, so the working copy standing in
        // for it is spent.
        return saveDashProfile({draft: null});
    }).then(function () {
        return startingLayout();
    }).then(function (next) {
        currentLayout = next;
        loadAll(next);
        m.redraw();
    });
}

/**
    The last day of each of `count` months ending with `end`'s month.
*/
function monthEnds(count, end) {
    let out = [];
    let index = count - 1;

    while (index >= 0) {
        out.push(new Date(end.getFullYear(), end.getMonth() - index + 1, 0));
        index -= 1;
    }
    return out;
}

/**
    A framework KPI: how many user accounts this instance has.

    Deliberately built from data the framework already holds rather than
    invented, so it is a real measure on every installation. Its history is
    the cumulative count derived from each account's `created` stamp, and its
    comparison is that same count a year ago -- both genuine, which also
    means a young instance will show a nearly flat sparkline. That is the
    honest picture, and it exercises the near-flat path.

    Counts as of the board's reporting date rather than as of now, so a
    pinned board is pinned throughout rather than in some tiles only.
*/
registerKpi({
    key: "userCount",
    module: "Core",
    name: "User Accounts",
    format: function (n) {
        return Number(n).toLocaleString();
    },
    load: function (context) {
        let payload = {
            method: "POST",
            path: "/data/user-accounts",
            body: {properties: ["id", "created"]}
        };
        let asOf = (
            (context && context.asOf) ||
            f.shiftToBusinessDate(new Date())
        );

        return f.datasource().request(payload).then(function (rows) {
            let list = rows || [];
            let ends = monthEnds(DASH_SPARK_MONTHS, asOf);
            let stamps = list.map(function (row) {
                return new Date(row.created).getTime();
            });
            let valid = stamps.filter(Number.isFinite);
            let spark = ends.map(function (end) {
                let cutoff = end.getTime();
                let upTo = valid.filter(function (t) {
                    return t <= cutoff;
                });

                return upTo.length;
            });
            let today = asOf.getTime();
            let counted = valid.filter(function (t) {
                return t <= today;
            });

            return {
                value: counted.length,
                comparison: spark[0],
                comparisonLabel: "a year ago",
                spark
            };
        });
    }
});

/**
    Loads one tile, whatever kind it is, and never rejects: a tile that
    could not load says so in its own square rather than taking the board
    down with it.
*/
function loadTile(tile, layout) {
    let source;
    // A tile may pin itself -- "last year's close" beside live figures is a
    // legitimate thing to want -- so its own date wins over the board's.
    let asOf = tile.asOf || (layout && layout.asOf) || null;

    if (tile.type === "kpi") {
        let keys = tile.kpis || [];
        let context = {asOf: asOfDate({asOf})};
        let wanted = keys.map(function (key) {
            return kpiRegistry[key];
        });
        let present = wanted.filter(Boolean);
        let loads = present.map(function (kpi) {
            return kpi.load(context).then(function (result) {
                return Object.assign({kpi}, result);
            }).catch(function (err) {
                return {kpi, error: err.message || String(err)};
            });
        });

        return Promise.all(loads).then(function (rows) {
            return {rows};
        });
    }

    if (tile.type === "measure") {
        source = sourceRegistry[tile.source];

        if (!source) {
            return Promise.resolve({
                error: "No such data source: " + String(tile.source)
            });
        }
        return source.load(Object.assign({}, tile, {asOf})).then(
            function (data) {
                return {data};
            }
        ).catch(function (err) {
            return {error: err.message || String(err)};
        });
    }

    if (tile.type === "histogram") {
        let chosen = tile.schedules || [];
        let picked = chosen.map(function (key) {
            return scheduleRegistry[key];
        }).filter(Boolean);

        if (!picked.length) {
            return Promise.resolve({error: "No schedule chosen"});
        }
        return Promise.all(picked.map(function (schedule) {
            return schedule.load({
                asOf,
                bucket: tile.bucket || "week"
            }).then(function (data) {
                return {data, schedule};
            });
        })).then(function (series) {
            return {series};
        }).catch(function (err) {
            return {error: err.message || String(err)};
        });
    }

    return Promise.resolve({
        error: "Unknown tile type: " + String(tile.type)
    });
}

/**
    Loads every tile on the layout. A token guards against an earlier, slower
    load landing after a later one and overwriting fresher numbers.
*/
function loadAll(layout) {
    let token = loadToken + 1;

    loadToken = token;

    layout.tiles.forEach(function (tile) {
        tileState[tile.id] = {status: "loading"};
        loadTile(tile, layout).then(function (result) {
            if (token !== loadToken) {
                return;
            }
            tileState[tile.id] = Object.assign({status: "ready"}, result);
            m.redraw();
        });
    });
}

/**
    Runs every registered refresh routine, one after another, then reloads
    the board from the rebuilt aggregates.

    One at a time rather than together: these are table rebuilds, a slow
    instance should not have several running at once, and a failure then
    names the one routine that failed instead of arriving as an anonymous
    rejection. Whatever happens, every routine is attempted and the board is
    reloaded -- a refresh that half worked should still show what it managed.
*/
function runRefresh() {
    let jobs = listRefreshers();
    let layout = currentLayout || composeLayout();
    let results = [];
    let next;

    if (refreshState.status === "running") {
        return;
    }

    function finish() {
        refreshState = {
            at: new Date(),
            results,
            status: "done"
        };
        loadAll(layout);
        m.redraw();
    }

    next = function () {
        let job = jobs.shift();
        let name;

        if (!job) {
            finish();
            return;
        }
        name = job.label || job.key;
        refreshState = {label: name, status: "running"};
        m.redraw();

        job.run().then(function (outcome) {
            let note = "";

            if (job.describe) {
                note = job.describe(outcome) || "";
            }
            results.push({label: name, note, ok: true});
        }).catch(function (err) {
            results.push({
                label: name,
                note: err.message || String(err),
                ok: false
            });
        }).then(next);
    };

    next();
}

/**
    Pins the board to a reporting date, or hands it back to today when given
    nothing, and reloads what is on screen from that date.
*/
function setAsOf(value) {
    let next = value || null;

    saveDashProfile({asOf: next});
    if (currentLayout) {
        currentLayout.asOf = next;
        loadAll(currentLayout);
        saveDraft(currentLayout);
    }
    m.redraw();
}

/**
    The board's reporting date as stored, for whoever is offering to change
    it. Null means today.
*/
function getAsOf() {
    if (currentLayout) {
        return currentLayout.asOf || null;
    }
    return storedAsOf();
}

/**
    A time said the way someone glancing at a dashboard wants it: the clock
    for today, the date as well for anything older.
*/
function whenText(value) {
    let when = new Date(value);
    let now = f.shiftToBusinessDate(new Date());
    let sameDay = (
        when.getFullYear() === now.getFullYear() &&
        when.getMonth() === now.getMonth() &&
        when.getDate() === now.getDate()
    );

    if (!Number.isFinite(when.getTime())) {
        return "";
    }
    if (sameDay) {
        return when.toLocaleTimeString([], {
            hour: "numeric",
            minute: "2-digit"
        });
    }
    return when.toLocaleString([], {
        day: "numeric",
        hour: "numeric",
        minute: "2-digit",
        month: "short"
    });
}

/**
    The newest "last rebuilt" stamp any loaded tile reported, so the board
    can say how old the figures on it are. Server-side time, deliberately:
    the question is when the aggregates were last built for everyone, not
    when this browser last pressed a button.
*/
function dataRefreshedAt() {
    let newest = null;

    Object.keys(tileState).forEach(function (id) {
        let state = tileState[id];
        let data = state.data;
        let stamp;

        if (!data || !data.refreshedAt) {
            return;
        }
        stamp = new Date(data.refreshedAt).getTime();
        if (Number.isFinite(stamp) && (newest === null || stamp > newest)) {
            newest = stamp;
        }
    });

    return newest;
}

/**
    The line above the board saying what Refresh is doing, what it did, or
    how old the figures are. Silent when there is nothing to say.
*/
function refreshBar(layout) {
    let built = dataRefreshedAt();
    let parts = [];
    let state = refreshState;

    // Said first and said plainly. Figures that are not today's look like
    // wrong figures to anyone who does not know the board is pinned, and
    // the cost of missing it is someone acting on the wrong quarter.
    if (layout && layout.asOf) {
        parts.push(m("span", {class: "fb-dash-as-of"}, (
            "As of " + asOfText(layout.asOf)
        )));
    }

    if (state.status === "running") {
        parts.push(m("span", {class: "fb-dash-refresh-note"}, (
            "Refreshing " + state.label + "…"
        )));
    } else {
        if (built !== null) {
            parts.push(m("span", {class: "fb-dash-refresh-note"}, (
                "Figures rebuilt " + whenText(built)
            )));
        }
        if (state.status === "done") {
            let failed = state.results.filter(function (one) {
                return !one.ok;
            });
            let notes = state.results.filter(function (one) {
                return one.ok && one.note;
            });

            if (!state.results.length) {
                parts.push(m("span", {class: "fb-dash-refresh-note"}, (
                    "Nothing to rebuild; the board was reloaded " +
                    whenText(state.at)
                )));
            }
            notes.forEach(function (one) {
                parts.push(m("span", {class: "fb-dash-refresh-note"}, (
                    one.label + ": " + one.note
                )));
            });
            failed.forEach(function (one) {
                parts.push(m("span", {class: "fb-dash-refresh-fail"}, (
                    one.label + " failed: " + one.note
                )));
            });
        }
    }

    if (!parts.length) {
        return null;
    }
    return m("div", {class: "fb-dash-refresh-bar"}, parts);
}

/**
    One KPI tile: a row per metric, sharing one percentage scale with the
    axis stated once beneath them rather than repeated per row.
*/
function kpiTile(tile) {
    let state = tileState[tile.id] || {status: "loading"};
    let draw = f.catalog().store().global().dashboardDraw;
    let rows = state.rows || [];
    // Each metric as a percentage of its reference. Zero can't divide,
    // so that row shows a dash.
    let scaled = rows.map(function (row) {
        let ref = kpiReference(tile, row);
        let better = betterFor(row.kpi);
        let pct = null;
        let pending = null;
        let level = 0;

        if (ref.aim !== null && ref.aim !== 0 && !row.error) {
            pct = (row.value / ref.aim) * 100;
            if (row.pending) {
                pending = (row.pending / ref.aim) * 100;
            }
            level = alertLevel(row.value, ref.aim, better);
        }
        return {
            aim: ref.aim,
            better,
            label: ref.label,
            level,
            pct,
            pending,
            row
        };
    });
    let anyScale = scaled.some(function (one) {
        return one.pct !== null;
    });
    let anyReference = scaled.some(function (one) {
        return one.aim !== null;
    });
    let anyAlert = scaled.some(function (one) {
        return one.level > 0;
    });
    let pendingSaid = rows.reduce(function (found, row) {
        if (found || !row.pending) {
            return found;
        }
        return row.pendingLabel || "still to come";
    }, "");
    let labels = [];
    let body;

    scaled.forEach(function (one) {
        if (one.pct !== null && labels.indexOf(one.label) === -1) {
            labels.push(one.label);
        }
    });

    if (state.status !== "ready") {
        body = m("div", {class: "fb-dash-tile-empty"}, "Loading…");
    } else if (!rows.length) {
        body = m("div", {class: "fb-dash-tile-empty"}, "No metrics selected");
    } else {
        let lines = scaled.map(function (one) {
            let row = one.row;
            let said = row.kpi.name + ": " + (
                one.pct === null
                ? ""
                : Math.round(one.pct) + "% of " + one.label
            );
            let cells = [];

            if (one.pending !== null) {
                said += (
                    ", plus " + row.kpi.format(row.pending) + " " +
                    (row.pendingLabel || "still to come")
                );
            }

            cells.push(m("td", {class: "fb-dash-cell-spark"}, (
                (row.spark && row.spark.length > 1)
                ? draw.sparkline({points: row.spark, width: 76, height: 16})
                : null
            )));
            // Between the spark and the name, not the row's leading edge
            // (John, Oct 2026).
            if (anyAlert) {
                cells.push(m("td", {class: "fb-dash-cell-alert"}, draw.alert({
                    level: one.level,
                    title: alertTitle(one.level, one.better, one.label)
                })));
            }
            cells.push(m("td", {class: "fb-dash-cell-name"}, row.kpi.name));
            if (anyReference) {
                cells.push(m("td", {class: "fb-dash-cell-graphic"}, (
                    one.pct === null
                    ? m("span", {class: "fb-dash-cell-nil"}, "—")
                    : draw.bullet({
                        comparison: 100,
                        max: DASH_PCT_MAX,
                        pending: (
                            one.pending === null
                            ? undefined
                            : one.pending
                        ),
                        ranges: DASH_PCT_BANDS,
                        reverse: one.better === "lower",
                        title: said,
                        value: one.pct,
                        width: 150,
                        height: 14
                    })
                )));
            }
            cells.push(m("td", {
                class: "fb-dash-cell-value",
                title: (
                    one.pending === null
                    ? undefined
                    : said
                )
            }, (
                (row.error || row.value === null || row.value === undefined)
                ? "—"
                : row.kpi.format(row.value)
            )));

            return m("tr", kpiDrillAttrs(tile, row.kpi), cells);
        });

        if (anyScale) {
            let lead = [m("td"), m("td")];

            if (anyAlert) {
                lead.push(m("td"));
            }
            lines.push(m("tr", lead.concat([
                m("td", {class: "fb-dash-cell-graphic"}, draw.axis({
                    format: function (n) {
                        return Math.round(n) + "%";
                    },
                    max: DASH_PCT_MAX,
                    ticks: 3,
                    width: 150
                })),
                m("td")
            ])));
        }

        body = [
            m("table", {class: "fb-dash-kpi-table"}, lines),
            (
                anyScale
                ? m("div", {class: "fb-dash-caption"}, [
                    (
                        labels.length === 1
                        ? "100% = " + labels[0]
                        : (
                            "100% = each metric's own target, or its " +
                            "comparison where it has none"
                        )
                    ),
                    (
                        pendingSaid
                        ? " \u00b7 paler: " + pendingSaid
                        : ""
                    )
                ])
                : null
            )
        ];
    }

    return [
        m("div", headingDrag(tile), m("span", tile.heading || "Key Metrics")),
        body
    ];
}

/**
    What a row offers to show: the records that add up to it.

    A source says which records are behind a row and how to list them
    (`drillFor`); the framework turns that into a modal list -- see
    drill-dialog.js. A source that says nothing, or says nothing for this
    particular row, leaves the row as it was: not clickable, with no
    pointer inviting a click that does nothing.

    @private
    @param {Object} tile
    @param {Object} row
    @return {Object} Attributes for the row
*/
function drillAttrs(tile, row) {
    let source = sourceRegistry[tile.source] || {};

    if (!source.drillFor) {
        return {};
    }
    return drillRow(source.drillFor(drillTile(tile), row));
}

/**
    The same, for one metric row of a KPI tile. A metric is a single
    figure, so its descriptor takes no row.

    @private
    @param {Object} tile
    @param {Object} kpi The metric's descriptor
    @return {Object} Attributes for the row
*/
function kpiDrillAttrs(tile, kpi) {
    if (!kpi || !kpi.drillFor) {
        return {};
    }
    return drillRow(kpi.drillFor(drillTile(tile)));
}

/*
    The reporting date the tile is actually showing, not whatever is
    stored on it: a tile pins its own date only when somebody has pinned
    one, and otherwise shows the board's. A descriptor needs the date it
    drew to list the records behind that figure and no others.
*/
function drillTile(tile) {
    let layout = currentLayout;

    return Object.assign({}, tile, {
        asOf: tile.asOf || (layout && layout.asOf) || null
    });
}

// A descriptor that says nothing leaves the row as it was: not
// clickable, with no pointer inviting a click that does nothing.
function drillRow(spec) {
    if (!spec) {
        return {};
    }
    return {
        class: "fb-dash-row-drill",
        onclick: function () {
            startDrill(spec, []);
        },
        title: "Show the records behind this"
    };
}

/**
    Gets a descriptor ready and opens it. A plain descriptor opens at
    once; a function is called now, on the click, and what it answers --
    or resolves to -- is opened (see the module comment).

    @private
    @param {Object|Function} spec
    @param {Array} trail The lists this one is drilled from, nearest last
    @return {Promise}
*/
function startDrill(spec, trail) {
    if (typeof spec !== "function") {
        openDrill(spec, trail);
        return Promise.resolve();
    }

    return Promise.resolve().then(spec).then(function (ready) {
        if (ready) {
            openDrill(ready, trail);
        }
    }).catch(function (err) {
        showDrillError(err, trail);
    });
}

/*
    Getting a drill-down ready failed: say so where the list would have
    been, with the way back if there was somewhere to go back to.
*/
function showDrillError(err, trail) {
    let vm = f.createViewModel("Dialog", {
        icon: "error",
        message: (
            (err && err.message)
            ? err.message
            : String(err)
        ),
        title: "Could not show the records behind this"
    });

    vm.buttonCancel().hide();
    if (trail && trail.length) {
        vm.onOk(function () {
            openDrill(trail[trail.length - 1], trail.slice(0, -1));
        });
    }
    drillViewModel = vm;
    vm.show();
    m.redraw();
}

/**
    Opens the drill-down list for whatever was clicked.

    One dialog, rebuilt each time rather than one per tile: only one can
    be open at a time (it is modal), and a list configured for the last
    thing clicked is exactly what the next click wants replaced. A
    further drill from it replaces it in turn, remembering it in the
    trail so Back can reopen it.

    @private
    @param {Object} spec A descriptor (see the module comment)
    @param {Array} [trail] The lists this one is drilled from
*/
function openDrill(spec, trail) {
    let vm;
    let behind = trail || [];
    let options = {
        config: spec.config,
        feather: spec.feather,
        icon: spec.icon,
        title: spec.title,
        /*
            Opening a record leaves the board, which takes the dialog
            with it. What the back button promises is where you were,
            so the list is remembered on the way out and put back the
            next time the board is drawn (John, Oct 2026).
        */
        onLeave: function () {
            drillOnReturn = {spec, trail: behind};
        }
    };

    if (spec.drillFor) {
        options.drill = {
            icon: spec.drillIcon,
            label: spec.drillLabel,
            onclick: function (record) {
                let next = spec.drillFor(record);

                if (!next) {
                    return;
                }
                vm.cancel();
                startDrill(next, behind.concat([spec]));
            }
        };
    }
    if (behind.length) {
        options.onBack = function () {
            vm.cancel();
            openDrill(behind[behind.length - 1], behind.slice(0, -1));
        };
    }

    vm = f.createViewModel("DrillDialog", options);
    drillOnReturn = null;
    drillViewModel = vm;
    vm.show();
    m.redraw();
}

/**
    Formatters for a measure tile, taken from the source where it supplies
    them. A source that says nothing gets plain localized numbers, which is
    wrong for money and right for everything else -- so money sources supply
    their own.

    `formatFor(tile)` is for a source whose measures are not all the same
    kind of number -- inventory value and inventory quantity on the same
    tile, say, where money formatting is right for one and wrong for the
    other. It is asked per tile and wins over `format`; a source whose
    amount is always money needs only `format`.
*/
function measureFormats(source, tile) {
    let given = (source && source.format) || {};
    let plain = function (n) {
        return Number(n).toLocaleString();
    };

    if (source && source.formatFor) {
        given = Object.assign({}, given, source.formatFor(tile || {}));
    }

    return {
        amount: given.amount || plain,
        compact: given.compact || given.amount || plain,
        units: given.units || plain
    };
}

/**
    What the marks on a bullet tile mean, naming only the ones that are
    actually drawn.

    A legend for a mark the tile does not carry is worse than no legend:
    it sends somebody looking for something that is not there.
*/
function markerCaption(data, hasComparison, hasTarget, targetName) {
    let said = [];

    if (hasComparison) {
        said.push("short bar: " + (data.comparisonLabel || "prior year"));
    }
    if (hasTarget) {
        said.push("full line: " + targetName);
    }
    if (!said.length) {
        return "";
    }
    return said.join(" \u00b7 ");
}

// Select-backed tile options arrive as "true" or "".
function isOn(value) {
    return value === true || value === "true";
}

/**
    Small multiples: a sparkline per row on one shared zero-based scale,
    stated once in the caption.
*/
function multiplesBody(tile, data, fmt, draw) {
    let rows = data.rows;
    let history = alignedHistory(rows);
    let high = 0;
    let source = sourceRegistry[tile.source] || {};
    let better = (
        source.betterFor
        ? source.betterFor(tile)
        : "higher"
    );

    history.forEach(function (points) {
        points.forEach(function (n) {
            if (n > high) {
                high = n;
            }
        });
    });
    high = draw.niceMax(high);

    return [
        m("div", {class: "fb-dash-multiples"}, rows.map(function (row, i) {
            let aim = drawnTarget(tile, row);
            let level = alertLevel(
                row.amount,
                (
                    aim === null
                    ? row.comparison
                    : aim
                ),
                better
            );

            return m("div", {class: "fb-dash-multiple"}, [
                m("div", {class: "fb-dash-multiple-head"}, [
                    (
                        level > 0
                        ? draw.alert({
                            level,
                            size: 8,
                            title: alertTitle(
                                level,
                                better,
                                data.comparisonLabel || "prior year"
                            )
                        })
                        : null
                    ),
                    m("span", {class: "fb-dash-multiple-label"}, (
                        row.label || row.key || "—"
                    ))
                ]),
                (
                    history[i].length > 1
                    ? draw.sparkline({
                        height: 28,
                        high,
                        low: 0,
                        points: history[i],
                        title: (row.label || row.key) + ", by month",
                        width: 110
                    })
                    : m("div", {class: "fb-dash-cell-nil"}, "—")
                ),
                m("div", {class: "fb-dash-multiple-value"}, (
                    fmt.amount(row.amount)
                ))
            ]);
        })),
        m("div", {class: "fb-dash-caption"}, (
            (history.length && history[0].length)
            ? (
                "Each: the last " + history[0].length + " months, on " +
                "one scale from 0 to " + fmt.compact(high)
            )
            : "No monthly history to draw"
        ))
    ];
}

/**
    One grouped measure tile: a measure broken down by a dimension, drawn as
    bullet rows against a comparison, as ranked bars, as a plain numeric
    table, or as small multiples. One zero-based scale across rows, axis
    stated once. Units may ride alongside on their own scale.
*/
function measureTile(tile) {
    let state = tileState[tile.id] || {status: "loading"};
    let source = sourceRegistry[tile.source] || {};
    let draw = f.catalog().store().global().dashboardDraw;
    let fmt = measureFormats(source, tile);
    let data = state.data;
    let display = tile.display || "bullets";
    let better = (
        source.betterFor
        ? source.betterFor(tile)
        : "higher"
    );
    // The tile may be titled outright; failing that a source gets to name
    // the tile from its own options, so a heading follows the dimension and
    // window rather than going stale when they change.
    let named = (
        source.headingFor
        ? source.headingFor(tile)
        : source.name
    );
    let heading = tile.heading || named || "Measure";
    // Wide enough for the axis beneath it to label five intervals without
    // the labels running into each other, which at 150 they do.
    let width = 220;
    let unitsWidth = 120;
    let body;
    let total = null;

    if (state.status !== "ready") {
        body = m("div", {class: "fb-dash-tile-empty"}, "Loading…");
    } else if (state.error) {
        body = m("div", {class: "fb-dash-tile-error"}, state.error);
    } else if (data.needsRefresh) {
        body = m("div", {class: "fb-dash-tile-empty"}, (
            "No figures yet. Press Refresh on the Home tab to build them."
        ));
    } else if (!data.rows || !data.rows.length) {
        body = m("div", {class: "fb-dash-tile-empty"}, (
            "Nothing in this period"
        ));
    } else if (display === "multiples") {
        total = data.total;
        body = multiplesBody(tile, data, fmt, draw);
    } else {
        let rows = data.rows;
        let history = alignedHistory(rows);
        let hasComparison = rows.some(function (row) {
            return row.comparison !== undefined && row.comparison !== null;
        });
        let hasTarget = rows.some(function (row) {
            return drawnTarget(tile, row) !== null;
        });
        // Opt-in rather than opt-out: a sparkline beside a bar says
        // something the bar does not, but on every row of every tile it is
        // just ink.
        let hasSpark = tile.showSpark === true && history.some(function (h) {
            return h.length > 1;
        });
        let showPct = tile.showPercent !== false;
        // Hidden for a tile read across from a neighbour sorted by name.
        let showNames = !isOn(tile.hideLabels);
        let showUnits = isOn(tile.showUnits) && rows.some(function (row) {
            return row.units !== undefined && row.units !== null;
        });
        let levels = rows.map(function (row) {
            let aim = drawnTarget(tile, row);

            return alertLevel(
                row.amount,
                (
                    aim === null
                    ? row.comparison
                    : aim
                ),
                better
            );
        });
        let anyAlert = levels.some(function (level) {
            return level > 0;
        });
        let top = 0;
        let unitsTop = 0;
        let lines;
        let max;
        let unitsMax;
        let mode = display;

        rows.forEach(function (row) {
            let against = row.comparison || 0;
            // A target beyond the longest bar still has to fit, or the
            // mark that says "this is where we should be" sits off the
            // end of the chart.
            let aim = drawnTarget(tile, row);
            let candidate = Math.max(
                Number(row.amount),
                Number(against),
                Number(aim) || 0
            );
            let units = Math.max(
                Number(row.units) || 0,
                Number(row.unitsComparison) || 0
            );

            if (candidate > top) {
                top = candidate;
            }
            if (units > unitsTop) {
                unitsTop = units;
            }
        });
        max = draw.niceMax(top);
        unitsMax = draw.niceMax(unitsTop);
        total = data.total;

        // Absent means absent: with nothing to compare against and
        // nothing to aim at, bullets are just bars with marks that would
        // never be drawn, so say bars. A target alone is reason enough
        // to keep them -- it is the mark the bullet was designed for.
        if (mode === "bullets" && !hasComparison && !hasTarget) {
            mode = "bars";
        }

        lines = rows.map(function (row, index) {
            let amount = Number(row.amount);
            let label = row.label || row.key || "—";
            let points = history[index];
            let against = (
                row.comparison === null
                ? undefined
                : row.comparison
            );
            let aim = drawnTarget(tile, row);
            let said = label + ": " + fmt.amount(amount);
            let graphic;
            let cells = [];

            if (against !== undefined) {
                said += (
                    " against " + fmt.amount(against) + " " +
                    (data.comparisonLabel || "prior year")
                );
            }
            if (aim !== null) {
                said += ", target " + fmt.amount(aim);
            }

            if (mode === "bullets") {
                graphic = draw.bullet({
                    comparison: against,
                    max,
                    ranges: [],
                    target: (
                        aim === null
                        ? undefined
                        : aim
                    ),
                    title: said,
                    value: amount,
                    width,
                    height: 14
                });
            } else if (mode === "bars") {
                graphic = draw.bar({
                    max,
                    title: said,
                    value: amount,
                    width,
                    height: 11
                });
            }

            if (hasSpark) {
                cells.push(m("td", {class: "fb-dash-cell-spark"}, (
                    points.length > 1
                    ? draw.sparkline({points, width: 76, height: 16})
                    : null
                )));
            }
            // Between the spark and the name, not the row's leading edge
            // (John, Oct 2026).
            if (anyAlert) {
                cells.push(m("td", {class: "fb-dash-cell-alert"}, draw.alert({
                    level: levels[index],
                    title: alertTitle(
                        levels[index],
                        better,
                        (
                            aim === null
                            ? data.comparisonLabel || "prior year"
                            : "target"
                        )
                    )
                })));
            }
            if (showNames) {
                cells.push(m("td", {class: "fb-dash-cell-name"}, label));
            }
            if (graphic) {
                cells.push(m("td", {class: "fb-dash-cell-graphic"}, graphic));
            }
            cells.push(m("td", {
                class: "fb-dash-cell-value",
                title: (
                    showNames
                    ? undefined
                    : label
                )
            }, fmt.amount(amount)));
            if (showPct) {
                cells.push(m("td", {class: "fb-dash-cell-pct"}, (
                    Math.round(row.pctOfTotal || 0) + "%"
                )));
            }
            if (showUnits) {
                let unitsAgainst = (
                    (
                        row.unitsComparison === null ||
                        row.unitsComparison === undefined
                    )
                    ? undefined
                    : row.unitsComparison
                );

                if (mode !== "table") {
                    cells.push(m("td", {
                        class: "fb-dash-cell-graphic fb-dash-cell-units"
                    }, draw.bullet({
                        comparison: (
                            mode === "bullets"
                            ? unitsAgainst
                            : undefined
                        ),
                        max: unitsMax,
                        ranges: [],
                        title: (
                            label + ": " + fmt.units(row.units) + " units" + (
                                unitsAgainst === undefined
                                ? ""
                                : (
                                    " against " + fmt.units(unitsAgainst) +
                                    " " + (data.comparisonLabel || "prior year")
                                )
                            )
                        ),
                        value: Number(row.units) || 0,
                        width: unitsWidth,
                        height: 14
                    })));
                }
                cells.push(m("td", {class: "fb-dash-cell-value"}, (
                    fmt.units(row.units || 0)
                )));
            }

            return m("tr", drillAttrs(tile, row), cells);
        });

        if (mode !== "table") {
            let lead = [];
            let trail = [m("td")];
            let index = 0;
            let before = [hasSpark, showNames, anyAlert];
            let span = before.filter(Boolean).length;

            while (index < span) {
                lead.push(m("td"));
                index += 1;
            }
            if (showPct) {
                trail.push(m("td"));
            }
            if (showUnits) {
                trail.push(m("td", {class: "fb-dash-cell-graphic"}, draw.axis({
                    format: fmt.units,
                    max: unitsMax,
                    ticks: 2,
                    width: unitsWidth
                })));
                trail.push(m("td"));
            }
            lines.push(m("tr", lead.concat([
                m("td", {class: "fb-dash-cell-graphic"}, draw.axis({
                    format: fmt.compact,
                    max,
                    width
                }))
            ]).concat(trail)));
        }

        body = [
            m("table", {class: "fb-dash-measure-table"}, lines),
            (
                mode === "bullets"
                ? m("div", {class: "fb-dash-caption"}, markerCaption(
                    data,
                    hasComparison,
                    hasTarget,
                    targetLabel(tile, data.comparisonLabel)
                ) + (
                    showUnits
                    ? " \u00b7 right: units sold"
                    : ""
                ))
                : null
            )
        ];
    }

    return [
        m("div", headingDrag(tile), [
            m("span", heading),
            (
                total === null
                ? null
                : m("span", {class: "fb-dash-tile-total"}, fmt.amount(total))
            )
        ]),
        body
    ];
}

/*
    Due-date histogram: open orders by when they are due, in day, week or
    month buckets around the reporting date. Past buckets sit left of the
    "now" line in red. The current week or month straddles the line, so it
    appears twice: its overdue part on the left, the rest on the right.
    Several schedules are drawn side by side in each bucket on one scale
    (Few's comparison), told apart by intensity; red keeps that intensity.
*/
const DASH_HIST_SPAN = {
    day: {after: 21, before: 7},
    month: {after: 12, before: 4},
    week: {after: 13, before: 6}
};
const DASH_HIST_NOUNS = {
    day: "day",
    month: "month",
    week: "week"
};
const DASH_HIST_MONTHS = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
];

// Measured plot sizes by tile id, so the chart fills whatever it is given.
let histSizes = {};

function utcDay(text) {
    return new Date(text + "T00:00:00Z");
}

function dayText(date) {
    return date.toISOString().slice(0, 10);
}

function periodStart(date, bucket) {
    let out = new Date(date.getTime());

    if (bucket === "month") {
        out.setUTCDate(1);
    } else if (bucket === "week") {
        // Monday, as Postgres date_trunc has it
        out.setUTCDate(out.getUTCDate() - ((out.getUTCDay() + 6) % 7));
    }
    return out;
}

function addPeriods(date, bucket, count) {
    let out = new Date(date.getTime());

    if (bucket === "month") {
        out.setUTCMonth(out.getUTCMonth() + count);
    } else {
        out.setUTCDate(out.getUTCDate() + count * (
            bucket === "week"
            ? 7
            : 1
        ));
    }
    return out;
}

function periodLabel(date, bucket) {
    let month = DASH_HIST_MONTHS[date.getUTCMonth()];

    if (bucket === "month") {
        return (
            date.getUTCMonth() === 0
            ? month + " " + String(date.getUTCFullYear()).slice(2)
            : month
        );
    }
    return month + " " + date.getUTCDate();
}

/**
    The buckets around a reporting date, oldest first, and a function
    placing a schedule row into one of them (or "earlier"/"later").

    `maxHorizon`, when a positive number, caps how many buckets ahead of
    "now" are drawn -- it only shortens the forward-looking window
    (DASH_HIST_SPAN[bucket].after); how far back the chart looks is
    untouched, since the tile's own setting is about limiting lookahead,
    not lookback.

    @param {String} asOf
    @param {String} bucket
    @param {Number} [maxHorizon]
*/
function histBuckets(asOf, bucket, maxHorizon) {
    let span = DASH_HIST_SPAN[bucket] || DASH_HIST_SPAN.week;
    let at = utcDay(asOf);

    if (maxHorizon > 0) {
        span = Object.assign({}, span, {after: maxHorizon});
    }
    let first = periodStart(at, bucket);
    let split = bucket !== "day";
    let buckets = [];
    let index = span.before;
    let oldest;
    let newest;

    while (index > 0) {
        let back = addPeriods(first, bucket, -index);

        buckets.push({key: dayText(back), late: true, start: back});
        index -= 1;
    }
    if (split) {
        buckets.push({
            key: dayText(first) + ":late",
            late: true,
            partial: true,
            start: first
        });
    }
    index = 0;
    while (index < span.after) {
        let ahead = addPeriods(first, bucket, index);

        buckets.push({
            key: dayText(ahead),
            late: false,
            partial: split && index === 0,
            start: ahead
        });
        index += 1;
    }
    oldest = buckets[0].key;
    newest = buckets[buckets.length - 1].key;

    return {
        buckets,
        place: function (row) {
            if (row.late) {
                if (split && row.period === dayText(first)) {
                    return row.period + ":late";
                }
                return (
                    row.period < oldest
                    ? "earlier"
                    : row.period
                );
            }
            return (
                row.period > newest
                ? "later"
                : row.period
            );
        }
    };
}

function histFormats(series) {
    let first = series[0] || {};

    return measureFormats(first.schedule);
}

// Keeps the plot sized to its box; redraws only when the box changed.
function histMeasure(id) {
    function measure(vnode) {
        let width = vnode.dom.clientWidth;
        let height = vnode.dom.clientHeight;
        let was = histSizes[id] || {};

        if (
            Math.abs((was.width || 0) - width) > 1 ||
            Math.abs((was.height || 0) - height) > 1
        ) {
            histSizes[id] = {height, width};
            window.requestAnimationFrame(m.redraw);
        }
    }
    return {oncreate: measure, onupdate: measure};
}

/*
    The due dates a bar counts, first and last inclusive. A whole period
    for a bar that is all one side of the reporting date; the current
    period is drawn as two bars, its late half ending the day before the
    reporting date and its other half starting on it.
*/
function histBarWindow(column, bucket, asOf) {
    let start = column.start;
    let end = addPeriods(start, bucket, 1);
    let at = utcDay(asOf);
    let last;

    end.setUTCDate(end.getUTCDate() - 1);
    last = end;
    if (column.partial && column.late) {
        last = new Date(at.getTime());
        last.setUTCDate(last.getUTCDate() - 1);
    }
    if (column.partial && !column.late) {
        start = at;
    }
    return {from: dayText(start), to: dayText(last)};
}

function histogramTile(tile) {
    let state = tileState[tile.id] || {status: "loading"};
    let draw = f.catalog().store().global().dashboardDraw;
    let value = (
        tile.value === "units"
        ? "units"
        : "amount"
    );
    let bucket = tile.bucket || "week";
    let keys = tile.schedules || [];
    let wanted = keys.map(function (key) {
        return scheduleRegistry[key];
    }).filter(Boolean);
    let named = wanted.map(function (one) {
        return one.name;
    }).join(", ");
    let heading = tile.heading || (
        (named || "Orders") + " due by " + DASH_HIST_NOUNS[bucket]
    );
    let body;
    let total = null;
    let fmt = histFormats(wanted.map(function (schedule) {
        return {schedule};
    }));

    if (state.status !== "ready") {
        body = m("div", {class: "fb-dash-tile-empty"}, "Loading…");
    } else if (state.error) {
        body = m("div", {class: "fb-dash-tile-error"}, state.error);
    } else {
        let series = state.series;
        let asOf = series[0].data.asOf;
        let grid = histBuckets(asOf, bucket, tile.maxHorizon);
        let edges = {earlier: [], later: []};
        let sums = series.map(function (one, which) {
            let by = {};

            edges.earlier[which] = 0;
            edges.later[which] = 0;
            let rows = one.data.rows || [];

            rows.forEach(function (row) {
                let key = grid.place(row);
                let n = Number(row[value]) || 0;

                total += n;
                if (key === "earlier" || key === "later") {
                    edges[key][which] += n;
                } else {
                    by[key] = (by[key] || 0) + n;
                }
            });
            return by;
        });
        let size = histSizes[tile.id];
        let notes = [];
        let earlier = edges.earlier.reduce((a, b) => a + b, 0);
        let later = edges.later.reduce((a, b) => a + b, 0);
        let lastDay = grid.buckets[grid.buckets.length - 1].start;

        total = total || 0;
        if (value === "units") {
            fmt = Object.assign({}, fmt, {
                amount: fmt.units,
                compact: fmt.units
            });
        }
        if (series.length > 1) {
            series.forEach(function (one, which) {
                notes.push(m("span", {class: "fb-dash-hist-key"}, [
                    m("span", {
                        class: "fb-dash-hist-swatch fb-dash-hist-s" + which
                    }),
                    one.schedule.name
                ]));
            });
            // A past-due bar is drawn in the alert hue at its series' own
            // intensity (see dashColumns), so the key needs one swatch per
            // series too -- a single generic "past due" entry cannot say
            // which series a dimmer red bar belongs to.
            series.forEach(function (one, which) {
                notes.push(m("span", {class: "fb-dash-hist-key"}, [
                    m("span", {
                        class: (
                            "fb-dash-hist-swatch fb-dash-hist-late " +
                            "fb-dash-hist-s" + which
                        )
                    }),
                    one.schedule.name + " past due"
                ]));
            });
        } else {
            notes.push(m("span", {class: "fb-dash-hist-key"}, [
                m("span", {class: "fb-dash-hist-swatch fb-dash-hist-late"}),
                "past due"
            ]));
        }
        if (earlier > 0) {
            notes.push(m("span", {class: "fb-dash-hist-earlier"}, (
                "Due before " + periodLabel(grid.buckets[0].start, bucket) +
                ": " + fmt.amount(earlier)
            )));
        }
        if (later > 0) {
            notes.push(m("span", {class: "fb-dash-hist-key"}, (
                "After " + periodLabel(lastDay, bucket) + ": " +
                fmt.amount(later)
            )));
        }

        let columns = grid.buckets.map(function (one) {
            let label = periodLabel(one.start, bucket);

            // The current period's overdue half is unlabelled;
            // its other half carries the name.
            return {
                label: (
                    (one.late && one.partial)
                    ? ""
                    : label
                ),
                name: label,
                late: one.late,
                partial: one.partial,
                start: one.start,
                values: sums.map(function (by) {
                    return by[one.key] || 0;
                })
            };
        });

        // DASH_HIST_SPAN's lookback is a fixed number of periods, not a
        // promise every one of them has data -- a short backlog still
        // gets the full six-week runway, padded with nothing to look
        // at. Drop past columns with nothing in them off the front
        // until one actually has a value, so the chart starts where
        // the backlog does; the split column framing "now" is never
        // dropped, even empty, since it marks the boundary itself.
        while (
            columns.length > 0 &&
            columns[0].late &&
            !columns[0].partial &&
            columns[0].values.every(function (v) {
                return v === 0;
            })
        ) {
            columns.shift();
        }

        body = [
            m("div", Object.assign({
                class: "fb-dash-hist-plot"
            }, histMeasure(tile.id)), (
                size
                ? draw.columns({
                    asOfLabel: (
                        asOf === dayText(f.shiftToBusinessDate(new Date()))
                        ? "Today"
                        : asOfText(asOf)
                    ),
                    buckets: columns,
                    format: fmt.compact,
                    height: size.height,
                    names: series.map(function (one) {
                        return one.schedule.name;
                    }),
                    /*
                        A bar offers what stands behind it when its
                        schedule says (drillFor) -- the same click and
                        list as a measure row's.
                    */
                    barAttrs: function (column, which) {
                        let schedule = series[which].schedule;
                        let span;

                        if (!schedule.drillFor) {
                            return null;
                        }
                        span = histBarWindow(column, bucket, asOf);
                        return drillRow(schedule.drillFor({
                            asOf,
                            bucket,
                            from: span.from,
                            label: column.name,
                            late: column.late,
                            to: span.to
                        }));
                    },
                    titleFormat: fmt.amount,
                    width: size.width
                })
                : null
            )),
            m("div", {class: "fb-dash-caption fb-dash-hist-notes"}, notes)
        ];
    }

    return [
        m("div", headingDrag(tile), [
            m("span", heading),
            (
                total === null
                ? null
                : m("span", {class: "fb-dash-tile-total"}, fmt.amount(total))
            )
        ]),
        body
    ];
}

function tileBody(tile) {
    if (tile.type === "kpi") {
        return kpiTile(tile);
    }
    if (tile.type === "histogram") {
        return histogramTile(tile);
    }
    return measureTile(tile);
}

/*
    While a tile is being dragged: which tile, whether it is being moved
    or resized, where the pointer started, and where it would land.
    Null the rest of the time, which is also how the board knows not to
    draw the outline.
*/
let dragState = null;

/**
    The board's grid geometry, measured rather than assumed.

    Padding and gap are in the stylesheet, and a copy of them here would
    be a second place to change and a silent half-cell error the day
    somebody changed only one. Measured from the element, this follows
    the stylesheet and the app's scale without being told about either.

    Row height comes from `viewport` -- the fixed-height scrolling frame
    around the board -- rather than from the board itself: the board can
    now run taller than that once a push grows it past DASH_ROWS, and
    dividing its own height by DASH_ROWS would inflate every row the
    moment there is more than a screenful of them. Width still comes from
    `board`, which is exactly as wide as the viewport either way, since
    only rows ever scroll.
*/
function gridMetrics(viewport, board) {
    let box = board.getBoundingClientRect();
    let style = window.getComputedStyle(board);
    let padLeft = parseFloat(style.paddingLeft) || 0;
    let padTop = parseFloat(style.paddingTop) || 0;
    let padRight = parseFloat(style.paddingRight) || 0;
    let padBottom = parseFloat(style.paddingBottom) || 0;
    let gapX = parseFloat(style.columnGap) || 0;
    let gapY = parseFloat(style.rowGap) || 0;
    let usableW = box.width - padLeft - padRight - gapX * (DASH_COLS - 1);
    let usableH = (
        viewport.clientHeight - padTop - padBottom - gapY * (DASH_ROWS - 1)
    );

    return {
        box,
        gapX,
        gapY,
        padLeft,
        padTop,
        cellW: usableW / DASH_COLS,
        cellH: usableH / DASH_ROWS
    };
}

/**
    How many whole cells a pointer has travelled since the drag began.
*/
function cellDelta(metrics, fromX, fromY, toX, toY) {
    return {
        cols: Math.round((toX - fromX) / (metrics.cellW + metrics.gapX)),
        rows: Math.round((toY - fromY) / (metrics.cellH + metrics.gapY))
    };
}

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value));
}

/**
    Follows the pointer, working out where the tile would land.

    Columns are clamped to the board, a fixed-width edge with nowhere
    outside it to go. Rows are only floored at 1 (or DASH_MIN_ROWS for a
    resize's height) -- dragging past DASH_ROWS is fine now, since that is
    only where the board starts scrolling, not where it ends.
*/
function dragMove(event) {
    let state = dragState;
    let viewport;
    let board;
    let metrics;
    let moved;

    if (!state) {
        return;
    }
    viewport = document.querySelector(".fb-dash-viewport");
    board = document.querySelector(".fb-dash-board");
    if (!viewport || !board) {
        return;
    }
    metrics = gridMetrics(viewport, board);
    moved = cellDelta(
        metrics,
        state.startX,
        state.startY,
        event.clientX,
        event.clientY
    );

    if (state.mode === "move") {
        state.cols = state.fromCols;
        state.rows = state.fromRows;
        state.col = clamp(
            state.fromCol + moved.cols,
            1,
            DASH_COLS - state.cols + 1
        );
        state.row = Math.max(1, state.fromRow + moved.rows);
    } else {
        state.col = state.fromCol;
        state.row = state.fromRow;
        state.cols = clamp(
            state.fromCols + moved.cols,
            DASH_MIN_COLS,
            DASH_COLS - state.col + 1
        );
        state.rows = Math.max(
            DASH_MIN_ROWS,
            state.fromRows + moved.rows
        );
    }
    m.redraw();
}

/**
    Drops the tile where the outline says.

    The dragged tile lands exactly there -- that is the spot somebody just
    chose -- and pushDown moves only whatever it now overlaps, straight
    down, rather than the move silently failing because something was
    already there.
*/
function dragEnd() {
    let state = dragState;
    let layout;
    let moved;
    let tiles;

    window.removeEventListener("pointermove", dragMove);
    window.removeEventListener("pointerup", dragEnd);
    window.removeEventListener("pointercancel", dragEnd);
    dragState = null;

    if (!state || !currentLayout) {
        m.redraw();
        return;
    }

    layout = currentLayout;
    moved = layout.tiles.find(function (tile) {
        return tile.id === state.id;
    });
    if (!moved) {
        m.redraw();
        return;
    }

    tiles = layout.tiles.map(function (tile) {
        if (tile.id !== state.id) {
            return tile;
        }
        return Object.assign({}, tile, {
            col: state.col,
            cols: state.cols,
            row: state.row,
            rows: state.rows
        });
    });
    currentLayout = Object.assign({}, layout, {
        tiles: pushDown(tiles, state.id)
    });
    loadAll(currentLayout);
    saveDraft(currentLayout);
    m.redraw();
}

function dragBegin(event, tile, mode) {
    // Only the primary button, and never a drag that starts on the
    // control whose whole job is to be clicked.
    if (event.button !== 0) {
        return;
    }
    event.preventDefault();
    dragState = {
        col: tile.col,
        cols: tile.cols,
        fromCol: tile.col,
        fromCols: tile.cols,
        fromRow: tile.row,
        fromRows: tile.rows,
        id: tile.id,
        mode,
        row: tile.row,
        rows: tile.rows,
        startX: event.clientX,
        startY: event.clientY
    };
    window.addEventListener("pointermove", dragMove);
    window.addEventListener("pointerup", dragEnd);
    window.addEventListener("pointercancel", dragEnd);
}

/**
    The outline showing where a dragged tile would land, drawn in the
    grid itself so it cannot disagree with where the tile actually goes.
*/
function dropOutline() {
    if (!dragState) {
        return [];
    }
    // Keyed like the tiles it sits among: Mithril wants every child of
    // a list keyed or none of them, and an unkeyed hole here takes the
    // whole board down rather than just losing the outline.
    return [m("div", {
        class: "fb-dash-drop",
        key: "fb-dash-drop",
        style: {
            "grid-column": dragState.col + " / span " + dragState.cols,
            "grid-row": dragState.row + " / span " + dragState.rows
        }
    })];
}

/**
    The corner somebody drags to resize a tile.
*/
function resizeHandle(tile) {
    return m("div", {
        class: "fb-dash-tile-resize",
        title: "Drag to resize",
        onpointerdown: function (e) {
            dragBegin(e, tile, "resize");
        }
    });
}

/**
    The control that takes a tile off the board.

    In the tile's own top corner, opposite the resize grip, rather than
    in a mode somebody has to enter first: a board is arranged by trying
    things, and a tile you cannot get rid of makes trying things
    expensive. It sat beside the heading while a tile had no boundary and
    nothing but adjacency said which tile a control belonged to; now that
    a tile is a card with an edge, the corner says it (John, Oct 2026).

    Faint until the tile is hovered, so a board being read is not a board
    covered in buttons.
*/
/**
    The heading doubles as the handle a tile is dragged by.

    No separate grip: the heading is the only part of a tile that is not
    data, it is in the same place on every tile, and a board people are
    meant to arrange should not need a mode or a grip to be discovered
    first.
*/
function headingDrag(tile) {
    return {
        class: "fb-dash-tile-heading",
        onpointerdown: function (e) {
            if (e.target.closest(".fb-dash-tile-remove")) {
                return;
            }
            dragBegin(e, tile, "move");
        }
    };
}

function removeControl(tile) {
    return m("button", {
        class: "fb-dash-tile-remove",
        title: "Take this tile off the board",
        onclick: function () {
            removeTile(tile.id);
        }
    }, "\u00d7");
}

/**
    Opens the tile in the same dialog it was added from, settings
    already filled in -- what used to take a delete and a re-add.
    main.js owns that dialog, so this only asks for it to open.
*/
function editControl(tile) {
    return m("button", {
        class: "fb-dash-tile-edit",
        title: "Edit this tile",
        onclick: function () {
            let open = f.catalog().store().global().dashboardEditTile;

            if (open) {
                open(tile);
            }
        }
    }, "\u270e");
}

/**
    The wallpaper behind the whole dashboard page -- not just the tile
    board, but the title bar, the layout picker, and the As Of line
    above it too (client/main.js's home view reads this same style and
    wraps all of it in one ".fb-dash-page" element, so the image paints
    once as a single backdrop rather than restarting at the board's own
    edge). From whichever package's manifest last carried a sibling
    "dashboard" image (brandingSettings, set by installer.js's
    saveBranding -- see scripts/branding-settings.json). `{}` when none
    is set, which leaves `style.background-image` unset.

    `cover` rather than John's original "scale to full height, crop a
    wide image's sides, leave bare margins around a narrow one" (Oct
    2026): a photo that doesn't fill its frame reads as broken, not as
    wallpaper, so every image now fills both dimensions and crops
    whichever one overflows, centered, regardless of its own aspect
    ratio.

    @method wallpaperStyle
    @return {Object}
*/
function wallpaperStyle() {
    let models = f.catalog().store().models();
    let settings = (
        models.brandingSettings
        ? models.brandingSettings()
        : null
    );
    let value = (
        (settings && settings.data && settings.data.dashboardImage)
        ? settings.data.dashboardImage()
        : ""
    );
    let src;

    if (!value) {
        return {};
    }

    src = f.uploadUrl(value);

    return {
        "background-image": "url(\"" + src + "\")",
        "background-position": "center center",
        "background-repeat": "no-repeat",
        "background-size": "cover"
    };
}
f.catalog().register("global", "dashboardWallpaperStyle", wallpaperStyle);

/*
    How tall one board row is, in pixels. Measured from the viewport (the
    fixed-height frame the board scrolls inside) rather than assumed, and
    kept fixed regardless of how many rows the board currently needs --
    see syncBoardRowHeight. Null until the first measurement lands, which
    is why the view below falls back to 1fr for that first paint.
*/
let boardRowHeight = null;

/**
    Measures what one row ought to be from the viewport's own height --
    not the board's, which can now run taller than the viewport once a
    push grows it past DASH_ROWS -- and redraws once that settles on a
    new value. Run from the viewport's oncreate/onupdate, so a changed
    window size or ribbon height is picked up the next time the board
    redraws rather than needing a dedicated resize listener.
*/
function syncBoardRowHeight(viewport) {
    let board = viewport.querySelector(".fb-dash-board");
    let style;
    let padTop;
    let padBottom;
    let gapY;
    let next;

    if (!board) {
        return;
    }
    style = window.getComputedStyle(board);
    padTop = parseFloat(style.paddingTop) || 0;
    padBottom = parseFloat(style.paddingBottom) || 0;
    gapY = parseFloat(style.rowGap) || 0;
    next = (
        (viewport.clientHeight - padTop - padBottom) -
        gapY * (DASH_ROWS - 1)
    ) / DASH_ROWS;

    if (
        next > 0 &&
        (!boardRowHeight || Math.abs(next - boardRowHeight) > 0.5)
    ) {
        boardRowHeight = next;
        m.redraw();
    }
}

let dashboard = {
    oninit: function () {
        /*
            Back from a record opened out of a drill-down: the list that
            record came from is what "back" meant, so it opens again.
        */
        if (drillOnReturn) {
            openDrill(drillOnReturn.spec, drillOnReturn.trail);
        }

        /*
            Coming back to the board, not arriving at it: whatever was
            being arranged is still there. The Home tab's buttons show on
            every page, so a tile can be added from a workbook and found
            waiting here, and a trip out to look something up should not
            cost an arrangement that was never saved.
        */
        // Every visit, so a changed target shows next time.
        loadTargets();

        if (currentLayout) {
            loadAll(currentLayout);
            return;
        }

        // Draws the composed board straight away and swaps in the saved
        // layout when it arrives: a dashboard that shows nothing until a
        // round trip finishes is a dashboard that looks broken on a slow
        // connection.
        currentLayout = composeLayout();
        loadAll(currentLayout);
        startingLayout().then(function (layout) {
            currentLayout = layout;
            loadAll(layout);
            m.redraw();
        });
    },
    view: function () {
        let layout = currentLayout || composeLayout();
        let maxRow;

        // A module that registered after this board was built gets its tile
        // without the page being reloaded. A saved layout keeps its own
        // arrangement and gains only what is new to it.
        if (layout.version !== registryVersion) {
            layout = (
                layout.name
                ? withNewcomers(layout)
                : composeLayout()
            );
            currentLayout = layout;
            loadAll(layout);
        }

        // However many rows the tiles actually need, never fewer than
        // DASH_ROWS -- that floor is what keeps an empty or lightly used
        // board filling the frame instead of looking cramped at the top.
        maxRow = layout.tiles.reduce(function (max, tile) {
            return Math.max(max, tile.row + tile.rows - 1);
        }, DASH_ROWS);

        return m("div", {class: "fb-dash-frame"}, [
            // Modal, so it sits with the board rather than over a tile.
            // Its Sort and Filter dialogs are rendered BESIDE it rather
            // than inside it: a modal opened inside another modal paints
            // in front but cannot be clicked. The .pure-form wrapper is
            // what styles their controls, same as a workbook page.
            (
                drillViewModel
                ? m("div", {class: "pure-form"}, [
                    // Keyed, so the next list in a drill is a new dialog
                    // rather than this one redrawn with another's model.
                    // In a fragment of its own: mithril wants keyed
                    // siblings or none.
                    [m(f.getComponent("Dialog"), {
                        key: drillViewModel.ids().dialog,
                        viewModel: drillViewModel
                    })],
                    (
                        drillViewModel.sortDialog
                        ? m(f.getComponent("SortDialog"), {
                            viewModel: drillViewModel.sortDialog()
                        })
                        : null
                    ),
                    (
                        drillViewModel.filterDialog
                        ? m(f.getComponent("FilterDialog"), {
                            viewModel: drillViewModel.filterDialog()
                        })
                        : null
                    )
                ])
                : null
            ),
            refreshBar(layout),
            m("div", {
                class: "fb-dash-viewport",
                oncreate: function (vnode) {
                    syncBoardRowHeight(vnode.dom);
                },
                onupdate: function (vnode) {
                    syncBoardRowHeight(vnode.dom);
                }
            }, [
                m("div", {
                    class: "fb-dash-board",
                    style: {
                        "grid-template-columns": (
                            "repeat(" + DASH_COLS + ", 1fr)"
                        ),
                        "grid-template-rows": (
                            "repeat(" + maxRow + ", " + (
                                boardRowHeight
                                ? boardRowHeight + "px"
                                : "1fr"
                            ) + ")"
                        )
                    }
                }, layout.tiles.map(function (tile) {
                    let dragging = (
                        dragState !== null && dragState.id === tile.id
                    );

                    return m("section", {
                        class: (
                            dragging
                            ? "fb-dash-tile fb-dash-tile-dragging"
                            : "fb-dash-tile"
                        ),
                        key: tile.id,
                        style: {
                            "grid-column": tile.col + " / span " + tile.cols,
                            "grid-row": tile.row + " / span " + tile.rows
                        }
                    }, [
                        tileBody(tile),
                        editControl(tile),
                        removeControl(tile),
                        resizeHandle(tile)
                    ]);
                }).concat(dropOutline()))
            ])
        ]);
    }
};

/**
    The company name for the dashboard's title, read from the instance's own
    global settings -- no manager round trip. A layout may override it, which
    is why this is only the default.
*/
function dashboardTitle(layout) {
    let models = f.catalog().store().models();
    let settings = (
        models.globalSettings
        ? models.globalSettings()
        : null
    );
    let company = "";

    if (layout && layout.title) {
        return layout.title;
    }
    if (settings && settings.data && settings.data.name) {
        company = settings.data.name() || "";
    }
    return (
        company
        ? company + " Dashboard"
        : "Dashboard"
    );
}

f.catalog().register("global", "dashboardKpis", {
    list: listKpis,
    register: registerKpi
});
f.catalog().register("global", "dashboardSources", {
    list: listSources,
    register: registerSource
});
f.catalog().register("global", "dashboardSchedules", {
    list: listSchedules,
    register: registerSchedule
});
f.catalog().register("global", "dashboardRefreshers", {
    list: listRefreshers,
    register: registerRefresher
});
f.catalog().register("global", "dashboardRefresh", runRefresh);
f.catalog().register("global", "dashboardRefreshStatus", function () {
    return refreshState.status;
});
f.catalog().register("global", "dashboardAsOf", getAsOf);
f.catalog().register("global", "dashboardLayouts", function () {
    return savedLayouts;
});
f.catalog().register("global", "dashboardLayoutName", function () {
    return (
        currentLayout
        ? currentLayout.name
        : null
    );
});
f.catalog().register("global", "dashboardSaveLayout", saveLayout);
f.catalog().register("global", "dashboardUseLayout", useLayout);
f.catalog().register("global", "dashboardDeleteLayout", deleteLayout);
f.catalog().register("global", "dashboardAddTile", addTile);
f.catalog().register("global", "dashboardUpdateTile", updateTile);
f.catalog().register("global", "dashboardRemoveTile", removeTile);
f.catalog().register("global", "dashboardTileChoices", tileChoices);
f.catalog().register("global", "dashboardSetAsOf", setAsOf);
f.catalog().register("global", "dashboardTitle", dashboardTitle);
f.catalog().register("global", "dashboardTargets", function () {
    return storedTargets;
});
f.catalog().register("global", "dashboardLoadTargets", loadTargets);
f.catalog().register("global", "dashboardSaveTargets", saveTargets);
f.catalog().register("components", "dashboard", dashboard);

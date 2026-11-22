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
/*jslint node*/
/**
    @module BusinessDate
*/
const {AsyncLocalStorage} = require("node:async_hooks");
const f = require("../common/core");
const store = new AsyncLocalStorage();
const seen = new WeakMap();
const businessDate = {};

/*
    How long a read of the setting is trusted. One process serves many
    instances and other processes may serve the same one, so there is no
    invalidation to get wrong: a change shows within this many
    milliseconds everywhere.
*/
const TTL = 5000;

/*
    `f.today()` and `f.now()` are synchronous and shared with the
    browser, so they cannot look anything up. They ask this hook, which
    answers from the request being served. Anything running outside a
    request (startup, timers) gets the real clock.
*/
f.businessDate = function () {
    let ctx = store.getStore();

    return (
        ctx
        ? ctx.date
        : ""
    );
};

/**
    True for a real calendar date written `yyyy-mm-dd`.

    @method isValid
    @param {String} value
    @return {Boolean}
*/
businessDate.isValid = function (value) {
    let parts;
    let d;

    if (typeof value !== "string" || !(/^\d{4}-\d{2}-\d{2}$/).test(value)) {
        return false;
    }
    parts = value.split("-");
    d = new Date(parts[0], parts[1] - 1, parts[2]);

    return (
        d.getFullYear() === Number(parts[0]) &&
        d.getMonth() === parts[1] - 1 &&
        d.getDate() === Number(parts[2])
    );
};

/*
    Read the settings row without ever waiting on a lock. An installer
    holds locks on this table inside its own transaction while it makes
    requests on another connection, so a plain read here would wait on its
    own caller forever.
*/
async function readSetting(pool) {
    let client = await pool.connect();
    let resp;

    try {
        await client.query("BEGIN");
        await client.query("SET LOCAL lock_timeout = '200ms'");
        resp = await client.query(
            "SELECT data FROM \"$settings\" WHERE name = 'globalSettings'"
        );
        await client.query("COMMIT");
    } catch (err) {
        await client.query("ROLLBACK").catch(function () {
            return;
        });
        client.release();
        return Promise.reject(err);
    }
    client.release();

    return resp;
}

/**
    The instance's business date, or an empty string. Read from the
    instance's own settings through its pool and held briefly.

    @method lookup
    @param {Object} pool The instance's connection pool
    @return {Promise}
*/
businessDate.lookup = async function (pool) {
    let hit = seen.get(pool);
    let date = "";
    let resp;
    let data;

    if (hit && Date.now() - hit.at < TTL) {
        return hit.date;
    }

    try {
        resp = await readSetting(pool);
        if (resp.rows.length) {
            data = resp.rows[0].data;
            if (typeof data === "string") {
                data = JSON.parse(data);
            }
            if (data && businessDate.isValid(data.businessDate)) {
                date = data.businessDate;
            }
        }
    } catch (ignore) {
        // No settings table yet (a manager, an instance mid-install)
        date = "";
    }
    seen.set(pool, {at: Date.now(), date});

    return date;
};

/**
    Run work with the instance's business date in force for everything
    it awaits, so `f.today()` and `f.now()` answer for that instance.

    @method run
    @param {String} date
    @param {Function} work
    @return {Promise}
*/
businessDate.run = function (date, work) {
    return store.run({date: date || ""}, work);
};

/**
    True inside a request that already has a business date context.
    Nested requests keep the date their caller started with.

    @method inContext
    @return {Boolean}
*/
businessDate.inContext = function () {
    return store.getStore() !== undefined;
};

module.exports = {BusinessDate: businessDate};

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
/*jslint node, name, unordered, for*/
const {describe, it} = require("node:test");
const assert = require("node:assert/strict");

require("../../common/date");
require("../../common/number");
const f = require("../../common/core");
const {BusinessDate} = require("../../server/business-date");
const {Settings} = require("../../server/services/settings");

const settings = new Settings();

function fakePool(data) {
    let calls = 0;

    function read(sql) {
        if (sql.indexOf("globalSettings") < 0) {
            return Promise.resolve({rows: []});
        }
        calls += 1;
        if (data && data.message) {
            return Promise.reject(data);
        }
        return Promise.resolve({rows: (
            data === undefined
            ? []
            : [{data}]
        )});
    }

    return {
        calls: () => calls,
        connect: () => Promise.resolve({query: read, release: () => undefined})
    };
}

// A client that answers the two reads the refusal makes
function fakeClient(stored, mode) {
    return {
        query: function (sql) {
            if (sql.indexOf("globalSettings") > -1) {
                return Promise.resolve({rows: [{data: stored}]});
            }
            if (mode === undefined) {
                return Promise.reject(
                    new Error("relation \"$db\" does not exist")
                );
            }
            return Promise.resolve({rows: [{mode}]});
        }
    };
}

describe("business date: server", function () {
    it("validates real calendar dates only", function () {
        assert.equal(BusinessDate.isValid("2027-06-01"), true);
        assert.equal(BusinessDate.isValid("2027-02-30"), false);
        assert.equal(BusinessDate.isValid("6/1/2027"), false);
        assert.equal(BusinessDate.isValid(""), false);
        assert.equal(BusinessDate.isValid(undefined), false);
    });

    it("answers from the request in progress only", async function () {
        let real = f.today();

        assert.equal(BusinessDate.inContext(), false);
        await BusinessDate.run("2027-06-01", async function () {
            assert.equal(BusinessDate.inContext(), true);
            await new Promise((resolve) => setTimeout(resolve, 5));
            assert.equal(f.today(), "2027-06-01");
        });
        assert.equal(f.today(), real);
    });

    it("keeps two overlapping requests apart", async function () {
        let seen = [];

        await Promise.all([
            BusinessDate.run("2027-06-01", async function () {
                await new Promise((resolve) => setTimeout(resolve, 10));
                seen.push(f.today());
            }),
            BusinessDate.run("", function () {
                seen.push(f.today());
                return Promise.resolve();
            })
        ]);
        assert.equal(seen.includes("2027-06-01"), true);
        assert.equal(seen.includes(f.today()), true);
    });

    it("reads the setting and holds it briefly", async function () {
        let pool = fakePool({businessDate: "2027-06-01"});

        assert.equal(await BusinessDate.lookup(pool), "2027-06-01");
        assert.equal(await BusinessDate.lookup(pool), "2027-06-01");
        assert.equal(pool.calls(), 1);
    });

    it("reads a settings row delivered as text", async function () {
        let pool = fakePool("{\"businessDate\":\"2027-06-01\"}");

        assert.equal(await BusinessDate.lookup(pool), "2027-06-01");
    });

    it("answers real time when unset or unreadable", async function () {
        assert.equal(await BusinessDate.lookup(fakePool({})), "");
        assert.equal(await BusinessDate.lookup(fakePool()), "");
        assert.equal(
            await BusinessDate.lookup(fakePool(new Error("no table"))),
            ""
        );
        assert.equal(
            await BusinessDate.lookup(fakePool({businessDate: "garbage"})),
            ""
        );
    });
});

describe("business date: settings refusal", function () {
    it("allows leaving it empty or unset in any mode", async function () {
        let client = fakeClient({}, "prod");

        assert.equal(
            await settings.businessDateRefusal(client, {}),
            undefined
        );
        assert.equal(
            await settings.businessDateRefusal(client, {businessDate: ""}),
            undefined
        );
    });

    it("refuses a malformed date", async function () {
        let msg = await settings.businessDateRefusal(
            fakeClient({}, "test"),
            {businessDate: "June 1"}
        );

        assert.match(msg, /yyyy-mm-dd/);
    });

    it("refuses setting it on a production instance", async function () {
        let msg = await settings.businessDateRefusal(
            fakeClient({}, "prod"),
            {businessDate: "2027-06-01"}
        );

        assert.match(msg, /test or dev/);
    });

    it("refuses when the mode cannot be read", async function () {
        let msg = await settings.businessDateRefusal(
            fakeClient({}),
            {businessDate: "2027-06-01"}
        );

        assert.match(msg, /test or dev/);
    });

    it("allows setting it on test and dev instances", async function () {
        let data = {businessDate: "2027-06-01"};

        assert.equal(
            await settings.businessDateRefusal(fakeClient({}, "test"), data),
            undefined
        );
        assert.equal(
            await settings.businessDateRefusal(fakeClient({}, "dev"), data),
            undefined
        );
    });

    it("allows resubmitting the stored value", async function () {
        let msg = await settings.businessDateRefusal(
            fakeClient({businessDate: "2027-06-01"}, "prod"),
            {businessDate: "2027-06-01"}
        );

        assert.equal(msg, undefined);
    });
});

/*
    The package store: installed packages kept in the manager's
    "$package" table so a redeploy that wipes the modules directory
    gets them back at boot.

    No database: a fake client stands in for the manager and answers
    the store's few statements from a Map.
*/
/*jslint node*/
"use strict";

const {after, before, describe, it} = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs");
const os = require("os");
const path = require("path");
const {Packages} = require("../../server/services/packages");
const {PackageStore} = require("../../server/services/package-store");

const FIXTURE = path.join(__dirname, "..", "fixtures", "modules", "fbtest");

function fakeManager() {
    let table;
    let sql = [];

    function answer(text, params) {
        let args = params || [];
        let key = args.slice(0, 2).join("@");

        sql.push(text);
        if (text.includes("to_regclass")) {
            return [{found: Boolean(table)}];
        }
        if (text.includes("CREATE TABLE")) {
            table = table || new Map();
            return [];
        }
        if (text.startsWith("INSERT")) {
            table.set(key, {
                created_by: args[4],
                data: args[5],
                name: args[0],
                sha256: args[3],
                size: args[2],
                version: args[1]
            });
            return [];
        }
        if (text.startsWith("DELETE")) {
            return (
                table.delete(key)
                ? [{name: args[0]}]
                : []
            );
        }
        if (text.startsWith("SELECT name, version")) {
            return Array.from(table.values()).map((r) => ({
                name: r.name,
                sha256: r.sha256,
                size: r.size,
                version: r.version
            }));
        }
        if (text.startsWith("SELECT data")) {
            return (
                table.has(key)
                ? [table.get(key)]
                : []
            );
        }
        return [];
    }

    return {
        query: (text, params) => Promise.resolve({
            rows: answer(text, params)
        }),
        rows: () => table,
        sql
    };
}

function read(dir, ...file) {
    return fs.readFileSync(path.join(dir, ...file), "utf8");
}

describe("package store", function () {
    let work;
    let installed;
    let packages;
    let store;
    let mgr;
    let saved;

    // A fresh, empty modules directory: what a redeploy leaves
    function wiped() {
        return fs.mkdtempSync(path.join(work, "modules-"));
    }

    before(async function () {
        work = fs.mkdtempSync(path.join(os.tmpdir(), "fb-store-test-"));
        installed = wiped();
        packages = new Packages();
        store = new PackageStore(packages);
        mgr = fakeManager();

        saved = [];
        ["1.0.0", "1.1.0"].forEach(function (version) {
            let done = packages.install(path.join(FIXTURE, version), {
                dir: installed,
                skipLibraries: true
            });

            // What npm install would have left there
            fs.mkdirSync(
                path.join(done.dir, "node_modules", "big.js"),
                {recursive: true}
            );
            fs.writeFileSync(
                path.join(done.dir, "node_modules", "big.js", "big.js"),
                "module.exports = \"big " + version + "\";\n"
            );
            saved.push(done);
        });

        await Promise.all(
            saved.map((done) => store.save(mgr, done, "fbtest_admin"))
        );
    });

    after(function () {
        fs.rmSync(work, {force: true, recursive: true});
    });

    it("keeps nothing and restores nothing before the first save",
            async function () {
        let empty = fakeManager();
        let into = wiped();

        assert.deepEqual(await store.list(empty), []);
        assert.equal(await store.remove(empty, "fbtest", "1.0.0"), false);
        assert.deepEqual(
            await store.restore(empty, into),
            {restored: [], skipped: []}
        );
        assert.equal(
            empty.sql.some((text) => text.includes("CREATE TABLE")),
            false,
            "reading never makes the table"
        );
    });

    it("makes the table on first save, external storage on data",
            function () {
        assert.ok(mgr.sql.some((text) => text.includes(
            "CREATE TABLE IF NOT EXISTS \"$package\""
        )));
        assert.ok(mgr.sql.some((text) => text.includes(
            "SET STORAGE EXTERNAL"
        )));
        assert.deepEqual(
            Array.from(mgr.rows().keys()).sort(),
            ["fbtest@1.0.0", "fbtest@1.1.0"]
        );
        assert.equal(
            mgr.rows().get("fbtest@1.0.0").created_by,
            "fbtest_admin"
        );
    });

    it("round trips: a wiped directory gets every version back, " +
            "libraries included", async function () {
        let into = wiped();
        let resp = await store.restore(mgr, into);

        assert.deepEqual(
            resp.restored.sort(),
            ["fbtest@1.0.0", "fbtest@1.1.0"]
        );
        assert.deepEqual(resp.skipped, []);

        ["1.0.0", "1.1.0"].forEach(function (version) {
            let dir = path.join(into, "fbtest", version);

            [
                "manifest.json", "package.json", "service.js", "client.js"
            ].forEach(
                (file) => assert.equal(
                    read(dir, file),
                    read(path.join(FIXTURE, version), file),
                    version + " " + file
                )
            );
            assert.equal(
                read(dir, "node_modules", "big.js", "big.js"),
                "module.exports = \"big " + version + "\";\n",
                "node_modules comes back without npm"
            );
            assert.ok(packages.resolve("fbtest", version), "and is scanned");
        });
    });

    it("leaves a version already on disk alone", async function () {
        let into = wiped();

        await store.restore(mgr, into);
        fs.writeFileSync(path.join(into, "fbtest", "1.0.0", "local.txt"), "x");

        let resp = await store.restore(mgr, into);

        assert.deepEqual(resp, {restored: [], skipped: []});
        assert.ok(
            fs.existsSync(path.join(into, "fbtest", "1.0.0", "local.txt"))
        );
    });

    it("skips one that fails its checksum and restores the rest",
            async function () {
        let into = wiped();
        let row = mgr.rows().get("fbtest@1.0.0");
        let good = row.sha256;

        row.sha256 = "0".repeat(64);
        try {
            let resp = await store.restore(mgr, into);

            assert.deepEqual(resp.skipped, ["fbtest@1.0.0"]);
            assert.deepEqual(resp.restored, ["fbtest@1.1.0"]);
            assert.equal(
                fs.existsSync(path.join(into, "fbtest", "1.0.0")),
                false
            );
        } finally {
            row.sha256 = good;
        }
    });

    it("replaces the row when a version is installed again",
            async function () {
        let dir = saved[0].dir;
        let was = mgr.rows().get("fbtest@1.0.0").sha256;

        fs.writeFileSync(path.join(dir, "extra.txt"), "forced");
        await store.save(mgr, saved[0], "someone");

        let row = mgr.rows().get("fbtest@1.0.0");

        assert.equal(mgr.rows().size, 2);
        assert.notEqual(row.sha256, was);
        assert.equal(row.created_by, "someone");

        let into = wiped();

        await store.restore(mgr, into);
        assert.equal(read(into, "fbtest", "1.0.0", "extra.txt"), "forced");
    });

    it("remove deletes the row, and it is not restored", async function () {
        assert.equal(await store.remove(mgr, "fbtest", "1.1.0"), true);
        assert.equal(await store.remove(mgr, "fbtest", "1.1.0"), false);
        assert.deepEqual(
            (await store.list(mgr)).map((r) => r.version),
            ["1.0.0"]
        );

        let into = wiped();
        let resp = await store.restore(mgr, into);

        assert.deepEqual(resp.restored, ["fbtest@1.0.0"]);
        assert.equal(
            fs.existsSync(path.join(into, "fbtest", "1.1.0")),
            false
        );
    });
});

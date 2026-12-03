/*
    A link to a record (the ones in the Tracker's emails) opened with no
    session drew the form before sign-in, with no catalog data loaded:
    "store(...).data is not a function" and a grey page (John, Dec 2026).
    m.route mounts on the address bar's hash when it matches a route, so
    the signed-out start has to put sign-in there first. The link itself
    is kept in `hash` and followed once signed in.
*/
/*jslint node*/
"use strict";

const {describe, it} = require("node:test");
const assert = require("node:assert/strict");
const fsp = require("fs/promises");
const path = require("path");

const ROOT = path.resolve(__dirname, "..", "..");
const RESET = "window.location.hash = \"#!/sign-in\";";
const MOUNT = "m.route(document.body, \"/sign-in\", routes);";

async function readMain() {
    return fsp.readFile(path.join(ROOT, "client", "main.js"), "utf8");
}

describe("opening a link while signed out", function () {
    it("lands on sign-in before the router mounts", async function () {
        let main = await readMain();

        assert.ok(main.includes(RESET), "sign-in is put in the address bar");
        assert.ok(main.includes(MOUNT), "the signed-out mount is there");
        assert.ok(
            main.indexOf(RESET) < main.indexOf(MOUNT),
            "and it is done before mounting"
        );
    });

    it("still remembers the link to follow after sign-in", async function () {
        let main = await readMain();
        let captured = main.indexOf("let hash = window.location.hash.slice(");

        assert.ok(captured > -1 && captured < main.indexOf(RESET));
        assert.match(main, /m\.route\.set\(hash\);/);
    });

    it("waits for the app to be built before following it", async function () {
        let main = await readMain();

        assert.match(main, /return Promise\.all\(fetchRequests\)\.then\(/);
        assert.match(main, /await initApp\(\);/);
    });
});

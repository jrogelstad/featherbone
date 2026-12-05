/*
    The package store, end to end: a package installed through the
    platform console is kept in the manager, and a node restarted on a
    wiped modules directory -- what a NodeChef redeploy leaves -- puts
    it back before serving.

    Runs its own node on an empty modules directory, so the fbtest
    fixture the suite deploys at 1.0.0 is served only if it came back
    from the store: the database holds no code for it.
*/
/*jslint node*/
"use strict";

const {after, before, describe, it} = require("node:test");
const assert = require("node:assert/strict");
const AdmZip = require("adm-zip");
const fs = require("fs");
const os = require("os");
const path = require("path");
const {spawn} = require("child_process");
const db = require("../harness/db");
const settings = require("../harness/env");
const {Session} = require("../harness/http");
const {flags} = require("../harness/authority");

const PORT = settings.port + 6;
const ROOT = "http://127.0.0.1:" + PORT;
const PLATFORM = "fbt_store_platform";
const FIXTURE = path.join(settings.modulesDir, "fbtest", "1.0.0");

let work;
let modulesDir;
let node;

function dropStore() {
    return db.withClient(
        settings.managerDb,
        (client) => client.query("DROP TABLE IF EXISTS \"$package\"")
    );
}

async function startNode() {
    let logFile = path.join(settings.artifacts, "server-node-store.log");
    let started = Date.now();

    node = spawn(process.execPath, ["server.js"], {
        cwd: settings.root,
        env: Object.assign({}, process.env, {
            PORT: String(PORT),
            clientPort: String(PORT),
            logSilent: "true",
            managerDatabase: settings.managerDb,
            modulesDir,
            packageStore: "true",
            twoFactorAuth: "false"
        }),
        stdio: [
            "ignore",
            fs.openSync(logFile, "a"),
            fs.openSync(logFile, "a")
        ]
    });

    while (Date.now() - started < 60000) {
        if (node.exitCode !== null) {
            throw new Error("store node exited; see " + logFile);
        }
        try {
            let resp = await fetch(
                ROOT + "/" + settings.testDb + "/",
                {redirect: "manual"}
            );
            if (resp.status < 500) {
                return;
            }
        } catch (ignore) {}
        await new Promise((r) => setTimeout(r, 250));
    }
    throw new Error("store node did not start; see " + logFile);
}

function stopNode() {
    if (!node || node.exitCode !== null) {
        return Promise.resolve();
    }
    let done = new Promise((resolve) => node.once("exit", resolve));

    node.kill("SIGTERM");
    return done;
}

async function version() {
    let session = new Session(ROOT + "/" + settings.testDb);
    let signed = await session.signIn();

    assert.equal(signed.status, 200, JSON.stringify(signed.body));
    return session.raw("POST", "/fbtest/version", {});
}

describe("package store: packages survive a wiped modules directory",
        function () {
    before(async function () {
        work = fs.mkdtempSync(path.join(os.tmpdir(), "fbt-store-"));
        modulesDir = path.join(work, "modules");
        fs.mkdirSync(modulesDir);
        fs.mkdirSync(settings.artifacts, {recursive: true});
        await dropStore();
        await db.ensureIdentity(PLATFORM, settings.password);
        await flags(PLATFORM, {isOrgAdmin: true, isPlatformAdmin: true});
        await startNode();
    });

    after(async function () {
        await stopNode();
        await dropStore();
        await flags(PLATFORM, {});
        fs.rmSync(work, {force: true, recursive: true});
    });

    it("serves nothing for fbtest from an empty modules directory",
            async function () {
        let resp = await version();

        assert.notEqual(resp.status, 200, JSON.stringify(resp.body));
    });

    it("keeps a package installed from the console in the manager",
            async function () {
        let zipFile = path.join(work, "fbtest-1.0.0.zip");
        let zip = new AdmZip();
        let session = new Session(ROOT);
        let signed = await session.signIn(
            PLATFORM,
            settings.password,
            "FBTest"
        );

        assert.equal(signed.status, 200, JSON.stringify(signed.body));
        zip.addLocalFolder(FIXTURE);
        zip.writeZip(zipFile);

        let done = await session.upload(
            "/platform/packages/install",
            "package",
            zipFile
        );

        assert.equal(done.name, "fbtest");
        assert.equal(done.stored, true);

        let rows = await db.withClient(
            settings.managerDb,
            (client) => client.query(
                "SELECT name, version, size, created_by FROM \"$package\""
            )
        );

        assert.equal(rows.rows.length, 1);
        assert.equal(rows.rows[0].name, "fbtest");
        assert.equal(rows.rows[0].version, "1.0.0");
        assert.ok(rows.rows[0].size > 0);
        assert.equal(rows.rows[0].created_by, PLATFORM);
    });

    it("restores it on restart after the directory is wiped",
            async function () {
        await stopNode();
        fs.rmSync(modulesDir, {force: true, recursive: true});
        fs.mkdirSync(modulesDir);
        await startNode();

        let resp = await version();

        assert.equal(resp.status, 200, JSON.stringify(resp.body));
        assert.equal(resp.body.version, "1.0.0");
        assert.equal(resp.body.source, "disk");
        assert.ok(fs.existsSync(
            path.join(modulesDir, "fbtest", "1.0.0", "manifest.json")
        ));
    });

    it("a refused removal keeps the stored copy", async function () {
        let session = new Session(ROOT);

        await session.signIn(PLATFORM, settings.password, "FBTest");

        // Deployed to the suite's instances, so removal is refused
        let refused = await session.raw(
            "POST",
            "/platform/packages/remove",
            {name: "fbtest", version: "1.0.0"}
        );
        let rows = await db.withClient(
            settings.managerDb,
            (client) => client.query("SELECT 1 FROM \"$package\"")
        );

        assert.ok(refused.status >= 400);
        assert.equal(rows.rows.length, 1, "a refused removal keeps it");
    });
});

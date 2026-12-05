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
/*jslint node unordered*/
/*
    Durable copy of installed packages, in the manager's "$package"
    table, for hosts whose disk is wiped on redeploy. The archive is the
    installed version directory, node_modules included, so restore needs
    no npm registry. Write access to this table is code execution at
    next boot: keep it a `$` table with no feather and no route.
*/
(function (exports) {
    "use strict";

    const child = require("child_process");
    const crypto = require("crypto");
    const fs = require("fs");
    const os = require("os");
    const path = require("path");

    const LOCK = "hashtext('featherbone.package')";

    function sha256(data) {
        return crypto.createHash("sha256").update(data).digest("hex");
    }

    function scratch() {
        return fs.mkdtempSync(path.join(os.tmpdir(), "fb-store-"));
    }

    /**
        @class PackageStore
        @constructor
        @namespace Services
        @param {Object} packages The Packages registry restores go into
    */
    exports.PackageStore = function (packages) {
        let that = {};

        async function exists(client) {
            let resp = await client.query(
                "SELECT to_regclass('\"$package\"') IS NOT NULL AS found"
            );

            return resp.rows[0].found;
        }

        // Made on first save; serialized as "$claim" is
        async function ensureTable(client) {
            if (await exists(client)) {
                return;
            }
            await client.query("SELECT pg_advisory_lock(" + LOCK + ")");
            try {
                await client.query(
                    "CREATE TABLE IF NOT EXISTS \"$package\" (" +
                    "  name text," +
                    "  version text," +
                    "  size integer NOT NULL," +
                    "  sha256 text NOT NULL," +
                    "  created timestamp with time zone NOT NULL " +
                    "    DEFAULT now()," +
                    "  created_by text," +
                    "  data bytea NOT NULL," +
                    "  PRIMARY KEY (name, version)" +
                    ")"
                );
                await client.query(
                    "ALTER TABLE \"$package\" " +
                    "ALTER COLUMN data SET STORAGE EXTERNAL"
                );
            } finally {
                await client.query(
                    "SELECT pg_advisory_unlock(" + LOCK + ")"
                );
            }
        }

        /**
            Tar and gzip an installed version directory.

            @method pack
            @param {String} dir
            @return {Buffer}
        */
        that.pack = function (dir) {
            let work = scratch();
            let file = path.join(work, "package.tgz");

            try {
                child.execFileSync("tar", ["-czf", file, "-C", dir, "."]);
                return fs.readFileSync(file);
            } finally {
                fs.rmSync(work, {force: true, recursive: true});
            }
        };

        /**
            Keep an installed package; replaces the same version.

            @method save
            @param {Object} client Manager client
            @param {Object} pkg {name, version, dir}
            @param {String} [user]
            @return {Promise} {name, version, size, sha256}
        */
        that.save = async function (client, pkg, user) {
            let data = that.pack(pkg.dir);
            let sum = sha256(data);

            await ensureTable(client);
            await client.query(
                "INSERT INTO \"$package\" " +
                "(name, version, size, sha256, created_by, data) " +
                "VALUES ($1, $2, $3, $4, $5, $6) " +
                "ON CONFLICT (name, version) DO UPDATE SET " +
                "size = EXCLUDED.size, sha256 = EXCLUDED.sha256, " +
                "created = now(), created_by = EXCLUDED.created_by, " +
                "data = EXCLUDED.data",
                [pkg.name, pkg.version, data.length, sum, user || null, data]
            );

            return {
                name: pkg.name,
                sha256: sum,
                size: data.length,
                version: pkg.version
            };
        };

        /**
            @method remove
            @param {Object} client Manager client
            @param {String} name
            @param {String} version
            @return {Promise} Boolean, whether a row went
        */
        that.remove = async function (client, name, version) {
            if (!await exists(client)) {
                return false;
            }

            let resp = await client.query(
                "DELETE FROM \"$package\" WHERE name = $1 AND version = $2 " +
                "RETURNING name",
                [name, version]
            );

            return resp.rows.length > 0;
        };

        /**
            What is kept, without the bytes.

            @method list
            @param {Object} client Manager client
            @return {Promise} [{name, version, size, sha256}]
        */
        that.list = async function (client) {
            if (!await exists(client)) {
                return [];
            }

            let resp = await client.query(
                "SELECT name, version, size, sha256 FROM \"$package\" " +
                "ORDER BY name, version"
            );

            return resp.rows;
        };

        // True restored, false skipped, undefined gone meanwhile
        async function restoreOne(client, dir, row) {
            let key = row.name + "@" + row.version;
            let resp = await client.query(
                "SELECT data, sha256 FROM \"$package\" " +
                "WHERE name = $1 AND version = $2",
                [row.name, row.version]
            );
            let one = resp.rows[0];
            let work;
            let file;

            if (!one) {
                return undefined;
            }
            if (sha256(one.data) !== one.sha256) {
                console.error(
                    "Package store: " + key +
                    " fails its checksum; not restored"
                );
                return false;
            }

            work = scratch();
            file = path.join(work, "package.tgz");
            try {
                fs.writeFileSync(file, one.data);
                packages.install(file, {
                    dir,
                    force: true,
                    skipLibraries: true
                });
                return true;
            } catch (err) {
                console.error(
                    "Package store: " + key + " not restored: " +
                    err.message
                );
                return false;
            } finally {
                fs.rmSync(work, {force: true, recursive: true});
            }
        }

        /**
            Put back every kept package missing from the modules
            directory. Libraries come from the archive, never npm. A bad
            checksum or a failed unpack is logged and skipped.

            @method restore
            @param {Object} client Manager client
            @param {String} dir Modules directory
            @return {Promise} {restored: [], skipped: []} of "name@version"
        */
        that.restore = async function (client, dir) {
            let restored = [];
            let skipped = [];
            let kept = await that.list(client);
            let n = 0;

            while (n < kept.length) {
                let row = kept[n];
                let key = row.name + "@" + row.version;
                let done;

                n += 1;
                if (!fs.existsSync(
                    path.join(dir, row.name, row.version, "manifest.json")
                )) {
                    done = await restoreOne(client, dir, row);
                    if (done) {
                        restored.push(key);
                    } else if (done === false) {
                        skipped.push(key);
                    }
                }
            }

            if (restored.length) {
                console.log("Package store restored " + restored.join(", "));
            }
            packages.scan(dir);

            return {restored, skipped};
        };

        return that;
    };

}(exports));

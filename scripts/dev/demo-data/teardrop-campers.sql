-- @featherbone-dev-script v1
-- @name      Teardrop Campers demo data (Cascadia Camper Company)
-- @target    instance
-- @destructive
-- @requires-cleared
-- @rows      573456
-- @anchor    2027-06-01
--
-- Loads a full year of trading history plus the current open order book for the
-- Road Runner Campers / Teardrop Campers demo, built from the ddom demo dataset
-- ("Teardrop Campers"). Generated 2026-10-28.
--
-- DEVELOPER USE ONLY. Run it only on a database that has just been emptied with
-- scripts/dev/clear-instance-data.sql. It refuses to run otherwise.
--
--   npm run dev:load -- --clear --script scripts/dev/demo-data/teardrop-campers.sql --db demo
--
-- FILES
--   This file holds the header, the guards and the transaction; the data is in the
--   parts under teardrop-campers/, which it includes in order with \ir (psql reads
--   them relative to this file). Run this file, never a part.
--
-- BOM_REV (2026-11-14)
--   Operations number by tens (10, 20, 30), on products and work orders alike, and an
--   operation's number ends in its sequence (W-00001-1#10). Product operations and
--   bill of material lines load in sequence order. Products with a revision or a
--   drawing start their revision history with it. The closing checks hold all three.
--   Step 2: bill of material lines belong to a revision of a BillOfMaterial, one per
--   product that has lines, named after it; the product points at it and the revision
--   is Active from 1970-01-01 to 2100-12-31.
--   The three campers and their sub-assemblies share 11 standard operations (08).
--
-- ROUTINGS (2026-11-21)
--   SupplyChain 2.2.63 retired ProductOperation and BillOfMaterialItem.operation: operations
--   are records of a RoutingRevision under a Routing, and a line carries a lineKey that an
--   operation names in its materials. This script follows it. Each of the seven products that
--   has operations gets a routing named after it, with one Active revision from 1970-01-01 to
--   2100-12-31 naming its bill of material; the 31 operations hang off that revision; work
--   orders (04) and the standard operations (08) reach them through the product's routing.
--   No teardrop material is tied to an operation, so every operation's materials list is
--   empty, as it was when the line's operation number was 0. Needs SupplyChain 2.2.63 or
--   later: on 2.2.58 the guard stops at the missing routing tables.
--
-- CONFIGURATOR SUPPORT (2026-11-21)
--   What the Road Runner Campers configure-to-order catalogue needs from the item
--   master (10): 91 purchased parts (3-*) that its options and characteristics
--   consume, 44 accessory items (5-*) that its accessories sell, two suppliers
--   (Dometic Outdoor, Overland Gear Supply), three categories and the AC item
--   group. Each new item has an item-site row, an inventory record at zero on
--   hand, a primary supplier and a supplier price; none is stocked and none is on
--   a bill of material, so the history, the inventory position and the books are
--   as they were. The three campers' descriptions gain their configurator model
--   code -- SPARTAN, QUINALT, RIALTO -- at the front, and the copies the sales
--   history keeps change with them. Part 10 and the workbook the Configurator
--   module imports (data/Teardrop Configurator.xlsx in the configurator
--   repository) are written from one catalogue by tools/build-teardrop-demo.mjs
--   there; edit the catalogue and build again rather than editing either by hand.
--
-- WHULGE SERIES (2026-11-23)
--   The company is Cascadia Camper Company now, and the rugged Whulge line --
--   Salish, Chinook and Kitsap -- joins the teardrops in part 12. It is a new
--   series: master data only, with no sales, work orders, purchases, inventory
--   movement or journals, so every figure the first eleven parts produce is
--   unchanged. Part 12 is written by hand, not generated, because 01 carries
--   explicit primary keys and cannot take additions; it looks everything up by
--   code and assigns no _pk, as part 10 does. The teardrops keep their 1-RR-*
--   numbers and their "Roadrunner" descriptions; renumbering and renaming them
--   would have to carry the whole history with it and is a separate job.
--   The configurator holds two series now: CCT for the teardrops and CCW for
--   the Whulge line. Part 10 carries both, including the Whulge finishes, wrap
--   colours (storm grey, charcoal, camouflage) and price rows, so part 12 runs
--   after it and consumes what it creates. Part 13 adds each Whulge camper's 3D
--   model as its drawing, the way 07 does for the teardrops.
--
-- ACCOUNTING (2026-11-14)
--   Eighteen months of month-end closes, as the Accounting module writes them (09):
--   the go-live journal for the opening count, then inventory, price variance and work
--   order journals for every month, posted to the GL through April 2027 with the
--   month's invoices and receipts sent; May's are created and wait to be posted.
--   Purchase lines are priced per stock unit (they carried pack prices) and receipts
--   get their amounts, with prices drifting on plywood, aluminum, steel, suspensions,
--   wheels and LED lights, so there is a price variance. Grace Okafor (009) is the
--   controller.
--
-- WHAT IT LOADS
--   master data   86 items (13 manufactured, 72 purchased, 1 service), bills of
--                 material, routings, 8 suppliers, 9 customers, 8 employees, one
--                 site (WH1), units, categories, terms, ship methods, currencies,
--                 sales regions (the four US census regions, all states), and drawing
--                 links on the five drawn products (copied down to their work orders). The
--                 Rialto has aluminum wheels only: its steel wheel line, and the steel wheel
--                 on every Rialto work order, were removed after loading, with the issues,
--                 allocations and costs that followed (3-WHEEL-STEEL on hand is 349 higher
--                 than the ddom position as a result).
--                 The Rialto also carries a Thule roof rack (roof spar x2, fixed-feet mounts x4;
--                 two purchased parts with no stock or supplier), and the three campers have 3D
--                 models, with their engineering bills, as their drawing links (copied down to
--                 their work orders). The models load only where CAD models are deployed.
--                 The rack parts come from eTrailer (Thule) with prices, so a Rialto order's shortage converts to a purchase.
--                 Dashboard: open orders are dated on or before the anchor (the 81 that were dated after it moved
--                 into the four weeks before), the open purchase book keeps its two oldest weekly runs overdue
--                 (29 of 237 lines, $57K of $355K; 09 prices them per stock unit) and the rest due 6/4 to 6/25, and the Trim category has a name.
--                 The company logo (Road Runner Campers badge) is stored in "$file" and named by globalSettings.logo.
--   history       2025-11-20 .. 2027-05-30 in ddom's dates, all closed:
--                   955 sales orders / 1,686 lines, each shipped and invoiced
--                   7,207 work orders / 94,838 requirements, all received
--                   532 purchase orders / 5,114 lines, all received
--                   108,912 inventory transactions with running balances
--   open book     as at 2027-06-01 in ddom's dates ("today" for the data set):
--                   186 sales orders / 302 lines, due to 2027-10-07
--                   33 purchase orders due 2027-04-30 .. 2027-06-04
--                   312 work orders / 4,092 requirements, all released and the traveler
--                   printed: 161 Active, 151 In Process, with 343 operation completions
--                   posted (oldest frames, bodies and cabinets furthest along; the 72
--                   campers wait at their first operation; the 72 rear hatches have no
--                   routing). Dispatch by operation: Cut 13, Cut Sides 4, Cut ends 8,
--                   Weld 12, Assemble 79, Varnish 52, Attach to frame 72
--                   2,136 allocations
--   inventory     80 inventory records; on-hand equals the ddom demo's
--                 Inventories.xlsx position exactly for 67 of the 68 stocked items (the
--                 steel wheel, above, is the exception).
--
-- WORK ORDER STRUCTURE
-- Built the way make/do-explode-work-order.js builds it, not copied from ddom's
-- own order list (which carries kit orders that the explosion would never make):
--   * A kit or phantom (item type K or P) is spliced out of the parent's bill of
--     material and replaced, in place and recursively, by its own components with
--     quantityPer multiplied through. No kit is ever a requirement or an order.
--   * A requirement whose item has an inventory record and planning policy "M" is
--     made to order: it gets a child work order, numbered in one flat counter
--     across the group (W-nnnnn-1 for the parent, -2, -3 ... for the rest), with a
--     firm allocation from the child order to the parent requirement. An order
--     that spawns no child keeps its plain number.
--   * required = (quantityPer * planned + fixedQuantity) * ratio, rounded up for a
--     non-fractional item.
--   * A manufactured item whose policy is not "M" is replenished to stock instead:
--     2-GALLEY-ASSY is the one such item here and gets its own weekly lot orders
--     with no sales order link.
--   * Operations are scheduled forward from the order's start date, which is what
--     the Timeline tab draws. Each operation's lead time is its run time (by run
--     unit) plus setup, queue, wait and move, plus (service lead time + 1) days;
--     planned start and end chain operation to operation from UTC midnight of the
--     start date. Start to due is the larger of the item's lead time and what the
--     schedule needs, and operationEndDate is where the schedule actually lands.
--     An item with no routing gets no operations and so no timeline, which is how
--     the master data stands: 2-REAR-HATCH-ASSY is the one such item here.
--   * Open demand is allocated as plan/do-create-allocations.js allocates it,
--     inventory first then open purchase order lines, skipping any item whose
--     planning policy is "R".
--
-- DATES, AND THE FIVE MONTHS THAT ARE NOT ddom'S
-- The as-of date is 2027-06-01 and the books hold 17 complete months behind
-- it, 2026-01 to 2027-05, so a dashboard has a whole prior calendar year
-- (2026) to compare against and five months of the current one.
--
-- ddom's own demand covers 2026-02 .. 2027-01 and sits here unshifted, which is
-- what keeps the seasons right: this is a camper maker, and demand peaks in June
-- and bottoms out from November to January. Five months are not ddom's and had to
-- be built:
--
--   2026-01   ddom has no January at all
--   2027-01   ddom's data runs out on the 29th, so its January is a part month;
--             topped up to the level the surrounding winter months show
--   2027-02 .. 2027-05   past the end of ddom's history
--
-- Each is modelled on the same calendar month a year earlier -- its orders
-- resampled in their own day-of-month pattern, same products, same quantities --
-- at about 8% above it, so the seasonal curve holds and year-on-year
-- reads as steady growth rather than noise. The resampling is seeded, so the same
-- file always produces the same months. The forward order book thins with
-- distance, from about 85% of a month booked at 2027-06 down to
-- 12% at 2027-10, the way an order book actually fills.
--
-- ON-TIME DELIVERY. Not every order ships on its promise date. The order keeps
-- its promise date; the shipment and invoice carry the actual date, one to
-- about a week of business days late. A month's late share rises with its
-- volume (2% in the slowest month to 10% in the busiest), and
-- is set so shipments on time, 2027-01 .. 2027-05, come to 93%.
-- 64 of 955 historical shipments are late. Seeded and fixed per month.
-- Purchase receipts work the same way: the PO keeps its planned and confirmed
-- delivery, the receipt lands one to about two weeks of business days after it on
-- some (23% at the busiest), 85% on time for 2027-01 .. 2027-05;
-- 70 of 532 historical receipts are late, always before the stock is needed.
-- Work orders follow the shipments: behind each late shipment one order in the
-- group (the top or a component) finishes late and every order above it slips by
-- the same days; a few more are late but caught up in slack. Work orders finished
-- on time, 2027-01 .. 2027-05: 92%. 552 of 7,207 are late.
--
-- ANCHOR. The dates above are what the file carries. To move the whole data set
-- without regenerating it, set an anchor and every date and timestamp shifts
-- together -- history, open book, operation schedules, inventory:
--
--   PGOPTIONS="-c featherbone.load_anchor=2028-06-01" psql -d demo -f <this file>
--   npm run dev:load -- --anchor 2028-06-01 --script ... --db demo
--
-- Shift by whole years to keep the seasons where they are. A shift that is not a
-- whole number of weeks also moves the weekly batching off its weekday, and says
-- so when it loads. The opening balance on 2025-11-20 is sized so that no item
-- ever goes negative and the closing position matches ddom's Inventories.xlsx
-- exactly.
--
-- Also synthesised, because ddom's demand history does not record it: which
-- customer bought each order, and the purchase orders that supplied the
-- components. ddom's delivery dates, quantities, items, bills of material and
-- closing inventory are its own.

\set ON_ERROR_STOP on
BEGIN;
SET LOCAL lock_timeout = '10s';

DO $guard$
DECLARE v_kind text; v_n bigint; v_c bigint; v_missing text; v_t text; v_first text;
BEGIN
    IF to_regclass('public."$db"') IS NULL THEN
        RAISE EXCEPTION 'Not a Featherbone database ("$db" missing).';
    END IF;
    SELECT kind INTO v_kind FROM public."$db" LIMIT 1;
    IF v_kind IS DISTINCT FROM 'instance' THEN
        RAISE EXCEPTION 'Database % is kind "%", not "instance".', current_database(), coalesce(v_kind,'(none)');
    END IF;
    SELECT string_agg(x, ', ') INTO v_missing FROM (
        SELECT x FROM unnest(ARRAY['Product','SalesOrder','WorkOrder','PurchaseOrder','Inventory','Customer','Supplier']) x
        WHERE NOT EXISTS (SELECT 1 FROM public.feather f WHERE f.name = x AND NOT f.is_deleted)) z;
    IF v_missing IS NOT NULL THEN
        RAISE EXCEPTION 'SupplyChain is not deployed here - missing feather(s): %. Deploy the package first.', v_missing;
    END IF;
    v_n := 0;
    FOREACH v_t IN ARRAY ARRAY['address', 'item_unit', 'item_unit_conversion', 'item_group', 'kind', 'item_category', 'customer_category', 'sales_region', 'sales_region_state', 'terms', 'ship_method', 'labor_resource', 'machine_resource', 'site', 'contact', 'employee', 'product', 'service', 'bill_of_material', 'bill_of_material_revision', 'bill_of_material_revision_item', 'routing', 'routing_revision', 'routing_revision_operation', 'item_site', 'item_supplier', 'item_supplier_price', 'item_conversion', 'proposed_cost', 'supplier', 'customer', 'sales_order', 'sales_order_line', 'sales_order_shipment', 'sales_order_shipment_line', 'shipment_invoice', 'invoice_line', 'sales_history', 'work_order', 'work_order_requirement', 'work_order_operation', 'work_order_receipt', 'purchase_order', 'purchase_order_line', 'purchase_order_receipt', 'purchase_order_receipt_line', 'inventory_adjustment', 'inventory_transaction', 'inventory', 'allocation'] LOOP
        EXECUTE format('SELECT count(*) FROM ONLY %I', v_t) INTO v_c;
        IF v_c > 0 THEN
            v_n := v_n + v_c;
            v_first := coalesce(v_first || ', ', '') || v_t || ' (' || v_c || ')';
        END IF;
    END LOOP;
    -- tables of modules that may not be deployed
    FOREACH v_t IN ARRAY ARRAY['standard_operation', 'target_system', 'accounting_entity', 'account_map', 'journal', 'journal_line', 'outbound_document'] LOOP
        IF to_regclass('public.' || v_t) IS NOT NULL THEN
            EXECUTE format('SELECT count(*) FROM %I', v_t) INTO v_c;
            IF v_c > 0 THEN
                v_n := v_n + v_c;
                v_first := coalesce(v_first || ', ', '') || v_t || ' (' || v_c || ')';
            END IF;
        END IF;
    END LOOP;
    IF v_n > 0 THEN
        RAISE EXCEPTION 'This database still holds % application record(s) in: %. Empty it with scripts/dev/clear-instance-data.sql first (a partial clear leaves duplicates).', v_n, v_first;
    END IF;
END
$guard$;

CREATE TEMP TABLE _fbbase(b bigint, shift integer) ON COMMIT DROP;
INSERT INTO _fbbase(b, shift)
SELECT nextval('object__pk_seq'),
       (coalesce(
            nullif(current_setting('featherbone.load_anchor', true), ''),
            '2027-06-01'
        )::date - DATE '2027-06-01');
SELECT setval('object__pk_seq', (SELECT b FROM _fbbase) + 271111);

DO $anchor$
DECLARE v_shift integer;
BEGIN
    SELECT shift INTO v_shift FROM _fbbase;
    RAISE NOTICE 'Loading with "today" at % (ddom''s own dates shifted by % days).',
        DATE '2027-06-01' + v_shift, v_shift;
    IF v_shift % 7 <> 0 THEN
        RAISE NOTICE 'That is not a whole number of weeks, so the weekly batching no longer falls on the same weekday.';
    END IF;
END
$anchor$;

-- The business date. The demo's "today" is the anchor, so the instance is told so:
-- new documents, default dates, revision pickers and the dashboard's as-of all use it
-- instead of the real date (docs/business-date-plan.md). It is written straight to the
-- settings row, which is why a demo in production mode can have one although the
-- settings screen refuses to set it there. Restart the server after a load: it caches
-- settings for the form, though the date itself is read from the row every few seconds.
DO $businessdate$
DECLARE v_date text;
BEGIN
    SELECT to_char(DATE '2027-06-01' + shift, 'YYYY-MM-DD') INTO v_date FROM _fbbase;
    UPDATE "$settings"
       SET data = (coalesce(data::jsonb, '{}'::jsonb)
                   || jsonb_build_object('businessDate', v_date))::json,
           updated = now()
     WHERE name = 'globalSettings';
    IF FOUND THEN
        RAISE NOTICE 'Business date set to %.', v_date;
    ELSE
        RAISE NOTICE 'No globalSettings row here, so no business date was set.';
    END IF;
END
$businessdate$;

\ir teardrop-campers/01-master-data.sql
\ir teardrop-campers/02-sales.sql
\ir teardrop-campers/03-work-order-requirements.sql
\ir teardrop-campers/04-production.sql
\ir teardrop-campers/05-purchasing.sql
\ir teardrop-campers/06-inventory.sql
\ir teardrop-campers/07-finishing.sql
\ir teardrop-campers/08-standard-operations.sql
\ir teardrop-campers/09-accounting.sql
\ir teardrop-campers/10-configurator-support.sql
\ir teardrop-campers/12-whulge-series.sql
\ir teardrop-campers/13-whulge-cad.sql
COMMIT;

ANALYZE;

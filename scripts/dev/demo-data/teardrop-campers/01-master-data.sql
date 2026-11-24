-- Part of teardrop-campers.sql, which runs it inside its transaction. Not runnable alone.

CREATE TEMP TABLE s_address (rpk bigint, created timestamptz, "type" text, name text, street text, unit text, city text, state text, postal_code text, country text, phone text) ON COMMIT DROP;
COPY s_address (rpk, created, "type", name, street, unit, city, state, postal_code, country, phone) FROM stdin;
1	2026-01-01T08:00:00	W	Roadrunner Camping Company	500 Freeman Ave		Chesapeake	VA	23324	United States	555-555-1234
490	2026-01-01T08:00:00	W	Amazon	410 Terry Ave N		Seattle	WA	98109	United States	
493	2026-01-01T08:00:00	W	eTrailer dot com	1507 E Hwy 50		Wentzville	MO	63385	United States	
496	2026-01-01T08:00:00	W	Harbor	3491 Mission Oaks Blvd		Camarillo	CA	93012	United States	
499	2026-01-01T08:00:00	W	Home Depot	2455 Paces Ferry Rd		Atlanta	GA	30339	United States	
502	2026-01-01T08:00:00	W	Ironman America	1 Ironman Way		Charlotte	NC	28202	United States	
505	2026-01-01T08:00:00	W	Metals Depot	4200 Metals Dr		Winder	GA	30680	United States	
508	2026-01-01T08:00:00	W	Tidewater Coatings	805 Live Oak Dr		Chesapeake	VA	23320	United States	
511	2026-01-01T08:00:00	W	Teardrop trailer parts dot com	100 Teardrop Ln		Elkhart	IN	46514	United States	
745	2026-01-01T08:00:00	W	Micro RV	30265 Three Notch Rd		Charlotte Hall	MD	20622	United States	
748	2026-01-01T08:00:00	W	Mesa Trail RV	1140 W Mesa Ave		Mesa	AZ	85201	United States	
751	2026-01-01T08:00:00	W	Lakeshore Campers	88 Lakeshore Dr		Traverse City	MI	49684	United States	
754	2026-01-01T08:00:00	W	High Desert RV Sales	4501 Desert Hills Rd		Bend	OR	97701	United States	
757	2026-01-01T08:00:00	W	Blue Ridge Outfitters	2200 Parkway Blvd		Asheville	NC	28801	United States	
760	2026-01-01T08:00:00	W	Pinecrest RV Center	700 Pinecrest Ave		Flagstaff	AZ	86001	United States	
763	2026-01-01T08:00:00	W	Online direct	500 Freeman Ave		Chesapeake	VA	23324	United States	
766	2026-01-01T08:00:00	W	Avery Taylor	177 Cherry Tree Lane		Danville	PA	19335	United States	
769	2026-01-01T08:00:00	W	John Doe	177 Cherry Tree Lane		Danville	PA	19335	United States	
\.
INSERT INTO address (_pk, id, created, created_by, updated, updated_by, is_deleted, "type", name, street, unit, city, state, postal_code, country, phone)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, s."type", s.name, s.street, s.unit, s.city, s.state, s.postal_code, s.country, s.phone FROM s_address s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_honorific (rpk bigint, created timestamptz, title text) ON COMMIT DROP;
COPY s_honorific (rpk, created, title) FROM stdin;
2	2026-01-01T08:00:00	Mr.
3	2026-01-01T08:00:00	Mrs.
4	2026-01-01T08:00:00	Ms.
5	2026-01-01T08:00:00	Miss
\.
INSERT INTO honorific (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, title)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.title FROM s_honorific s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY honorific k WHERE k.title IS NOT DISTINCT FROM s.title);

CREATE TEMP TABLE s_country (rpk bigint, created timestamptz, code text, name text) ON COMMIT DROP;
COPY s_country (rpk, created, code, name) FROM stdin;
6	2026-01-01T08:00:00	US	United States
7	2026-01-01T08:00:00	CA	Canada
8	2026-01-01T08:00:00	MX	Mexico
\.
INSERT INTO country (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, name)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.name FROM s_country s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY country k WHERE k.code IS NOT DISTINCT FROM s.code);

CREATE TEMP TABLE s_state (rpk bigint, created timestamptz, code text, name text) ON COMMIT DROP;
COPY s_state (rpk, created, code, name) FROM stdin;
9	2026-01-01T08:00:00	PA	Pennsylvania
10	2026-01-01T08:00:00	NY	New York
11	2026-01-01T08:00:00	NJ	New Jersey
12	2026-01-01T08:00:00	DE	Delaware
13	2026-01-01T08:00:00	MD	Maryland
14	2026-01-01T08:00:00	NC	North Carolina
15	2026-01-01T08:00:00	SC	South Carolina
16	2026-01-01T08:00:00	GA	Georgia
17	2026-01-01T08:00:00	MA	Massachusetts
18	2026-01-01T08:00:00	NH	New Hampshire
19	2026-01-01T08:00:00	CT	Conneticut
20	2026-01-01T08:00:00	VA	Virginia
21	2026-01-01T08:00:00	RI	Rhode Island
22	2026-01-01T08:00:00	WA	Washington
23	2026-01-01T08:00:00	FL	Florida
24	2026-01-01T08:00:00	OR	Oregon
25	2026-01-01T08:00:00	CA	California
26	2026-01-01T08:00:00	NV	Nevada
27	2026-01-01T08:00:00	AZ	Arizona
28	2026-01-01T08:00:00	ID	Idaho
29	2026-01-01T08:00:00	NM	Nebraska
30	2026-01-01T08:00:00	AR	Arkansas
31	2026-01-01T08:00:00	AL	Alabama
32	2026-01-01T08:00:00	TX	Texas
33	2026-01-01T08:00:00	OK	Oklahoma
34	2026-01-01T08:00:00	MI	Michigan
35	2026-01-01T08:00:00	IN	Indiana
36	2026-01-01T08:00:00	IA	Iowa
37	2026-01-01T08:00:00	NE	Nebraska
38	2026-01-01T08:00:00	HI	Hawaii
39	2026-01-01T08:00:00	AK	Alaska
40	2026-01-01T08:00:00	TN	Tennessee
41	2026-01-01T08:00:00	MO	Missouri
42	2026-01-01T08:00:00	ME	Maine
43	2026-01-01T08:00:00	LA	Lousiana
44	2026-01-01T08:00:00	OH	Ohio
45	2026-01-01T08:00:00	MS	Mississippi
46	2026-01-01T08:00:00	MN	Minnesota
47	2026-01-01T08:00:00	VT	Vermont
48	2026-01-01T08:00:00	WY	Wyoming
49	2026-01-01T08:00:00	MT	Montana
50	2026-01-01T08:00:00	ND	North Dakota
51	2026-01-01T08:00:00	SD	South Dakota
52	2026-01-01T08:00:00	WI	Wisconson
53	2026-01-01T08:00:00	CO	Colorado
54	2026-01-01T08:00:00	KS	Kansas
55	2026-01-01T08:00:00	WV	West Virgina
56	2026-01-01T08:00:00	KY	Kentucky
57	2026-01-01T08:00:00	UT	Utah
58	2026-01-01T08:00:00	IL	Illinoise
\.
INSERT INTO state (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, name)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.name FROM s_state s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY state k WHERE k.code IS NOT DISTINCT FROM s.code);

CREATE TEMP TABLE s_currency (rpk bigint, created timestamptz, code text, description text, note text, symbol text, minor_unit integer, is_base boolean, has_display_unit boolean) ON COMMIT DROP;
COPY s_currency (rpk, created, code, description, note, symbol, minor_unit, is_base, has_display_unit) FROM stdin;
59	2026-01-01T08:00:00	USD	U.S. Dollar		$	2	t	f
60	2026-01-01T08:00:00	EUR	Euro		€	2	f	f
61	2026-01-01T08:00:00	MXN	Mexican Peso		$	2	f	f
62	2026-01-01T08:00:00	CAD	Canadian Dollar		$	2	f	f
63	2026-01-01T08:00:00	CNY	Yuan Renmimbi		¥	2	f	f
64	2026-01-01T08:00:00	JPY	Yen		¥	0	f	f
65	2026-01-01T08:00:00	XAU	Gold		Au	6	f	f
66	2026-01-01T08:00:00	XAG	Silver		Ag	2	f	f
67	2026-01-01T08:00:00	XBT	Bitcoin		₿	8	f	t
68	2026-01-01T08:00:00	XDR	Special Drawing Right		SDR	6	f	f
\.
INSERT INTO currency (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, note, symbol, minor_unit, is_base, has_display_unit)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.note, s.symbol, s.minor_unit, s.is_base, s.has_display_unit FROM s_currency s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY currency k WHERE k.code IS NOT DISTINCT FROM s.code);

CREATE TEMP TABLE s_currency_unit (rpk bigint, created timestamptz, code text, description text, dimension text, symbol text, minor_unit integer) ON COMMIT DROP;
COPY s_currency_unit (rpk, created, code, description, dimension, symbol, minor_unit) FROM stdin;
69	2026-01-01T08:00:00	BTC	Bitcoin	Q	₿	8
70	2026-01-01T08:00:00	cBTC	Bitcent	Q	c₿	6
71	2026-01-01T08:00:00	mBTC	Millibit	Q	m₿	4
72	2026-01-01T08:00:00	μBTC	Bit	Q	μ₿	2
73	2026-01-01T08:00:00	sat	Satoshi	Q	s	0
\.
INSERT INTO currency_unit (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, dimension, symbol, minor_unit)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.dimension, s.symbol, s.minor_unit FROM s_currency_unit s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY currency_unit k WHERE k.code IS NOT DISTINCT FROM s.code);

CREATE TEMP TABLE s_base_currency (rpk bigint, created timestamptz, _currency_currency_pk text, effective timestamptz) ON COMMIT DROP;
COPY s_base_currency (rpk, created, _currency_currency_pk, effective) FROM stdin;
74	2026-01-01T08:00:00	USD	2026-01-01T08:00:00
\.
INSERT INTO base_currency (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, _currency_currency_pk, effective)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), (SELECT r._pk FROM ONLY currency r WHERE r.code = s._currency_currency_pk), (s.effective + make_interval(days => b.shift)) FROM s_base_currency s CROSS JOIN _fbbase b
 WHERE NOT EXISTS (SELECT 1 FROM ONLY base_currency k);

-- Base currency: USD, asserted rather than assumed. Every amount in this data is in dollars
-- with the base amount equal to it, and the dashboard sums base amounts under the base
-- currency's own code. The currencies are reference data that the clear keeps, so on an
-- instance built from another demo (the Avtron one trades in pounds) a base that was already
-- set would survive a reload and label these dollars as pounds. Exchange rates are synthetic,
-- one fixed rate per currency into the base, in effect from before go-live. They replace any
-- that another demo left behind
UPDATE currency SET is_base = (code = 'USD') WHERE is_base IS DISTINCT FROM (code = 'USD');
DELETE FROM base_currency;
INSERT INTO base_currency (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, _currency_currency_pk, effective)
SELECT nextval('object__pk_seq'), substr(md5('fbtd-basecur-usd'),1,12), now(), 'admin', now(), 'admin', false, 'admin', substr(md5('fbtd-basecur-usd-etag'),1,12), c._pk, TIMESTAMPTZ '2000-01-01'
FROM ONLY currency c WHERE c.code = 'USD';
DELETE FROM currency_conversion;
INSERT INTO currency_conversion (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, _from_currency_currency_pk, _to_currency_currency_pk, ratio, effective)
SELECT nextval('object__pk_seq'), substr(md5('fbtd-conv-' || v.code),1,12), now(), 'admin', now(), 'admin', false, 'admin', substr(md5('fbtd-conv-etag-' || v.code),1,12), f._pk, t._pk, v.ratio, TIMESTAMPTZ '2000-01-01'
FROM (VALUES ('EUR', 1.09), ('GBP', 1.28)) AS v(code, ratio)
JOIN ONLY currency f ON f.code = v.code
JOIN ONLY currency t ON t.code = 'USD';

CREATE TEMP TABLE s_item_unit (rpk bigint, created timestamptz, code text, description text, dimension text, is_default boolean) ON COMMIT DROP;
COPY s_item_unit (rpk, created, code, description, dimension, is_default) FROM stdin;
75	2026-01-01T08:00:00	ea	Eaches	Q	t
76	2026-01-01T08:00:00	pair	Pair	Q	f
77	2026-01-01T08:00:00	ft	Feet	L	f
78	2026-01-01T08:00:00	roll	Roll	Q	f
79	2026-01-01T08:00:00	pack	Pack	Q	f
80	2026-01-01T08:00:00	set	Set	Q	f
81	2026-01-01T08:00:00	gal	Gallon	V	f
82	2026-01-01T08:00:00	floz	Fluid ounce	V	f
83	2026-01-01T08:00:00	lnft	Linear foot	L	f
84	2026-01-01T08:00:00	case	Case	Q	f
85	2026-01-01T08:00:00	sqyd	Square yard	A	f
86	2026-01-01T08:00:00	sqft	Square feet	A	f
\.
INSERT INTO item_unit (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, dimension, is_default)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.dimension, s.is_default FROM s_item_unit s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_unit_conversion (rpk bigint, created timestamptz, ratio numeric, _from_unit_item_unit_pk bigint, _to_unit_item_unit_pk bigint) ON COMMIT DROP;
COPY s_item_unit_conversion (rpk, created, ratio, _from_unit_item_unit_pk, _to_unit_item_unit_pk) FROM stdin;
87	2026-01-01T08:00:00	2	75	76
88	2026-01-01T08:00:00	128	82	81
89	2026-01-01T08:00:00	9	86	85
\.
INSERT INTO item_unit_conversion (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, ratio, _from_unit_item_unit_pk, _to_unit_item_unit_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.ratio, (b.b+s._from_unit_item_unit_pk), (b.b+s._to_unit_item_unit_pk) FROM s_item_unit_conversion s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_group (rpk bigint, created timestamptz, code text, description text) ON COMMIT DROP;
COPY s_item_group (rpk, created, code, description) FROM stdin;
90	2026-01-01T08:00:00	FG	Finished Goods
91	2026-01-01T08:00:00	RM	Raw materials
92	2026-01-01T08:00:00	SA	Sub assembly
93	2026-01-01T08:00:00	SV	Service
\.
INSERT INTO item_group (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description FROM s_item_group s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_kind (rpk bigint, created timestamptz, code text, description text, note text) ON COMMIT DROP;
COPY s_kind (rpk, created, code, description, note) FROM stdin;
94	2026-01-01T08:00:00	Bikes	Bikes	
\.
INSERT INTO kind (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, note)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.note FROM s_kind s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_category (rpk bigint, created timestamptz, code text, description text, note text, _parent_kind_pk bigint) ON COMMIT DROP;
COPY s_item_category (rpk, created, code, description, note, _parent_kind_pk) FROM stdin;
95	2026-01-01T08:00:00	Campers	Teardrop campers		\N
96	2026-01-01T08:00:00	Frame	Frames		\N
97	2026-01-01T08:00:00	Hardware	Attachment hardware		\N
98	2026-01-01T08:00:00	Body	Camper body and body components		95
99	2026-01-01T08:00:00	Cabin	Cabin components		98
100	2026-01-01T08:00:00	Galley	Galley components		98
101	2026-01-01T08:00:00	Trim			98
102	2026-01-01T08:00:00	Components	Misc. components		95
103	2026-01-01T08:00:00	Electrical	Electrical components		95
104	2026-01-01T08:00:00	Plumbing	Plumbing components		95
\.
INSERT INTO item_category (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, note, _parent_kind_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.note, (b.b+s._parent_kind_pk) FROM s_item_category s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_customer_category (rpk bigint, created timestamptz, code text, description text, note text) ON COMMIT DROP;
COPY s_customer_category (rpk, created, code, description, note) FROM stdin;
105	2026-01-01T08:00:00	RETL	Retailer	
106	2026-01-01T08:00:00	ONLN	Online end customer	
\.
INSERT INTO customer_category (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, note)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.note FROM s_customer_category s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_sales_region (rpk bigint, created timestamptz, code text, description text, note text) ON COMMIT DROP;
COPY s_sales_region (rpk, created, code, description, note) FROM stdin;
107	2026-01-01T08:00:00	NORTHEAST	Northeast	
117	2026-01-01T08:00:00	MIDWEST	Midwest	
130	2026-01-01T08:00:00	SOUTH	South	
148	2026-01-01T08:00:00	WEST	West	
\.
INSERT INTO sales_region (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, note)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.note FROM s_sales_region s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_sales_region_state (rpk bigint, created timestamptz, state text, _region_sales_region_pk bigint) ON COMMIT DROP;
COPY s_sales_region_state (rpk, created, state, _region_sales_region_pk) FROM stdin;
108	2026-01-01T08:00:00	CT	107
109	2026-01-01T08:00:00	ME	107
110	2026-01-01T08:00:00	MA	107
111	2026-01-01T08:00:00	NH	107
112	2026-01-01T08:00:00	RI	107
113	2026-01-01T08:00:00	VT	107
114	2026-01-01T08:00:00	NJ	107
115	2026-01-01T08:00:00	NY	107
116	2026-01-01T08:00:00	PA	107
118	2026-01-01T08:00:00	IL	117
119	2026-01-01T08:00:00	IN	117
120	2026-01-01T08:00:00	MI	117
121	2026-01-01T08:00:00	OH	117
122	2026-01-01T08:00:00	WI	117
123	2026-01-01T08:00:00	IA	117
124	2026-01-01T08:00:00	KS	117
125	2026-01-01T08:00:00	MN	117
126	2026-01-01T08:00:00	MO	117
127	2026-01-01T08:00:00	NE	117
128	2026-01-01T08:00:00	ND	117
129	2026-01-01T08:00:00	SD	117
131	2026-01-01T08:00:00	DE	130
132	2026-01-01T08:00:00	FL	130
133	2026-01-01T08:00:00	GA	130
134	2026-01-01T08:00:00	MD	130
135	2026-01-01T08:00:00	NC	130
136	2026-01-01T08:00:00	SC	130
137	2026-01-01T08:00:00	VA	130
138	2026-01-01T08:00:00	DC	130
139	2026-01-01T08:00:00	WV	130
140	2026-01-01T08:00:00	AL	130
141	2026-01-01T08:00:00	KY	130
142	2026-01-01T08:00:00	MS	130
143	2026-01-01T08:00:00	TN	130
144	2026-01-01T08:00:00	AR	130
145	2026-01-01T08:00:00	LA	130
146	2026-01-01T08:00:00	OK	130
147	2026-01-01T08:00:00	TX	130
149	2026-01-01T08:00:00	AZ	148
150	2026-01-01T08:00:00	CO	148
151	2026-01-01T08:00:00	ID	148
152	2026-01-01T08:00:00	MT	148
153	2026-01-01T08:00:00	NV	148
154	2026-01-01T08:00:00	NM	148
155	2026-01-01T08:00:00	UT	148
156	2026-01-01T08:00:00	WY	148
157	2026-01-01T08:00:00	AK	148
158	2026-01-01T08:00:00	CA	148
159	2026-01-01T08:00:00	HI	148
160	2026-01-01T08:00:00	OR	148
161	2026-01-01T08:00:00	WA	148
\.
INSERT INTO sales_region_state (_pk, id, created, created_by, updated, updated_by, is_deleted, state, _region_sales_region_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, s.state, (b.b+s._region_sales_region_pk) FROM s_sales_region_state s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_terms (rpk bigint, created timestamptz, code text, policy text, net integer, day integer, discount_days integer, discount numeric, deposit_required boolean, deposit_percent numeric, deposit_amount numeric) ON COMMIT DROP;
COPY s_terms (rpk, created, code, policy, net, day, discount_days, discount, deposit_required, deposit_percent, deposit_amount) FROM stdin;
162	2026-01-01T08:00:00	Cash	P	0	1	0	0	t	100	0
163	2026-01-01T08:00:00	Net 30	N	30	1	0	0	f	0	0
164	2026-01-01T08:00:00	Prepay	P	0	1	0	0	t	100	0
\.
INSERT INTO terms (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, policy, net, day, discount_days, discount, deposit_required, deposit_percent, deposit_amount)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.policy, s.net, s.day, s.discount_days, s.discount, s.deposit_required, s.deposit_percent, ROW(s.deposit_amount,'USD',NULL,s.deposit_amount)::mono FROM s_terms s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_ship_method (rpk bigint, created timestamptz, code text, description text, international boolean) ON COMMIT DROP;
COPY s_ship_method (rpk, created, code, description, international) FROM stdin;
165	2026-01-01T08:00:00	UPS Ground	UPS Ground	f
166	2026-01-01T08:00:00	PICKUP	Local pickup	f
167	2026-01-01T08:00:00	YELLOW	Yellow truck	f
\.
INSERT INTO ship_method (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, international)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, s.international FROM s_ship_method s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_labor_resource (rpk bigint, created timestamptz, code text, description text, labor_cost numeric) ON COMMIT DROP;
COPY s_labor_resource (rpk, created, code, description, labor_cost) FROM stdin;
168	2026-01-01T08:00:00	Shop	Shop labor	30
169	2026-01-01T08:00:00	Welder	Steel welder	40
\.
INSERT INTO labor_resource (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, labor_cost)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, ROW(s.labor_cost,'USD',NULL,s.labor_cost)::mono FROM s_labor_resource s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_machine_resource (rpk bigint, created timestamptz, code text, description text, overhead_cost numeric) ON COMMIT DROP;
COPY s_machine_resource (rpk, created, code, description, overhead_cost) FROM stdin;
170	2026-01-01T08:00:00	CNC Table	CNC cutting table	10
\.
INSERT INTO machine_resource (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, overhead_cost)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, ROW(s.overhead_cost,'USD',NULL,s.overhead_cost)::mono FROM s_machine_resource s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_site (rpk bigint, created timestamptz, code text, description text, _address_address_pk bigint, location_controlled boolean, _bill_to_address_pk bigint) ON COMMIT DROP;
COPY s_site (rpk, created, code, description, _address_address_pk, location_controlled, _bill_to_address_pk) FROM stdin;
171	2026-01-01T08:00:00	WH1	Main Warehouse	1	f	1
\.
INSERT INTO site (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, code, description, _address_address_pk, location_controlled, _bill_to_address_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.code, s.description, (b.b+s._address_address_pk), s.location_controlled, (b.b+s._bill_to_address_pk) FROM s_site s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_contact (rpk bigint, created timestamptz, first_name text, last_name text, full_name text, phone text, phone_type text, email text, email_type text, _address_address_pk bigint, web_site text) ON COMMIT DROP;
COPY s_contact (rpk, created, first_name, last_name, full_name, phone, phone_type, email, email_type, _address_address_pk, web_site) FROM stdin;
491	2026-01-01T08:00:00			Amazon sales		W	sales@amazon.example.com	W	490	
494	2026-01-01T08:00:00			eTrailer dot com sales		W	sales@etrailer.example.com	W	493	
497	2026-01-01T08:00:00			Harbor sales		W	sales@harbor.example.com	W	496	
500	2026-01-01T08:00:00			Home Depot sales		W	sales@homdep.example.com	W	499	
503	2026-01-01T08:00:00			Ironman America sales		W	sales@ironman.example.com	W	502	
506	2026-01-01T08:00:00			Metals Depot sales		W	sales@metdep.example.com	W	505	
509	2026-01-01T08:00:00			Tidewater Coatings sales		W	sales@tidewater.example.com	W	508	
512	2026-01-01T08:00:00			Teardrop trailer parts dot com sales		W	sales@vintech.example.com	W	511	
746	2026-01-01T08:00:00			Micro RV		W	orders@microrv.example.com	W	745	
749	2026-01-01T08:00:00			Mesa Trail RV		W	orders@mesatrail.example.com	W	748	
752	2026-01-01T08:00:00			Lakeshore Campers		W	orders@lakeshore.example.com	W	751	
755	2026-01-01T08:00:00			High Desert RV Sales		W	orders@highdesert.example.com	W	754	
758	2026-01-01T08:00:00			Blue Ridge Outfitters		W	orders@blueridge.example.com	W	757	
761	2026-01-01T08:00:00			Pinecrest RV Center		W	orders@pinecrest.example.com	W	760	
764	2026-01-01T08:00:00			Online direct		W	orders@online.example.com	W	763	
767	2026-01-01T08:00:00			Avery Taylor		W	orders@ataylor.example.com	W	766	
770	2026-01-01T08:00:00			John Doe		W	orders@jdoe.example.com	W	769	
\.
INSERT INTO contact (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, first_name, last_name, full_name, phone, phone_type, email, email_type, _address_address_pk, web_site)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.first_name, s.last_name, s.full_name, s.phone, s.phone_type, s.email, s.email_type, (b.b+s._address_address_pk), s.web_site FROM s_contact s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_employee (rpk bigint, created timestamptz, first_name text, last_name text, full_name text, phone text, phone_type text, email text, email_type text, "number" text, user_account text, is_buyer boolean, is_sales_rep boolean, is_active boolean) ON COMMIT DROP;
COPY s_employee (rpk, created, first_name, last_name, full_name, phone, phone_type, email, email_type, "number", user_account, is_buyer, is_sales_rep, is_active) FROM stdin;
172	2026-01-01T08:00:00	James	Søderlind	James Søderlind	757-555-1000	M	jsøderlind@roadrunnercampers.com	P	001	jsøderlind	t	t	t
173	2026-01-01T08:00:00	Michelle	Harris	Michelle Harris	757-555-8273	M	mharris@roadrunnercampers.com	P	002	mharris	t	f	t
174	2026-01-01T08:00:00	Andrew	Lee	Andrew Lee	757-555-0091	M	alee@roadrunnercampers.com	P	003	alee	f	t	t
175	2026-01-01T08:00:00	Joshua	Taylor	Joshua Taylor	757-555-6421	M	jtaylor@roadrunnercampers.com	P	004	jtaylor	f	f	t
176	2026-01-01T08:00:00	Mandy	Boucher	Mandy Boucher	555-555-2344	M	mboucher@roadrunnercampers.com	P	005	mboucher	f	f	t
177	2026-01-01T08:00:00	John	Doe	John Doe		M	john@rogelstad.net	P	008	jdoe	f	f	t
178	2026-01-01T08:00:00	Bruce	Wayne	Bruce Wayne		M	john@rogelstad.net	P	BATMAN	batman	f	f	t
179	2026-01-01T08:00:00	Frank N	Stein	Frank N Stein		M	john@rogelstad.net	P	FRNK	fnstein	f	f	t
271110	2026-01-01T08:00:00	Ray	Delgado	Ray Delgado	757-555-3310	M	rdelgado@roadrunnercampers.com	P	006	rdelgado	f	f	t
271111	2026-01-01T08:00:00	Nina	Brooks	Nina Brooks	757-555-3311	M	nbrooks@roadrunnercampers.com	P	007	nbrooks	f	f	t
\.
INSERT INTO employee (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, first_name, last_name, full_name, phone, phone_type, email, email_type, "number", user_account, is_buyer, is_sales_rep, is_active)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s.first_name, s.last_name, s.full_name, s.phone, s.phone_type, s.email, s.email_type, s."number", s.user_account, s.is_buyer, s.is_sales_rep, s.is_active FROM s_employee s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_product (rpk bigint, created timestamptz, "number" text, description text, _unit_item_unit_pk bigint, _group_item_group_pk bigint, _category_item_category_pk bigint, price numeric, eoq numeric, material_cost numeric, labor_cost numeric, service_cost numeric, overhead_cost numeric, cost numeric, _site_site_pk bigint, trace text, is_fractional boolean, status text, is_sold boolean, weight numeric, "type" text, source text, country_of_origin text, harmonized_tariff_code text, customs_value numeric, "comments" text, long_description text, customs_description text, taxable boolean, revision text, is_container boolean, length numeric, width numeric, height numeric) ON COMMIT DROP;
COPY s_product (rpk, created, "number", description, _unit_item_unit_pk, _group_item_group_pk, _category_item_category_pk, price, eoq, material_cost, labor_cost, service_cost, overhead_cost, cost, _site_site_pk, trace, is_fractional, status, is_sold, weight, "type", source, country_of_origin, harmonized_tariff_code, customs_value, "comments", long_description, customs_description, taxable, revision, is_container, length, width, height) FROM stdin;
180	2026-01-01T08:00:00	1-RR-QUINALT	Roadrunner teardrop camper, electric blue, medium trim options	75	90	95	10000	1	5339.38999976	322.5	100	20	5781.88999976	171	N	f	A	t	0	I	M			0		* Frosted siding\n* Aluminum wheels\n* Cabin cabinets\n* 110v electrical system w/ battery		t	A	f	0	0	0
181	2026-01-01T08:00:00	1-RR-RIALTO	Roadrunner teardrop camper, luxury trim	75	92	95	12000	1	6251.36499976	337.5	100	20	6708.86499976	171	N	f	A	t	0	I	M			0		* Polished siding\n* Styled aluminum wheels\n* Cabin cabinets\n* 110v electrical system w/ battery\n* Water system in galley\n* Stabilizer jacks and tonge jack		t		f	0	0	0
182	2026-01-01T08:00:00	1-RR-SPARTAN	Roadrunner teardrop camper, basic options	75	90	95	8000	1	2908.07499976	152.5	100	0	3160.57499976	171	N	f	A	t	0	I	M			0				t		f	0	0	0
183	2026-01-01T08:00:00	2-BODY-PARTS-KIT	Components to finish body	75	92	98	0	1	1592.51499976	0	0	0	1592.51499976	171	N	f	A	f	0	K	M			0				t		f	0	0	0
184	2026-01-01T08:00:00	2-CABIN-CABINET-ASSY	Cabin cabinet assembly	75	92	99	0	1	116.6	30	0	5	151.6	171	N	f	A	f	0	I	M			0				t		f	0	0	0
185	2026-01-01T08:00:00	2-ELECTRICAL-KIT	110 volt electrical system with battery, lights	75	92	103	0	1	1428.56	0	0	0	1428.56	171	N	f	A	f	0	K	M			0				t		f	0	0	0
186	2026-01-01T08:00:00	2-GALLEY-ASSY	Gally cabinet and counter top assembly	75	92	100	0	1	134.665	57.5	0	10	202.165	171	N	f	A	f	0	I	M			0				t		f	0	0	0
187	2026-01-01T08:00:00	2-REAR-DOOR-ASSY	Rear door assembly	75	92	98	0	1	141	0	0	0	141	171	N	f	A	f	0	I	M			0				t		f	0	0	0
188	2026-01-01T08:00:00	2-REAR-HATCH-ASSY	Rear hatch assembly 	75	92	98	0	1	176.75	0	0	0	176.75	171	N	f	A	f	0	I	M			0				t		f	0	0	0
189	2026-01-01T08:00:00	2-RR-BODY-ASSY	Roadrunner body part, wood base	75	92	98	0	1	696.155	95	0	15	806.155	171	N	f	A	f	0	I	M			0				t		f	0	0	0
190	2026-01-01T08:00:00	2-RR-FRAME-ASSY	Roadrunner steel frame	75	92	96	0	1	633.56	85	100	0	818.56	171	N	f	A	f	0	I	M			0				t		f	0	0	0
191	2026-01-01T08:00:00	2-RR-FRAME-KIT	Roadrunner teardrop camper, common assembly parts	75	92	95	0	1	925.56	85	100	0	1110.56	171	N	f	A	f	0	K	M			0				t		f	0	0	0
192	2026-01-01T08:00:00	2-WATER-KIT	Water system for galley with 10 gal. tank	75	92	104	0	1	646.975	0	0	0	646.975	171	N	f	A	f	0	K	M			0				t		f	0	0	0
193	2026-01-01T08:00:00	3-110V-OUTLET	110 volt outlet with USB	75	91	103	0	1	30	0	0	0	30	171	N	f	A	f	0	I	P			0		Electrical receptacle with two 18-Watt high power USBC ports- Charge 2 devices simultaneously with fast charge Power Delivery USB-C ports with capacity of 5-Volt, 9-Volt, or 12-Volt, 18-Watt each, total output 36-Watt Smart Power Delivery IntelliChips ports precisely read the power needed to maximize charging efficiency up to the port capacity or up to what the charged device allows without overcharging Does not support Qualcomm Quick Charge technology. Does not effectively charge USB-C laptops, such as MacBook Pro, HP Spectre, etc. that require higher power charger Two 15 Amp/120-Volt AC with no restrictions Replaces in wall outlet, using standard junction box and wiring. This device is to be installed in a standard single gang electrical wall box measuring at least 3 in. x 2 in. x 2.5 in.		t		f	0	0	0
194	2026-01-01T08:00:00	3-120V-MALE-RECEPTICAL	120 Volt 15 amp All Weather Male Receptacle	75	91	103	0	1	30	0	0	0	30	171	N	f	A	f	0	I	P			0				t		f	0	0	0
195	2026-01-01T08:00:00	3-12V-OUTLET	12 volt power outlet with USB	75	91	103	0	1	15	0	0	0	15	171	N	f	A	f	0	I	P			0				t		f	0	0	0
196	2026-01-01T08:00:00	3-ALUM-FLAT-INSRT-MOLD	Flat Trim Insert Molding	77	91	101	0	1	1.86	0	0	0	1.86	171	N	f	A	f	0	I	P			0				t		f	0	0	0
197	2026-01-01T08:00:00	3-ALUM-ROOF-EDGE-MOLD	Aluminum Insert 7/16" Leg Roof Edge Molding 93" Length	77	91	101	0	1	1.86	0	0	0	1.86	171	N	f	A	f	0	I	P			0				t		f	0	0	0
198	2026-01-01T08:00:00	3-ALUM-SHT-PLSHD-4X8	Bright Clear Anodized Aluminum Sheet, 4x8', .040	75	91	98	0	1	200	0	0	0	200	171	N	f	A	f	0	I	P			0				t		f	0	0	0
199	2026-01-01T08:00:00	3-ALUM-SHT-SATIN-4X8	Clear Satin Anodized Aluminum Sheet, 4' x 8' sheet, .040	75	91	98	0	1	100	0	0	0	100	171	N	t	A	f	0	I	P			0				t		f	0	0	0
200	2026-01-01T08:00:00	3-ALUM-SHT-WHITE-4X8	White aluminum sheet, 4x8', .040	75	91	98	0	1	75	0	0	0	75	171	N	f	A	f	0	I	P			0				t		f	0	0	0
201	2026-01-01T08:00:00	3-ALUM-T-MOLD	Flexible Offset "T" Molding	77	91	101	0	1	0.22	0	0	0	0.22	171	N	f	A	f	0	I	P			0				t		f	0	0	0
202	2026-01-01T08:00:00	3-ALUM-TRIM-EDGE-MOLD	Mill Finish Aluminum Trim Edge Molding	77	91	101	0	1	1.69	0	0	0	1.69	171	N	f	A	f	0	I	P			0				t		f	0	0	0
203	2026-01-01T08:00:00	3-BATTERY	12 volt Battery	75	91	103	0	1	75	0	0	0	75	171	N	f	A	f	0	I	P			0				t		f	0	0	0
204	2026-01-01T08:00:00	3-BUTYL-TAPE	Gray Butyl Tape 3/4" Wide x 1/8" Thick	77	91	101	0	1	0.298	0	0	0	0.298	171	N	f	A	f	0	I	P			0				t		f	0	0	0
205	2026-01-01T08:00:00	3-CABINET-HINGE	Cabinet hinge assembly	75	91	97	0	1	3.2	0	0	0	3.2	171	N	f	A	f	0	I	P			0				t		f	0	0	0
206	2026-01-01T08:00:00	3-CABINET-KNOB	Cabinet knob, nickle finish	75	91	97	0	1	1.4	0	0	0	1.4	171	N	f	A	f	0	I	P			0				t		f	0	0	0
207	2026-01-01T08:00:00	3-CARPET-BEIGE	Carpet, beige	85	91	99	0	1	9	0	0	0	9	171	N	t	A	f	0	I	P			0				t		f	0	0	0
208	2026-01-01T08:00:00	3-CARRIAGE-BOLT-3	5/16 in. x 3 in. Black Carriage Bolt, with washer and nut	75	91	97	0	1	2	0	0	0	2	171	N	f	A	f	0	I	P			0				t		f	0	0	0
209	2026-01-01T08:00:00	3-CIRCUIT-BOX	Circuit box for 12v system	75	91	103	0	1	58	0	0	0	58	171	N	f	A	f	0	I	P			0		Can be mounted vertically or horizontally.\nHolds up to 18 ATC-type fuses rated for up to 30 Amps.\nDC Panel has 2 built-in 12 Volt positive power terminals for connecting battery and converter positive wires.\nAttractive light weight panel design made from black or brown impact-resistant high temperature polymers.\n\nSpecifications\nDimensions: 4.25″ W x 9.25″ H x 2.0″ D\nCut-out Size: 3.5″ W x 7.5″ H\nWeight: 1 lb.		t		f	0	0	0
210	2026-01-01T08:00:00	3-DRAIN-ASSY	Threaded RV Sink Drain - Fits 1-3/4" Diameter Drains	75	91	104	0	1	18	0	0	0	18	171	N	f	A	f	0	I	P			0				t		f	0	0	0
211	2026-01-01T08:00:00	3-FAUCET-ASSY	Faucet assembly	75	91	104	0	1	100	0	0	0	100	171	N	f	A	f	0	I	P			0				t		f	0	0	0
212	2026-01-01T08:00:00	3-FENDERS-ROUND	Teardrop Vintage Aluminum Trailer Fenders​ (Set of 2)	80	91	98	0	1	58	0	0	0	58	171	N	f	A	f	0	I	P			0				t		f	0	0	0
213	2026-01-01T08:00:00	3-FLEX-TUBE-1/2	Plastic wire insulating tube, 1/2 inch	77	91	103	0	1	0.5	0	0	0	0.5	171	N	f	A	f	0	I	P			0				t		f	0	0	0
214	2026-01-01T08:00:00	3-FORMICA-BURN-IRON	Formica, 4' x 8' sheet, burnished iron	75	91	\N	0	1	71.3	0	0	0	71.3	171	N	t	A	f	0	I	P			0				t		f	0	0	0
215	2026-01-01T08:00:00	3-FRAME-WIRE-HARNESS	Wiring harness to tail and running lights	75	91	103	0	1	70	0	0	0	70	171	N	f	A	f	0	I	P			0				t		f	0	0	0
216	2026-01-01T08:00:00	3-HOSE-1/4	Water hose, 1/4 ID	77	91	104	0	1	0.2	0	0	0	0.2	171	N	f	A	f	0	I	P			0				t		f	0	0	0
217	2026-01-01T08:00:00	3-HOSE-CLAMP-1	Hose clamp, SS", 1/2" - 1 1/4"	75	91	104	0	1	1.8	0	0	0	1.8	171	N	f	A	f	0	I	P			0				t		f	0	0	0
218	2026-01-01T08:00:00	3-HOSE-CLAMP-1/4	Clamps for 1/4" hose	75	91	104	0	1	0.01	0	0	0	0.01	171	N	f	A	f	0	I	P			0				t		f	0	0	0
219	2026-01-01T08:00:00	3-HOSE-PVC-5/8	 Clear PVC Braided Vinyl Tube, 7/8 in. O.D. x 5/8 in. I.D. x 50 ft.	77	91	104	0	1	1	0	0	0	1	171	N	f	A	f	0	I	P			0				t		f	0	0	0
220	2026-01-01T08:00:00	3-LATCH	2 Position Rear Galley Lid Latch Assembly	75	91	102	0	1	74.95	0	0	0	74.95	171	N	f	A	f	0	I	P			0				t		f	0	0	0
221	2026-01-01T08:00:00	3-LED-DOME-LIGHT	LED Dome light	75	91	103	0	1	12	0	0	0	12	171	N	f	A	f	0	I	P			0				t		f	0	0	0
222	2026-01-01T08:00:00	3-LED-HATCH-LIGHT	LED light for rear hatch	75	91	103	0	1	36	0	0	0	36	171	N	f	A	f	0	I	P			0				t		f	0	0	0
223	2026-01-01T08:00:00	3-LED-RUNNING-LIGHT	Running light assembly	75	91	102	0	1	7.45	0	0	0	7.45	171	N	f	A	f	0	I	P			0				t		f	0	0	0
224	2026-01-01T08:00:00	3-LED-TAIL-LIGHT	LED Trailer Tail Light - Stop, Tail, Turn - Submersible - 22 Diodes - Oval - Clear Lens	75	91	102	0	1	30	0	0	0	30	171	N	f	A	f	0	I	P			0				t		f	0	0	0
225	2026-01-01T08:00:00	3-OFFSET-HINGE-62	Offset Flat Hurricane Hinge, 62"	75	91	98	0	1	81	0	0	0	81	171	N	f	A	f	0	I	P			0				t		f	0	0	0
226	2026-01-01T08:00:00	3-PLYWOOD-BIRCH-3/4	Plywood, birch, one side furniture quality, 3/4", 4' x 8' sheet	75	91	98	0	10	158	0	0	0	158	171	N	f	A	f	0	I	P			0				t		f	0	0	0
227	2026-01-01T08:00:00	3-PLYWOOD-BIRCH-3/8	Birch plywood, furniture quality,3/8", 4' x8' sheet sheet	75	91	99	0	1	120	0	0	0	120	171	N	t	A	f	0	I	P			0				t		f	0	0	0
228	2026-01-01T08:00:00	3-PLYWOOD-PANEL-1/8	Utility panel, 1/8", 4' x 8' sheet	75	91	98	0	1	20	0	0	0	20	171	N	t	A	f	0	I	P			0				t		f	0	0	0
229	2026-01-01T08:00:00	3-PLYWOOD-SHEATING-3/4	Plywood, all weather, 3/4", 4' x 8'	75	91	98	0	1	25	0	0	0	25	171	N	f	A	f	0	I	P			0				t		f	0	0	0
230	2026-01-01T08:00:00	3-PVC-PIPE-1-1/4	PVC Pipe, 1 1/4 "	77	91	104	0	1	0.85	0	0	0	0.85	171	N	t	A	f	0	I	P			0				t		f	0	0	0
231	2026-01-01T08:00:00	3-ROOF-VENT	Mini roof vent assembly, 9" x 9"	75	91	98	0	1	44	0	0	0	44	171	N	f	A	f	0	I	P			0				t		f	0	0	0
232	2026-01-01T08:00:00	3-RV-DOOR-DRVR	26" Wide x 36" Tall Driver Side Teardrop RV Door	75	91	98	0	1	445.8	0	0	0	445.8	171	N	f	A	f	0	I	P			0				t		f	0	0	0
233	2026-01-01T08:00:00	3-RV-DOOR-INST-KIT	Install Kit for Two Doors	75	91	97	0	1	12.95	0	0	0	12.95	171	N	f	A	f	0	I	P			0				t		f	0	0	0
234	2026-01-01T08:00:00	3-RV-DOOR-KIT	26″ Wide x 36″ Tall Driver and Passenger Side Teardrop RV Door	75	91	98	0	1	917.5	0	0	0	917.5	171	N	f	A	f	0	K	P			0				t		f	0	0	0
235	2026-01-01T08:00:00	3-RV-DOOR-PASS	26" Wide x 36" Tall Passenger Side Teardrop RV Door	75	91	98	0	1	445.8	0	0	0	445.8	171	N	f	A	f	0	I	P			0				t		f	0	0	0
236	2026-01-01T08:00:00	3-SCREW-CS-1.5	Screw, wood, counter sunk, 1.5", phosphate coat	75	91	97	0	1	0.01	0	0	0	0.01	171	N	f	A	f	0	I	P			0				t		f	0	0	0
237	2026-01-01T08:00:00	3-SCREW-CS-10	Screw, #10, countersink, zinc plated	75	91	\N	0	1	0.02	0	0	0	0.02	171	N	f	A	f	0	I	P			0				t		f	0	0	0
238	2026-01-01T08:00:00	3-SCREW-SS-1	1" Square Drive Stainless Steel Screw	75	91	97	0	1	1.19	0	0	0	1.19	171	N	f	A	f	0	I	P			0				t		f	0	0	0
239	2026-01-01T08:00:00	3-SCREW-SS-3/4	3/4" Square Pan Stainless Steel Screw	75	91	97	0	8	1.16	0	0	0	1.16	171	N	f	A	f	0	I	P			0				t		f	0	0	0
240	2026-01-01T08:00:00	3-SINK-SS	Single Bowl RV Kitchen Sink - 13-1/4" Long x 10-1/2" Wide - Stainless	75	91	104	0	1	160	0	0	0	160	171	N	f	A	f	0	I	P			0				t		f	0	0	0
241	2026-01-01T08:00:00	3-STABILIZER-JACKS	Rear stabilizer jacks	75	91	102	0	1	17.5	0	0	0	17.5	171	N	f	A	f	0	I	P			0		Telescoping Extension\n650lb Capacity\nRetracted 11 1/2″\nExtended 17 3/4″		t		f	0	0	0
242	2026-01-01T08:00:00	3-STEEL-BOX-2X2	2 X 2 X 16GA (.065 wall) A513 Square Steel Tube	77	91	96	0	20	0.36	0	0	0	0.36	171	N	f	A	f	0	I	P			0				t		f	0	0	0
243	2026-01-01T08:00:00	3-SUSPENSION	Timbren Axle-Less Trailer Suspension - Standard Duty - No Drop - 4 Bolt Flange - 2,000 lbs	80	91	96	0	10	500	0	0	0	500	171	N	f	A	f	0	I	P			0				t		f	0	0	0
244	2026-01-01T08:00:00	3-TANK-13GAL	13 gallen RV water tank	75	91	104	0	1	230	0	0	0	230	171	N	f	A	f	0	I	P			0				t		f	0	0	0
245	2026-01-01T08:00:00	3-TONGUE-COUPLER	Channel Tongue Trailer Coupler - Trigger Latch - Zinc - 1-7/8" Ball - Bolt On - 2,000 lbs	75	91	96	0	10	20	0	0	0	20	171	N	f	A	f	0	I	P			0				t		f	0	0	0
246	2026-01-01T08:00:00	3-TONGUE-JACK	Bolt-Thru Swivel Trailer Jack - Weld On - Sidewind - 12" Lift - 1,500 lbs	75	91	102	0	1	160	0	0	0	160	171	N	f	A	f	0	I	P			0				t		f	0	0	0
247	2026-01-01T08:00:00	3-TRIM-BLACK-INS	Black Insert Trim Vinyl	77	91	101	0	1	0.2395	0	0	0	0.2395	171	N	f	A	f	0	I	P			0				t		f	0	0	0
248	2026-01-01T08:00:00	3-TRIM-END-CAP	Mill Finish Trim End Caps	75	91	101	0	1	2.2	0	0	0	2.2	171	N	f	A	f	0	I	P			0				t		f	0	0	0
249	2026-01-01T08:00:00	3-UNDERLAYMENT	Interior underlayment, 4' wide	86	91	99	0	1	0.3	0	0	0	0.3	171	N	f	A	f	0	I	P			0				t		f	0	0	0
250	2026-01-01T08:00:00	3-VARATHANE	Varathane, clear wood finish	81	91	99	0	1	55	0	0	0	55	171	N	f	A	f	0	I	P			0				t		f	0	0	0
251	2026-01-01T08:00:00	3-VINYL-WRAP-BLUE-5X10	Semi-gloss metallic blue automotive vinyl, 5 ft x 10 ft	75	91	98	0	1	60	0	0	0	60	171	N	f	A	f	0	I	P			0				t		f	0	0	0
252	2026-01-01T08:00:00	3-WATER-FILL-FITTING	Water Inlet - City Water - 2-3/4" Metal Recessed Flange - Brass FPT	75	91	104	0	1	28	0	0	0	28	171	N	f	A	f	0	I	P			0				t		f	0	0	0
253	2026-01-01T08:00:00	3-WATER-PUMP	12 volt water pump	75	91	104	0	1	91	0	0	0	91	171	N	f	A	f	0	I	P			0				t		f	0	0	0
254	2026-01-01T08:00:00	3-WEATHER-SEAL	Neoprene Galley Hatch Seal	77	91	101	0	1	2.39	0	0	0	2.39	171	N	t	A	f	0	I	P			0				t		f	0	0	0
255	2026-01-01T08:00:00	3-WHEEL-ALUM1	Karrier ST175/80R13 Radial Trailer Tire with 13" Aluminum Wheel - 5 on 4-1/2 - Load Range C	75	91	96	0	25	110	0	0	0	110	171	N	f	A	f	0	I	P			0				t		f	0	0	0
256	2026-01-01T08:00:00	3-WHEEL-ALUM2	Karrier ST185/80R13 Radial Trailer Tire with 13" Aluminum Wheel - 5 on 4-1/2 - Load Range D	75	91	96	0	25	120	0	0	0	120	171	N	f	A	f	0	I	P			0				t		f	0	0	0
257	2026-01-01T08:00:00	3-WHEEL-STEEL	Loadstar ST175/80D13 Bias Trailer Tire with 13" Galvanized Wheel - 4 on 4 - Load Range C	75	91	96	0	25	70	0	0	0	70	171	N	f	A	f	0	I	P			0				t		f	0	0	0
258	2026-01-01T08:00:00	3-WIRE-16GA-BLK	Wire, 16 guage, black	77	91	103	0	1	0.28	0	0	0	0.28	171	N	f	A	f	0	I	P			0				t		f	0	0	0
259	2026-01-01T08:00:00	3-WIRE-16GA-GRN	Wire, 16 guage, green	77	91	103	0	1	0.28	0	0	0	0.28	171	N	f	A	f	0	I	P			0				t		f	0	0	0
260	2026-01-01T08:00:00	3-WIRE-16GA-RED	Wire, 16 guage, red	77	91	103	0	1	28	0	0	0	28	171	N	f	A	f	0	I	P			0				t		f	0	0	0
261	2026-01-01T08:00:00	3-WIRE-16GA-WHT	Wire, 16 guage, wht	77	91	103	0	1	28	0	0	0	28	171	N	f	A	f	0	I	P			0				t		f	0	0	0
262	2026-01-01T08:00:00	3-WIRE-CLAMP	Clamps to mount electric harness	75	91	103	0	1	0.7	0	0	0	0.7	171	N	f	A	f	0	I	P			0				t		f	0	0	0
263	2026-01-01T08:00:00	3-WOOD-1X2	Wood, Furring, 1" x 2" x 8'	75	91	98	0	1	1.5	0	0	0	1.5	171	N	t	A	f	0	I	P			0				t		f	0	0	0
264	2026-01-01T08:00:00	Test	me	75	\N	\N	0	1	0	0	0	0	0	171	N	f	I	f	0	I	P			0				t		f	0	0	0
\.
INSERT INTO product (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, "number", description, _unit_item_unit_pk, _group_item_group_pk, _category_item_category_pk, price, eoq, material_cost, labor_cost, service_cost, overhead_cost, cost, _site_site_pk, trace, is_fractional, status, is_sold, weight, "type", source, country_of_origin, harmonized_tariff_code, customs_value, "comments", long_description, customs_description, taxable, revision, is_container, length, width, height)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s."number", s.description, (b.b+s._unit_item_unit_pk), (b.b+s._group_item_group_pk), (b.b+s._category_item_category_pk), ROW(s.price,'USD',NULL,s.price)::mono, s.eoq, ROW(s.material_cost,'USD',NULL,s.material_cost)::mono, ROW(s.labor_cost,'USD',NULL,s.labor_cost)::mono, ROW(s.service_cost,'USD',NULL,s.service_cost)::mono, ROW(s.overhead_cost,'USD',NULL,s.overhead_cost)::mono, ROW(s.cost,'USD',NULL,s.cost)::mono, (b.b+s._site_site_pk), s.trace, s.is_fractional, s.status, s.is_sold, s.weight, s."type", s.source, s.country_of_origin, s.harmonized_tariff_code, ROW(s.customs_value,'USD',NULL,s.customs_value)::mono, s."comments", s.long_description, s.customs_description, s.taxable, s.revision, s.is_container, s.length, s.width, s.height FROM s_product s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_service (rpk bigint, created timestamptz, "number" text, description text, _unit_item_unit_pk bigint, _group_item_group_pk bigint, _category_item_category_pk bigint, price numeric, eoq numeric, material_cost numeric, labor_cost numeric, service_cost numeric, overhead_cost numeric, cost numeric, _site_site_pk bigint, trace text, is_fractional boolean, status text, is_sold boolean, weight numeric, "type" text, source text, country_of_origin text, harmonized_tariff_code text, customs_value numeric, "comments" text, long_description text, customs_description text, taxable boolean) ON COMMIT DROP;
COPY s_service (rpk, created, "number", description, _unit_item_unit_pk, _group_item_group_pk, _category_item_category_pk, price, eoq, material_cost, labor_cost, service_cost, overhead_cost, cost, _site_site_pk, trace, is_fractional, status, is_sold, weight, "type", source, country_of_origin, harmonized_tariff_code, customs_value, "comments", long_description, customs_description, taxable) FROM stdin;
265	2026-01-01T08:00:00	4-FRM-PWDR-COAT	Powder coat frame, black	75	93	96	0	0	0	0	100	0	100	171	N	f	A	f	0	E	P			0				t
\.
INSERT INTO service (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, "number", description, _unit_item_unit_pk, _group_item_group_pk, _category_item_category_pk, price, eoq, material_cost, labor_cost, service_cost, overhead_cost, cost, _site_site_pk, trace, is_fractional, status, is_sold, weight, "type", source, country_of_origin, harmonized_tariff_code, customs_value, "comments", long_description, customs_description, taxable)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s."number", s.description, (b.b+s._unit_item_unit_pk), (b.b+s._group_item_group_pk), (b.b+s._category_item_category_pk), ROW(s.price,'USD',NULL,s.price)::mono, s.eoq, ROW(s.material_cost,'USD',NULL,s.material_cost)::mono, ROW(s.labor_cost,'USD',NULL,s.labor_cost)::mono, ROW(s.service_cost,'USD',NULL,s.service_cost)::mono, ROW(s.overhead_cost,'USD',NULL,s.overhead_cost)::mono, ROW(s.cost,'USD',NULL,s.cost)::mono, (b.b+s._site_site_pk), s.trace, s.is_fractional, s.status, s.is_sold, s.weight, s."type", s.source, s.country_of_origin, s.harmonized_tariff_code, ROW(s.customs_value,'USD',NULL,s.customs_value)::mono, s."comments", s.long_description, s.customs_description, s.taxable FROM s_service s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_product_bill_of_material_item (rpk bigint, created timestamptz, "sequence" integer, _item_item_pk bigint, operation integer, fixed_quantity numeric, quantity_per numeric, "comments" text, _unit_item_unit_pk bigint, ratio numeric, reference text, _product_product_pk bigint) ON COMMIT DROP;
COPY s_product_bill_of_material_item (rpk, created, "sequence", _item_item_pk, operation, fixed_quantity, quantity_per, "comments", _unit_item_unit_pk, ratio, reference, _product_product_pk) FROM stdin;
266	2026-01-01T08:00:00	1	226	0	0	3		75	1		189
267	2026-01-01T08:00:00	1	199	0	0	0.5		75	1		187
268	2026-01-01T08:00:00	2	228	0	0	0.5		75	1		187
269	2026-01-01T08:00:00	3	225	0	0	1		75	1		187
270	2026-01-01T08:00:00	1	191	0	0	1		75	1		182
271	2026-01-01T08:00:00	1	232	0	0	1		75	1		183
272	2026-01-01T08:00:00	1	232	0	0	1		75	1		234
273	2026-01-01T08:00:00	2	235	0	0	1		75	1		234
274	2026-01-01T08:00:00	3	233	0	0	2		75	1		234
275	2026-01-01T08:00:00	2	235	0	0	1		75	1		183
276	2026-01-01T08:00:00	3	233	0	0	2		75	1		183
277	2026-01-01T08:00:00	4	197	0	0	5		77	1		183
278	2026-01-01T08:00:00	5	196	0	0	2		75	8		183
279	2026-01-01T08:00:00	6	202	0	0	5		75	8		183
280	2026-01-01T08:00:00	7	225	0	0	1		75	1		183
281	2026-01-01T08:00:00	3	245	0	0	1		75	1		190
282	2026-01-01T08:00:00	1	190	0	0	1		75	1		191
283	2026-01-01T08:00:00	2	208	0	0	8		75	1		191
284	2026-01-01T08:00:00	1	220	0	0	1		75	1		188
285	2026-01-01T08:00:00	2	201	0	0	3		75	6		188
286	2026-01-01T08:00:00	1	191	0	0	1		75	1		180
287	2026-01-01T08:00:00	16	231	0	0	1		75	1		183
288	2026-01-01T08:00:00	3	212	0	0	2		75	1		191
289	2026-01-01T08:00:00	1	242	0	0	36		77	1		190
290	2026-01-01T08:00:00	2	243	0	0	1		80	1		190
291	2026-01-01T08:00:00	1	227	0	0	0.25		75	1		184
292	2026-01-01T08:00:00	2	205	0	0	8		75	1		184
293	2026-01-01T08:00:00	4	237	0	0	20		75	1		184
294	2026-01-01T08:00:00	5	250	0	0	12		82	0.0078125		184
295	2026-01-01T08:00:00	3	189	0	0	1		75	1		180
296	2026-01-01T08:00:00	1	191	0	0	1		75	1		181
297	2026-01-01T08:00:00	2	256	0	0	2		75	1		181
298	2026-01-01T08:00:00	8	254	0	0	20		77	1		183
299	2026-01-01T08:00:00	9	204	0	0	5		78	30		183
300	2026-01-01T08:00:00	10	247	0	0	30		77	1		183
301	2026-01-01T08:00:00	4	229	0	0	1		75	1		190
302	2026-01-01T08:00:00	5	215	0	0	1		75	1		190
303	2026-01-01T08:00:00	11	248	0	0	8		75	1		183
304	2026-01-01T08:00:00	12	238	0	0	2		79	8		183
305	2026-01-01T08:00:00	13	239	0	0	1		79	8		183
306	2026-01-01T08:00:00	14	224	0	0	2		75	1		183
307	2026-01-01T08:00:00	6	262	0	0	8		75	1		190
308	2026-01-01T08:00:00	3	206	0	0	4		75	1		184
309	2026-01-01T08:00:00	18	249	0	0	24		86	1		183
310	2026-01-01T08:00:00	1	227	0	0	0.25		75	1		186
311	2026-01-01T08:00:00	2	257	0	0	3		75	1		180
312	2026-01-01T08:00:00	2	257	0	0	2		75	1		182
313	2026-01-01T08:00:00	2	250	0	0	12		82	0.0078125		186
314	2026-01-01T08:00:00	3	205	0	0	8		75	1		186
315	2026-01-01T08:00:00	4	237	0	0	32		75	1		186
316	2026-01-01T08:00:00	5	206	0	0	4		75	1		186
317	2026-01-01T08:00:00	6	214	0	0	0.25		75	1		186
318	2026-01-01T08:00:00	15	223	0	0	4		75	1		183
319	2026-01-01T08:00:00	17	188	0	0	1		75	1		183
320	2026-01-01T08:00:00	2	228	0	0	1.5		75	1		189
321	2026-01-01T08:00:00	4	236	0	0	24		75	1		189
322	2026-01-01T08:00:00	5	186	0	0	1		75	1		189
323	2026-01-01T08:00:00	6	250	0	0	0.25		81	1		189
324	2026-01-01T08:00:00	3	183	0	0	1		75	1		182
325	2026-01-01T08:00:00	4	199	0	0	1		75	1		182
326	2026-01-01T08:00:00	5	200	0	0	2		75	1		182
327	2026-01-01T08:00:00	3	189	0	0	1		75	1		181
328	2026-01-01T08:00:00	4	198	0	0	2		75	1		181
329	2026-01-01T08:00:00	5	199	0	0	1		75	1		181
330	2026-01-01T08:00:00	6	184	0	0	1		75	1		181
331	2026-01-01T08:00:00	4	240	0	0	1		75	1		192
332	2026-01-01T08:00:00	5	210	0	0	1		75	1		192
333	2026-01-01T08:00:00	6	230	0	0	1.5		77	1		192
334	2026-01-01T08:00:00	1	194	0	0	1		75	1		185
335	2026-01-01T08:00:00	2	193	0	0	2		75	1		185
336	2026-01-01T08:00:00	8	208	0	0	4		75	1		192
337	2026-01-01T08:00:00	3	263	0	0	1.5		75	1		189
338	2026-01-01T08:00:00	10	241	0	0	1		76	2		181
339	2026-01-01T08:00:00	1	244	0	0	1		75	1		192
340	2026-01-01T08:00:00	2	253	0	0	1		75	1		192
341	2026-01-01T08:00:00	3	203	0	0	1		75	1		185
342	2026-01-01T08:00:00	4	209	0	0	1		75	1		185
343	2026-01-01T08:00:00	5	195	0	0	1		75	1		185
344	2026-01-01T08:00:00	7	185	0	0	1		75	1		181
345	2026-01-01T08:00:00	9	211	0	0	1		75	1		192
346	2026-01-01T08:00:00	10	252	0	0	1		75	1		192
347	2026-01-01T08:00:00	3	216	0	0	10		77	1		192
348	2026-01-01T08:00:00	7	218	0	0	10		75	1		192
349	2026-01-01T08:00:00	8	192	0	0	1		75	1		181
350	2026-01-01T08:00:00	9	183	0	0	1		75	1		181
351	2026-01-01T08:00:00	11	217	0	0	2		75	1		192
352	2026-01-01T08:00:00	12	219	0	0	5		77	1		192
353	2026-01-01T08:00:00	3	227	0	0	0.5		75	1		188
354	2026-01-01T08:00:00	4	228	0	0	0.5		75	1		188
355	2026-01-01T08:00:00	5	239	0	0	24		75	1		188
356	2026-01-01T08:00:00	6	221	0	0	1		75	1		185
357	2026-01-01T08:00:00	7	222	0	0	1		75	1		185
358	2026-01-01T08:00:00	8	258	0	0	20		77	1		185
359	2026-01-01T08:00:00	9	260	0	0	20		77	1		185
360	2026-01-01T08:00:00	10	261	0	0	20		77	1		185
361	2026-01-01T08:00:00	11	259	0	0	2		77	1		185
362	2026-01-01T08:00:00	12	262	0	0	12		75	1		185
363	2026-01-01T08:00:00	13	213	0	0	16		77	1		185
364	2026-01-01T08:00:00	19	207	0	0	24		86	0.11111111		183
365	2026-01-01T08:00:00	4	246	0	0	1		75	1		191
366	2026-01-01T08:00:00	4	199	0	0	1		75	1		180
367	2026-01-01T08:00:00	11	257	0	0	1		75	1		181
368	2026-01-01T08:00:00	5	200	0	0	2		75	1		180
369	2026-01-01T08:00:00	7	184	0	0	1		75	1		180
370	2026-01-01T08:00:00	8	185	0	0	1		75	1		180
371	2026-01-01T08:00:00	6	251	0	0	2		75	1		180
372	2026-01-01T08:00:00	9	183	0	0	1		75	1		180
\.
-- bom_rev: child rows load in key order, and the views list them in that order, so the
-- keys are handed out again in _product_product_pk, "sequence" order (the same keys, in a different order)
WITH o AS (SELECT rpk, row_number() OVER (ORDER BY _product_product_pk, "sequence", rpk) rn FROM s_product_bill_of_material_item),
     k AS (SELECT rpk, row_number() OVER (ORDER BY rpk) rn FROM s_product_bill_of_material_item)
UPDATE s_product_bill_of_material_item s SET rpk = k.rpk FROM o JOIN k USING (rn) WHERE s.rpk = o.rpk;
-- bom_rev: operations number by tens, so a material's operation does too
UPDATE s_product_bill_of_material_item SET operation = operation * 10 WHERE operation > 0;
-- bom_rev: a product's lines belong to a revision of its bill of material. Each product
-- with lines gets a bill of material named after it, with one Active revision in effect
-- from the start of time (revision = the product's revision, else A)
INSERT INTO bill_of_material (id, created, created_by, updated, updated_by, is_deleted, owner, etag, "name", description)
SELECT substr(md5('fbtd-bom-'||p."number"),1,12), p.created, 'admin', p.created, 'admin', false, 'admin',
       substr(md5('fbtd-bom-etag-'||p."number"),1,12), p."number", p.description
FROM product p
WHERE p._pk IN (SELECT b.b+s._product_product_pk FROM s_product_bill_of_material_item s CROSS JOIN _fbbase b);
UPDATE product p SET _bill_of_material_bill_of_material_pk = bom._pk
FROM bill_of_material bom WHERE bom."name" = p."number";
INSERT INTO bill_of_material_revision (id, created, created_by, updated, updated_by, is_deleted,
                                       _bill_of_material_bill_of_material_pk, revision, status, effective, expires)
SELECT substr(md5('fbtd-bomrev-'||bom."name"),1,12), bom.created, 'admin', bom.created, 'admin', false,
       bom._pk, coalesce(nullif(p.revision, ''), 'A'), 'A', DATE '1970-01-01', DATE '2100-12-31'
FROM bill_of_material bom JOIN product p ON p._bill_of_material_bill_of_material_pk = bom._pk;
INSERT INTO bill_of_material_revision_item (_pk, id, created, created_by, updated, updated_by, is_deleted, "sequence", _item_item_pk, line_key, fixed_quantity, quantity_per, "comments", _unit_item_unit_pk, ratio, reference, _revision_bill_of_material_revision_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, s."sequence", (b.b+s._item_item_pk), substr(md5('fbtd-lk-'||(b.b+s.rpk)::text),1,12), s.fixed_quantity, s.quantity_per, s."comments", (b.b+s._unit_item_unit_pk), s.ratio, s.reference, r._pk FROM s_product_bill_of_material_item s CROSS JOIN _fbbase b JOIN product p ON p._pk = b.b+s._product_product_pk JOIN bill_of_material_revision r ON r._bill_of_material_bill_of_material_pk = p._bill_of_material_bill_of_material_pk;

CREATE TEMP TABLE s_product_operation (rpk bigint, created timestamptz, _product_product_pk bigint, "sequence" integer, description text, _machine_resource_machine_resource_pk bigint, _labor_resource_labor_resource_pk bigint, queue_time numeric, setup_time numeric, run_rate numeric, run_unit text, wait_time numeric, move_time numeric, "yield" numeric, instructions text, machine_capacity numeric, labor_capacity numeric, transfer_batch_policy text, transfer_batch_value numeric, is_subcontract boolean, batch_size numeric, _service_service_pk bigint) ON COMMIT DROP;
COPY s_product_operation (rpk, created, _product_product_pk, "sequence", description, _machine_resource_machine_resource_pk, _labor_resource_labor_resource_pk, queue_time, setup_time, run_rate, run_unit, wait_time, move_time, "yield", instructions, machine_capacity, labor_capacity, transfer_batch_policy, transfer_batch_value, is_subcontract, batch_size, _service_service_pk) FROM stdin;
373	2026-01-01T08:00:00	181	5	Install water system	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
374	2026-01-01T08:00:00	190	1	Cut	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
375	2026-01-01T08:00:00	189	1	Cut Sides	170	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
376	2026-01-01T08:00:00	180	1	Attach to frame	\N	168	72	0	0.25	HU	0	0	100		1	1	C	0	f	1	\N
377	2026-01-01T08:00:00	181	6	Assemble	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
378	2026-01-01T08:00:00	180	3	Install cabinet	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
379	2026-01-01T08:00:00	186	3	Assemble	\N	168	0	0	0.25	HU	0	0	100	Assemble cabinets	1	1	C	0	f	1	\N
380	2026-01-01T08:00:00	189	2	Cut ends	\N	168	0	0	0.25	HU	0	0	100		1	1	C	0	f	1	\N
381	2026-01-01T08:00:00	186	4	Cut formica	\N	168	0	0	10	MU	0	0	100		1	1	C	0	f	1	\N
382	2026-01-01T08:00:00	189	3	Assemble	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
383	2026-01-01T08:00:00	189	4	Varnish	\N	168	0	0	0	HU	24	0	100		1	1	C	0	f	1	\N
384	2026-01-01T08:00:00	190	2	Weld	\N	169	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
385	2026-01-01T08:00:00	184	1	Cut	170	168	0	0.25	0.25	HU	0	0	100		1	1	C	0	f	1	\N
386	2026-01-01T08:00:00	184	2	Assemble	\N	168	0	0	0.25	HU	0	0	100		1	1	C	0	f	1	\N
387	2026-01-01T08:00:00	184	3	Varnish	\N	168	0	0	0.25	HU	24	0	100		1	1	C	0	f	1	\N
388	2026-01-01T08:00:00	180	2	Cut & attach siding	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
389	2026-01-01T08:00:00	181	7	Install jacks	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
390	2026-01-01T08:00:00	186	1	Cut wood	170	168	0	0.5	0.5	HU	0	0	100	Cut fascia, counter top, doors	1	1	C	0	f	1	\N
391	2026-01-01T08:00:00	186	2	Varnish	\N	168	0	0	0.25	HU	24	0	100		1	1	C	0	f	1	\N
392	2026-01-01T08:00:00	186	5	Laminate	\N	168	0	0	0.25	HU	0	0	100	Glue formica to counter top	1	1	C	0	f	1	\N
393	2026-01-01T08:00:00	181	1	Attach to frame	\N	168	72	0	0.25	HU	0	0	100	Attach wheels and body to frame	1	1	C	0	f	1	\N
394	2026-01-01T08:00:00	180	4	Install electrical system	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
395	2026-01-01T08:00:00	181	2	Cut & attach siding	\N	168	24	0	1	HU	0	0	100	Cut aluminum to spec and attach to siding	1	1	C	0	f	1	\N
396	2026-01-01T08:00:00	190	3	Powder coat	\N	\N	0	0	0	HU	0	72	100		1	1	C	0	f	1	265
397	2026-01-01T08:00:00	190	4	Assemble	\N	168	0	0	1	HU	0	0	100	Assemble suspension, tongue, wire harness, plywood 	1	1	C	0	f	1	\N
398	2026-01-01T08:00:00	182	1	Attach to frame	\N	168	72	0	0.25	HU	0	0	100		1	1	C	0	f	1	\N
399	2026-01-01T08:00:00	182	2	Cut & attach siding	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
400	2026-01-01T08:00:00	182	3	Assemble	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
401	2026-01-01T08:00:00	181	3	Install cabinets	\N	168	24	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
402	2026-01-01T08:00:00	181	4	Install electrical system	\N	168	0	0	0.5	HU	0	0	100		1	1	C	0	f	1	\N
403	2026-01-01T08:00:00	180	5	Assemble	\N	168	0	0	1	HU	0	0	100		1	1	C	0	f	1	\N
\.
-- bom_rev: operations number by tens (10, 20, 30)
UPDATE s_product_operation SET "sequence" = "sequence" * 10;
-- bom_rev: child rows load in key order, and the views list them in that order, so the
-- keys are handed out again in _product_product_pk, "sequence" order (the same keys, in a different order)
WITH o AS (SELECT rpk, row_number() OVER (ORDER BY _product_product_pk, "sequence", rpk) rn FROM s_product_operation),
     k AS (SELECT rpk, row_number() OVER (ORDER BY rpk) rn FROM s_product_operation)
UPDATE s_product_operation s SET rpk = k.rpk FROM o JOIN k USING (rn) WHERE s.rpk = o.rpk;
-- bom_rev step 3: ProductOperation and BillOfMaterialItem.operation are gone in SupplyChain
-- 2.2.63. Operations now belong to a revision of a Routing, one per product that has them and
-- named after it, the way materials belong to a revision of a bill of material. The product
-- points at the routing, the revision is Active from the start of time, and it names the bill
-- of material its operations draw material from. An operation carries the keys of the lines it
-- consumes in "materials"; the teardrop data ties no material to an operation (every line's
-- operation was 0), so every list comes out empty, which is what it meant before
INSERT INTO routing (id, created, created_by, updated, updated_by, is_deleted, owner, etag, "name", description)
SELECT substr(md5('fbtd-rtg-'||p."number"),1,12), p.created, 'admin', p.created, 'admin', false, 'admin',
       substr(md5('fbtd-rtg-etag-'||p."number"),1,12), p."number", p.description
FROM product p
WHERE p._pk IN (SELECT b.b+s._product_product_pk FROM s_product_operation s CROSS JOIN _fbbase b);
UPDATE product p SET _routing_routing_pk = r._pk
FROM routing r WHERE r."name" = p."number";
INSERT INTO routing_revision (id, created, created_by, updated, updated_by, is_deleted,
                              _routing_routing_pk, revision, status, effective, expires,
                              _bill_of_material_bill_of_material_pk)
SELECT substr(md5('fbtd-rtgrev-'||r."name"),1,12), r.created, 'admin', r.created, 'admin', false,
       r._pk, coalesce(nullif(p.revision, ''), 'A'), 'A', DATE '1970-01-01', DATE '2100-12-31',
       p._bill_of_material_bill_of_material_pk
FROM routing r JOIN product p ON p._routing_routing_pk = r._pk;
INSERT INTO routing_revision_operation (_pk, id, created, created_by, updated, updated_by, is_deleted, "sequence", description, _machine_resource_machine_resource_pk, _labor_resource_labor_resource_pk, queue_time, setup_time, run_rate, run_unit, wait_time, move_time, "yield", instructions, machine_capacity, labor_capacity, transfer_batch_policy, transfer_batch_value, is_subcontract, batch_size, _service_service_pk, materials, _revision_routing_revision_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, s."sequence", s.description, (b.b+s._machine_resource_machine_resource_pk), (b.b+s._labor_resource_labor_resource_pk), s.queue_time, s.setup_time, s.run_rate, s.run_unit, s.wait_time, s.move_time, s."yield", s.instructions, s.machine_capacity, s.labor_capacity, s.transfer_batch_policy, s.transfer_batch_value, s.is_subcontract, s.batch_size, (b.b+s._service_service_pk), coalesce(m.keys, '[]'::json), rv._pk
FROM s_product_operation s CROSS JOIN _fbbase b
JOIN product p ON p._pk = b.b+s._product_product_pk
JOIN routing_revision rv ON rv._routing_routing_pk = p._routing_routing_pk
LEFT JOIN (SELECT mi._product_product_pk, mi.operation, json_agg(mi.line_key ORDER BY mi.rpk) AS keys
           FROM (SELECT s2._product_product_pk, s2.operation, s2.rpk,
                        substr(md5('fbtd-lk-'||(b2.b+s2.rpk)::text),1,12) AS line_key
                 FROM s_product_bill_of_material_item s2 CROSS JOIN _fbbase b2
                 WHERE s2.operation > 0) mi
           GROUP BY 1, 2) m ON m._product_product_pk = s._product_product_pk AND m.operation = s."sequence";

CREATE TEMP TABLE s_item_site (rpk bigint, created timestamptz, _item_item_pk bigint, _site_site_pk bigint, is_primary boolean, reorder_point numeric, safety_stock numeric, minimum_order_quantity numeric, maximum_order_quantity numeric, order_increment numeric, abc_class text, planning_policy text, lead_time integer, use_hard_allocations boolean, issue_method text) ON COMMIT DROP;
COPY s_item_site (rpk, created, _item_item_pk, _site_site_pk, is_primary, reorder_point, safety_stock, minimum_order_quantity, maximum_order_quantity, order_increment, abc_class, planning_policy, lead_time, use_hard_allocations, issue_method) FROM stdin;
404	2026-01-01T08:00:00	231	171	t	0	0	1	0	1		L	5	f	B
405	2026-01-01T08:00:00	197	171	t	0	0	8	0	8		L	14	f	B
406	2026-01-01T08:00:00	196	171	t	0	0	8	0	8		L	14	f	B
407	2026-01-01T08:00:00	232	171	t	0	0	1	0	1		L	14	f	B
408	2026-01-01T08:00:00	254	171	t	300	100	500	0	100		R	14	f	B
409	2026-01-01T08:00:00	235	171	t	0	0	1	0	1		L	14	f	B
410	2026-01-01T08:00:00	199	171	t	0	0	1	0	1		L	7	f	B
411	2026-01-01T08:00:00	189	171	t	0	0	1	0	1		M	14	f	B
412	2026-01-01T08:00:00	183	171	t	0	0	1	0	1		M	1	f	B
413	2026-01-01T08:00:00	225	171	t	0	0	1	0	1		L	14	f	B
414	2026-01-01T08:00:00	208	171	t	200	40	3	0	3		R	1	f	B
415	2026-01-01T08:00:00	187	171	t	0	0	1	0	1		M	1	f	B
416	2026-01-01T08:00:00	224	171	t	40	10	10	0	1		R	5	f	B
417	2026-01-01T08:00:00	201	171	t	0	0	1	0	1		L	14	f	B
418	2026-01-01T08:00:00	182	171	t	0	0	1	0	1		M	7	f	B
419	2026-01-01T08:00:00	190	171	t	0	0	1	0	1		M	14	f	B
420	2026-01-01T08:00:00	228	171	t	20	4	1	0	1		R	2	f	B
421	2026-01-01T08:00:00	247	171	t	300	60	1	90	30		R	14	f	B
422	2026-01-01T08:00:00	233	171	t	0	0	1	0	1		L	1	f	B
423	2026-01-01T08:00:00	212	171	t	0	0	1	0	1		L	14	f	B
424	2026-01-01T08:00:00	204	171	t	100	40	500	0	100		R	1	f	B
425	2026-01-01T08:00:00	198	171	t	0	0	1	0	1		L	7	f	B
426	2026-01-01T08:00:00	238	171	t	100	25	200	0	200		R	1	f	B
427	2026-01-01T08:00:00	239	171	t	100	25	200	0	200		R	1	f	B
428	2026-01-01T08:00:00	248	171	t	0	0	1	0	1		L	14	f	B
429	2026-01-01T08:00:00	234	171	t	0	0	1	0	1		L	1	f	B
430	2026-01-01T08:00:00	214	171	t	0	0	1	0	1		L	7	f	B
431	2026-01-01T08:00:00	180	171	t	0	0	1	0	1		M	7	f	B
432	2026-01-01T08:00:00	257	171	t	0	0	25	0	1		L	1	f	B
433	2026-01-01T08:00:00	227	171	t	0	0	1	90	1		L	20	f	B
434	2026-01-01T08:00:00	243	171	t	20	4	1	0	1		R	7	f	B
435	2026-01-01T08:00:00	226	171	t	0	0	1	90	1		L	20	f	B
436	2026-01-01T08:00:00	256	171	t	0	0	25	0	1		L	5	f	B
437	2026-01-01T08:00:00	262	171	t	200	40	4	0	4		R	1	f	B
438	2026-01-01T08:00:00	249	171	t	50	10	30	0	1		R	1	f	B
439	2026-01-01T08:00:00	236	171	t	500	80	1000	0	1000		R	1	f	B
440	2026-01-01T08:00:00	237	171	t	500	80	1000	0	1000		R	2	f	B
441	2026-01-01T08:00:00	205	171	t	50	20	10	0	10		R	1	f	B
442	2026-01-01T08:00:00	215	171	t	20	5	1	0	1		R	5	f	B
443	2026-01-01T08:00:00	223	171	t	50	10	1	0	1		R	5	f	B
444	2026-01-01T08:00:00	242	171	t	200	50	20	0	20		R	14	f	B
445	2026-01-01T08:00:00	250	171	t	10	2	20	0	2		R	5	f	B
446	2026-01-01T08:00:00	265	171	t	0	0	1	0	1		L	7	f	B
447	2026-01-01T08:00:00	245	171	t	40	10	1	0	1		R	7	f	B
448	2026-01-01T08:00:00	206	171	t	50	15	10	0	10		R	5	f	B
449	2026-01-01T08:00:00	255	171	t	0	0	25	0	1		L	1	f	B
450	2026-01-01T08:00:00	188	171	t	0	0	1	0	1		M	3	f	B
451	2026-01-01T08:00:00	202	171	t	0	0	8	0	8		L	14	f	B
452	2026-01-01T08:00:00	191	171	t	0	0	1	0	1		M	1	f	B
453	2026-01-01T08:00:00	220	171	t	0	0	1	0	1		L	14	f	B
454	2026-01-01T08:00:00	193	171	t	0	0	1	0	1		L	1	f	B
455	2026-01-01T08:00:00	263	171	t	50	5	30	0	1		R	1	f	B
456	2026-01-01T08:00:00	218	171	t	150	40	500	0	100		R	14	f	B
457	2026-01-01T08:00:00	222	171	t	0	0	1	0	1		L	14	f	B
458	2026-01-01T08:00:00	200	171	t	0	0	1	0	1		L	1	f	B
459	2026-01-01T08:00:00	259	171	t	200	50	24	0	24		R	1	f	B
460	2026-01-01T08:00:00	185	171	t	0	0	1	0	1		M	1	f	B
461	2026-01-01T08:00:00	246	171	t	0	0	1	0	1		L	14	f	B
462	2026-01-01T08:00:00	209	171	t	0	0	1	0	1		L	14	f	B
463	2026-01-01T08:00:00	221	171	t	20	5	1	0	1		R	20	f	B
464	2026-01-01T08:00:00	213	171	t	0	0	100	0	100		L	14	f	B
465	2026-01-01T08:00:00	229	171	t	0	0	72	0	1		L	1	f	B
466	2026-01-01T08:00:00	210	171	t	0	0	1	0	1		L	5	f	B
467	2026-01-01T08:00:00	192	171	t	0	0	1	0	1		M	1	f	B
468	2026-01-01T08:00:00	203	171	t	0	0	1	0	1		L	5	f	B
469	2026-01-01T08:00:00	195	171	t	20	2	10	0	1		R	7	f	B
470	2026-01-01T08:00:00	240	171	t	0	0	1	0	1		L	5	f	B
471	2026-01-01T08:00:00	216	171	t	100	25	100	0	25		R	1	f	B
472	2026-01-01T08:00:00	219	171	t	100	25	100	0	5		R	1	f	B
473	2026-01-01T08:00:00	211	171	t	0	0	1	0	1		L	5	f	B
474	2026-01-01T08:00:00	253	171	t	0	0	1	0	1		L	5	f	B
475	2026-01-01T08:00:00	207	171	t	10	3	10	0	1		R	1	f	B
476	2026-01-01T08:00:00	241	171	t	0	0	2	0	2		L	14	f	B
477	2026-01-01T08:00:00	260	171	t	200	50	24	0	24		R	1	f	B
478	2026-01-01T08:00:00	194	171	t	0	0	1	0	1		L	14	f	B
479	2026-01-01T08:00:00	252	171	t	0	0	1	0	1		L	5	f	B
480	2026-01-01T08:00:00	258	171	t	200	50	24	0	24		R	1	f	B
481	2026-01-01T08:00:00	261	171	t	200	50	24	0	24		R	1	f	B
482	2026-01-01T08:00:00	244	171	t	0	0	1	0	1		L	7	f	B
483	2026-01-01T08:00:00	217	171	t	50	10	10	0	10		R	1	f	B
484	2026-01-01T08:00:00	230	171	t	0	5	20	0	10		R	1	f	B
485	2026-01-01T08:00:00	184	171	t	0	0	1	0	1		M	5	f	B
486	2026-01-01T08:00:00	186	171	t	0	0	4	0	4		L	5	f	B
487	2026-01-01T08:00:00	181	171	t	0	0	1	0	1		M	10	f	B
488	2026-01-01T08:00:00	251	171	t	0	0	1	0	1		L	1	f	B
489	2026-01-01T08:00:00	264	171	t	0	0	1	0	1		L	1	f	B
\.
INSERT INTO item_site (_pk, id, created, created_by, updated, updated_by, is_deleted, _item_item_pk, _site_site_pk, is_primary, reorder_point, safety_stock, minimum_order_quantity, maximum_order_quantity, order_increment, abc_class, planning_policy, lead_time, use_hard_allocations, issue_method)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, (b.b+s._item_item_pk), (b.b+s._site_site_pk), s.is_primary, s.reorder_point, s.safety_stock, s.minimum_order_quantity, s.maximum_order_quantity, s.order_increment, s.abc_class, s.planning_policy, s.lead_time, s.use_hard_allocations, s.issue_method FROM s_item_site s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_supplier (rpk bigint, created timestamptz, _item_item_pk bigint, _supplier_supplier_pk bigint, is_primary boolean, _unit_item_unit_pk bigint, supplier_item text, manufacturer_item text, manufacturer text, supplier_description text, url text) ON COMMIT DROP;
COPY s_item_supplier (rpk, created, _item_item_pk, _supplier_supplier_pk, is_primary, _unit_item_unit_pk, supplier_item, manufacturer_item, manufacturer, supplier_description, url) FROM stdin;
514	2026-01-01T08:00:00	256	495	f	75	KE33JR				https://www.etrailer.com/Trailer-Tires-and-Wheels/Kenda/KE33JR.html
515	2026-01-01T08:00:00	232	513	f	75	FC04				https://teardroptrailerparts.com/product/driver-side-teardrop-rv-door-26-wide-x-36-wide/
517	2026-01-01T08:00:00	238	513	f	79	SC04				https://teardroptrailerparts.com/product/12-x-3-4-square-drive-stainless-steel-screws/
519	2026-01-01T08:00:00	231	492	f	75	17511-C1G	18511-C1G	Heng's		https://www.amazon.com/Hengs-17511-C1G-Escape-Hatch-Exit/dp/B0027XEKMW
521	2026-01-01T08:00:00	242	507	f	77	T12216				https://www.metalsdepot.com/steel-products/steel-square-tube
523	2026-01-01T08:00:00	193	501	f	75	1009743826	ACE-9503HD			https://www.homedepot.com/p/TruePower-Electrical-Duplex-Outlet-Receptacle-with-2-USBC-Power-Delivery-Ports-Total-36-Watt-ACE-9503HD/325360163
525	2026-01-01T08:00:00	201	513	f	75	HT14				https://teardroptrailerparts.com/product/flexible-offset-t-molding-6-length/
527	2026-01-01T08:00:00	254	513	f	77	DHS05				https://teardroptrailerparts.com/product/l-handle/
529	2026-01-01T08:00:00	255	495	f	75	AM31959				https://www.etrailer.com/Trailer-Tires-and-Wheels/Kenda/AM31959.html
530	2026-01-01T08:00:00	239	513	f	79	SC02				https://teardroptrailerparts.com/product/8-x-3-4-square-pan-stainless-steel-screws/
532	2026-01-01T08:00:00	248	513	f	79	HT22-01				https://teardroptrailerparts.com/product/mill-finish-trim-end-caps/
534	2026-01-01T08:00:00	233	513	f	76	FC20-01				
536	2026-01-01T08:00:00	245	495	f	75	CT-2001-Z				https://www.etrailer.com/Straight-Tongue-Trailer-Coupler/etrailer/CT-2001-Z.html
539	2026-01-01T08:00:00	234	513	f	75	FC03-FC04				https://teardroptrailerparts.com/product/driver-and-passenger-side-teardrop-rv-door-26-wide-x-36-wide/
541	2026-01-01T08:00:00	247	513	f	77	HT16				
544	2026-01-01T08:00:00	235	513	f	75	FC03				https://teardroptrailerparts.com/product/passenger-side-teardrop-rv-door-26-wide-x-36-wide/
546	2026-01-01T08:00:00	194	513	f	75	TA02				https://teardroptrailerparts.com/product/120-volt-15-amp-all-weather-male-receptacle/
548	2026-01-01T08:00:00	195	501	f	75	1004605170	AVT8-1002-BLK	Armor All		https://www.homedepot.com/p/Armor-All-ArmorAll-12-Volt-Power-Socket-with-Dual-USB-AVT8-1002-BLK/310679421
550	2026-01-01T08:00:00	197	513	f	75	HT11				https://teardroptrailerparts.com/product/aluminum-insert-5-8-leg-roof-edge-molding-93-length/
552	2026-01-01T08:00:00	225	513	f	75	HT06-1				https://teardroptrailerparts.com/product/offset-flat-hurricane-hinge/
554	2026-01-01T08:00:00	212	513	f	80	FN02				https://teardroptrailerparts.com/product/teardrop-vintage-aluminum-trailer-fenders-set-of-2/
556	2026-01-01T08:00:00	257	495	f	75	301639617				https://www.etrailer.com/Trailer-Tires-and-Wheels/Kenda/AM3S130.html
557	2026-01-01T08:00:00	202	513	f	75	HT09				https://teardroptrailerparts.com/product/mill-finish-aluminum-93-trim-edge-molding/
559	2026-01-01T08:00:00	243	495	f	80	ASR2000S02				https://www.etrailer.com/Trailer-Axles/Timbren/ASR2000S02.html
562	2026-01-01T08:00:00	204	513	f	78	SE01				https://teardroptrailerparts.com/product/30ft-roll-gray-butyl-tape-3-4-wide-x-1-8-thick/
567	2026-01-01T08:00:00	220	513	f	75	DL17				https://teardroptrailerparts.com/product/2-position-rear-galley-lid-latch-assembly/
569	2026-01-01T08:00:00	213	501	f	78	301639617	FLX-5010B	Gardner Bender		https://www.homedepot.com/p/Gardner-Bender-1-2-in-x-100-ft-Flex-Tubing-Black-FLX-5010B/301639617
571	2026-01-01T08:00:00	200	498	f	75	48040BWWM				https://harborsales.net/Home/ProductList.aspx?ProductTypeId=61
575	2026-01-01T08:00:00	199	498	f	75	48040CSA1S				https://harborsales.net/Home/ProductList.aspx?ProductTypeId=61&FilterProduct+Name=AlumaPlus
578	2026-01-01T08:00:00	198	498	f	75	48040BCA				https://harborsales.net/Home/ProductList.aspx?ProductTypeId=61&FilterProduct+Name=AlumaPlus
581	2026-01-01T08:00:00	217	501	f	79	602046	671255E	Everbilt		https://www.homedepot.com/p/Everbilt-1-2-1-1-4-in-Stainless-Steel-Hose-Clamp-6712595/202309385
583	2026-01-01T08:00:00	262	501	f	79	484801	PPC-1600UVB	Gardner Bender		https://www.homedepot.com/p/Gardner-Bender-Plastic-Clamps-Black-4-Pack-PPC-1600UVB/100148325
585	2026-01-01T08:00:00	203	495	f	75	 BRW47FR		Bright Way		https://www.etrailer.com/Battery/Bright-Way/BRW47FR.html
587	2026-01-01T08:00:00	219	501	f	78	1011607676	YXJ587850			https://www.homedepot.com/p/7-8-in-O-D-x-5-8-in-I-D-x-50-ft-Clear-PVC-Braided-Vinyl-Tube-YXJ587850/330223996
589	2026-01-01T08:00:00	218	501	f	79					https://www.homedepot.com/p/Orbit-1-4-in-High-Pressure-Clamp-10-Pack-67710/202937881
591	2026-01-01T08:00:00	211	495	f	75	EM42HR		Empire Faucets		https://www.etrailer.com/RV-Faucets/Empire-Faucets/EM42HR.html
593	2026-01-01T08:00:00	240	495	f	75	34413M1186		LaSalle		https://www.etrailer.com/RV-Sinks/LaSalle-Bristol/34413M1186.html
595	2026-01-01T08:00:00	205	501	f	76	1002793573		Everbilt		https://www.homedepot.com/p/Everbilt-35-mm-110-Degree-Full-Overlay-Cabinet-Hinge-1-Pair-2-Pieces-HC11SFE-NP-CP/303322100
597	2026-01-01T08:00:00	205	501	t	79	1002772988		Everbilt		https://www.homedepot.com/p/Everbilt-35-mm-110-Degree-Full-Overlay-Cabinet-Hinge-5-Pairs-10-Pieces-HC11SFE-NP-U1/303098510
599	2026-01-01T08:00:00	250	501	f	84	202057148	250231	Varathane		https://www.homedepot.com/p/Varathane-1-Gal-Clear-Satin-Water-Based-Exterior-Spar-Urethane-2-Pack-250231/202057148
601	2026-01-01T08:00:00	196	513	f	75	HT12				https://teardroptrailerparts.com/product/flat-trim-insert-molding-93-length/
603	2026-01-01T08:00:00	216	501	f	78	701873				https://www.homedepot.com/p/UDP-1-4-in-O-D-x-0-170-in-I-D-x-25-ft-Natural-Polyethylene-Tubing-T16007001/304185139
605	2026-01-01T08:00:00	226	501	f	75	1007975198		Falken		https://www.homedepot.com/p/Falken-Design-3-4-in-x-4-ft-x-8-ft-A2-Birch-Plywood-FALKENDESIGN-PW-Birch-A2-3-4-4896/319125070
607	2026-01-01T08:00:00	227	501	f	75	1007975190		Falken		https://www.homedepot.com/p/Falken-Design-3-8-in-x-4-ft-x-8-ft-B3-Birch-Plywood-FALKENDESIGN-PW-Birch-B3-3-8-4896/319125065
609	2026-01-01T08:00:00	229	501	f	75	https://www.homedepot.com/p/15-32-in-x-4-ft-x-8-ft-3-Ply-RTD-Sheathing-132411/100067329				https://www.homedepot.com/p/15-32-in-x-4-ft-x-8-ft-3-Ply-RTD-Sheathing-132411/100067329
612	2026-01-01T08:00:00	244	504	f	75	IWT004				https://ironman4x4america.com/storage-systems/50l-roof-rack-water-tank-with-barbed-outlet-13-gal/
614	2026-01-01T08:00:00	210	495	f	75	A01-2012VP		Valterra		https://www.etrailer.com/RV-Showers-and-Tubs/Valterra/A01-2012VP.html
616	2026-01-01T08:00:00	253	495	f	75	P25201				https://www.etrailer.com/RV-Water-Pump/HydroMax/P25201.html
618	2026-01-01T08:00:00	223	495	f	75					https://www.etrailer.com/Trailer-Lights/Optronics/MCL44AB1.html
620	2026-01-01T08:00:00	207	501	f	85	1001575403				https://www.homedepot.com/p/TrafficMaster-Hot-Shot-II-Tuscan-Beige-12-ft-Wide-x-Cut-to-Length-16-oz-SD-Polyester-Texture-Carpet-H2004-402-1200-AB/205038231
622	2026-01-01T08:00:00	208	501	f	79	607942		Everbilt		https://www.homedepot.com/p/Everbilt-5-16-in-x-3-in-Black-Carriage-Bolt-3-per-Pack-18095/202034225
624	2026-01-01T08:00:00	263	501	f	75	160954	160954			https://www.homedepot.com/p/1-in-x-2-in-x-8-ft-Furring-Strip-Board-160954/100009348
627	2026-01-01T08:00:00	260	501	f	79	710797	207-1203R24	Cerrowire		https://www.homedepot.com/p/Cerrowire-24-ft-16-Gauge-Red-Stranded-Primary-Wire-207-1203R24/202206417
629	2026-01-01T08:00:00	261	501	f	79	710802	207-1202R24	Cerrowire		https://www.homedepot.com/p/Cerrowire-24-ft-16-Gauge-White-Stranded-Primary-Wire-207-1202R24/202206416
631	2026-01-01T08:00:00	259	501	f	79	710783	207-1205R24	Cerrowire		https://www.homedepot.com/p/Cerrowire-24-ft-16-Gauge-Green-Stranded-Primary-Wire-207-1205R24/202206419
632	2026-01-01T08:00:00	241	513	f	76	SJ-01				https://teardroptrailerparts.com/product/trailer-stabilizer-jacks-pair/
634	2026-01-01T08:00:00	246	495	f	75	F141132		Fulton		https://www.etrailer.com/Trailer-Jack/Fulton/F141132.html
636	2026-01-01T08:00:00	249	501	f	78	381874	150553557-32	Future Foam		https://www.homedepot.com/p/FUTURE-FOAM-Contractor-3-8-in-Thick-5-lb-Density-Carpet-Cushion-150553557-32/202601407
638	2026-01-01T08:00:00	258	501	f	79	710914	207-1201R24	Cerrowire		https://www.homedepot.com/p/Cerrowire-24-ft-16-Gauge-Black-Stranded-Primary-Wire-207-1201R24/202206415
640	2026-01-01T08:00:00	215	495	f	75	C63CR		Curt		https://www.etrailer.com/Flat-Tow-Wiring-Harness/CURT/C63CR.html
642	2026-01-01T08:00:00	221	495	f	75	RVIL21		Optronics		https://www.etrailer.com/RV-Interior-Lights/Optronics/RVIL21.html
644	2026-01-01T08:00:00	214	501	f	75	1007702998	037091258408000	Formica		https://www.homedepot.com/p/FORMICA-4-ft-x-8-ft-Laminate-Sheet-in-Burnished-Iron-with-Matte-Finish-037091258408000/319956650
646	2026-01-01T08:00:00	224	513	f	75	LT29				https://teardroptrailerparts.com/product/led-tail-light-stop-and-turn-signal-clear-lens-red-light/
648	2026-01-01T08:00:00	222	513	f	75	LT08				https://teardroptrailerparts.com/product/led-8-black-porch-light/
650	2026-01-01T08:00:00	252	495	f	75	A01-0178LFVP		Valterra		https://www.etrailer.com/RV-Water-Inlets/Valterra/A01-0178LFVP.html
652	2026-01-01T08:00:00	230	501	f	75	312940	PVC071000600			https://www.homedepot.com/p/Charlotte-Pipe-1-1-4-in-x-10-ft-PVC-DWV-Sch-40-Pipe-PVC071000600/100348481
655	2026-01-01T08:00:00	228	501	f	75	833096				https://www.homedepot.com/p/1-8-in-x-4-ft-x-8-ft-Utility-Panel-Actual-0-106-in-x-48-in-x-96-in-833096/100543684
657	2026-01-01T08:00:00	209	513	f	75					https://teardroptrailerparts.com/product/dc-power-control-center/
659	2026-01-01T08:00:00	206	501	f	79	305755460	P29523K-WCN-B			https://www.homedepot.com/p/Liberty-Essentials-1-3-16-in-30-mm-Traditional-Warm-Chestnut-Round-Cabinet-Knobs-10-Pack-P29523K-WCN-B/305755460
661	2026-01-01T08:00:00	251	498	f	75	48040BWWM				https://harborsales.net/Home/ProductList.aspx?ProductTypeId=61
665	2026-01-01T08:00:00	251	492	f	75	B0725CXBR9				https://www.amazon.com/VViViD-Gloss-Liquid-Metal-Adhesive/dp/B0725CXBR9
667	2026-01-01T08:00:00	265	510	t	75	P-COAT-BLK				
\.
INSERT INTO item_supplier (_pk, id, created, created_by, updated, updated_by, is_deleted, _item_item_pk, _supplier_supplier_pk, is_primary, _unit_item_unit_pk, supplier_item, manufacturer_item, manufacturer, supplier_description, url)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, (b.b+s._item_item_pk), (b.b+s._supplier_supplier_pk), s.is_primary, (b.b+s._unit_item_unit_pk), s.supplier_item, s.manufacturer_item, s.manufacturer, s.supplier_description, s.url FROM s_item_supplier s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_supplier_price (rpk bigint, created timestamptz, _item_supplier_item_supplier_pk bigint, quantity numeric, price numeric) ON COMMIT DROP;
COPY s_item_supplier_price (rpk, created, _item_supplier_item_supplier_pk, quantity, price) FROM stdin;
516	2026-01-01T08:00:00	515	1	445.8
518	2026-01-01T08:00:00	517	1	9.5
520	2026-01-01T08:00:00	519	1	44
522	2026-01-01T08:00:00	521	20	0.361
524	2026-01-01T08:00:00	523	1	27.07
526	2026-01-01T08:00:00	525	1	27.5
528	2026-01-01T08:00:00	527	10	2.39
531	2026-01-01T08:00:00	530	1	9.25
533	2026-01-01T08:00:00	532	1	22
535	2026-01-01T08:00:00	534	1	12.95
537	2026-01-01T08:00:00	536	1	24.77
538	2026-01-01T08:00:00	536	10	20
540	2026-01-01T08:00:00	539	1	876.95
542	2026-01-01T08:00:00	541	50	0.359
543	2026-01-01T08:00:00	541	100	0.2395
545	2026-01-01T08:00:00	544	1	435.8
547	2026-01-01T08:00:00	546	1	26.99
549	2026-01-01T08:00:00	548	1	14.99
551	2026-01-01T08:00:00	550	1	14.85
553	2026-01-01T08:00:00	552	1	81
555	2026-01-01T08:00:00	554	1	115.95
558	2026-01-01T08:00:00	557	1	13.5
560	2026-01-01T08:00:00	559	1	753.71
561	2026-01-01T08:00:00	559	10	500
563	2026-01-01T08:00:00	562	1	11.7
564	2026-01-01T08:00:00	562	2	11.35
565	2026-01-01T08:00:00	562	4	9.425
566	2026-01-01T08:00:00	562	5	8.94
568	2026-01-01T08:00:00	567	1	74.95
570	2026-01-01T08:00:00	569	1	44.59
572	2026-01-01T08:00:00	571	5	71.96
573	2026-01-01T08:00:00	571	10	70.46
574	2026-01-01T08:00:00	571	1	74.96
576	2026-01-01T08:00:00	575	5	101.49
577	2026-01-01T08:00:00	575	1	112.58
579	2026-01-01T08:00:00	578	1	190.53
580	2026-01-01T08:00:00	578	5	171.64
582	2026-01-01T08:00:00	581	1	17.98
584	2026-01-01T08:00:00	583	1	2.68
586	2026-01-01T08:00:00	585	1	72.72
588	2026-01-01T08:00:00	587	1	44.99
590	2026-01-01T08:00:00	589	1	1.42
592	2026-01-01T08:00:00	591	1	98.5
594	2026-01-01T08:00:00	593	1	156.44
596	2026-01-01T08:00:00	595	1	6.93
598	2026-01-01T08:00:00	597	1	31.93
600	2026-01-01T08:00:00	599	1	108.93
602	2026-01-01T08:00:00	601	1	14.85
604	2026-01-01T08:00:00	603	1	5
606	2026-01-01T08:00:00	605	1	158
608	2026-01-01T08:00:00	607	1	119
610	2026-01-01T08:00:00	609	1	27.8
611	2026-01-01T08:00:00	609	72	25.02
613	2026-01-01T08:00:00	612	1	229
615	2026-01-01T08:00:00	614	1	17.15
617	2026-01-01T08:00:00	616	1	90.68
619	2026-01-01T08:00:00	618	1	7.45
621	2026-01-01T08:00:00	620	1	8.79
623	2026-01-01T08:00:00	622	1	6
625	2026-01-01T08:00:00	624	1	1.67
626	2026-01-01T08:00:00	624	30	1.42
628	2026-01-01T08:00:00	627	1	6.75
630	2026-01-01T08:00:00	629	1	6.75
633	2026-01-01T08:00:00	632	1	34.95
635	2026-01-01T08:00:00	634	1	158.77
637	2026-01-01T08:00:00	636	1	80.28
639	2026-01-01T08:00:00	638	1	6.75
641	2026-01-01T08:00:00	640	1	69.83
643	2026-01-01T08:00:00	642	1	12.12
645	2026-01-01T08:00:00	644	1	71.3
647	2026-01-01T08:00:00	646	1	28.98
649	2026-01-01T08:00:00	648	1	35.95
651	2026-01-01T08:00:00	650	1	27.91
653	2026-01-01T08:00:00	652	1	11.82
654	2026-01-01T08:00:00	652	10	8.27
656	2026-01-01T08:00:00	655	1	19.98
658	2026-01-01T08:00:00	657	1	58
660	2026-01-01T08:00:00	659	1	13.88
662	2026-01-01T08:00:00	661	1	74.96
663	2026-01-01T08:00:00	661	5	71.96
664	2026-01-01T08:00:00	661	10	70.46
666	2026-01-01T08:00:00	665	1	59.99
\.
INSERT INTO item_supplier_price (_pk, id, created, created_by, updated, updated_by, is_deleted, _item_supplier_item_supplier_pk, quantity, price)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, (b.b+s._item_supplier_item_supplier_pk), s.quantity, ROW(s.price,'USD',NULL,s.price)::mono FROM s_item_supplier_price s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_item_conversion (rpk bigint, created timestamptz, _item_item_pk bigint, ratio numeric, _from_unit_item_unit_pk bigint, _to_unit_item_unit_pk bigint) ON COMMIT DROP;
COPY s_item_conversion (rpk, created, _item_item_pk, ratio, _from_unit_item_unit_pk, _to_unit_item_unit_pk) FROM stdin;
668	2026-01-01T08:00:00	196	8	77	75
669	2026-01-01T08:00:00	201	6	77	75
670	2026-01-01T08:00:00	202	8	77	75
671	2026-01-01T08:00:00	204	30	77	78
672	2026-01-01T08:00:00	248	10	75	79
673	2026-01-01T08:00:00	239	8	75	79
674	2026-01-01T08:00:00	238	8	75	79
675	2026-01-01T08:00:00	197	8	77	75
676	2026-01-01T08:00:00	213	100	77	78
677	2026-01-01T08:00:00	205	10	75	79
678	2026-01-01T08:00:00	219	50	77	78
679	2026-01-01T08:00:00	250	2	81	84
680	2026-01-01T08:00:00	216	25	77	78
681	2026-01-01T08:00:00	218	10	75	79
682	2026-01-01T08:00:00	217	10	75	79
683	2026-01-01T08:00:00	208	3	75	79
684	2026-01-01T08:00:00	262	4	75	79
685	2026-01-01T08:00:00	260	24	77	79
686	2026-01-01T08:00:00	261	24	77	79
687	2026-01-01T08:00:00	259	24	77	79
688	2026-01-01T08:00:00	249	270	86	78
689	2026-01-01T08:00:00	230	10	77	75
690	2026-01-01T08:00:00	206	10	75	79
691	2026-01-01T08:00:00	258	24	77	79
\.
INSERT INTO item_conversion (_pk, id, created, created_by, updated, updated_by, is_deleted, _item_item_pk, ratio, _from_unit_item_unit_pk, _to_unit_item_unit_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, (b.b+s._item_item_pk), s.ratio, (b.b+s._from_unit_item_unit_pk), (b.b+s._to_unit_item_unit_pk) FROM s_item_conversion s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_proposed_cost (rpk bigint, created timestamptz, _item_item_pk bigint, status text, material_cost numeric, labor_cost numeric, service_cost numeric, overhead_cost numeric, total_cost numeric) ON COMMIT DROP;
COPY s_proposed_cost (rpk, created, _item_item_pk, status, material_cost, labor_cost, service_cost, overhead_cost, total_cost) FROM stdin;
692	2026-01-01T08:00:00	190	U	557.96	85	100	0	742.96
693	2026-01-01T08:00:00	186	U	85.24	57.5	0	10	152.74
694	2026-01-01T08:00:00	189	U	614.48	95	0	15	724.48
695	2026-01-01T08:00:00	184	U	85	30	0	5	120
696	2026-01-01T08:00:00	181	U	5694.86499976	337.5	100	20	6152.36499976
697	2026-01-01T08:00:00	183	U	1443.515	0	0	0	1443.515
698	2026-01-01T08:00:00	191	U	673.96	85	100	0	858.96
699	2026-01-01T08:00:00	185	U	188	0	0	0	188
700	2026-01-01T08:00:00	192	U	267.1	0	0	0	267.1
701	2026-01-01T08:00:00	182	U	2507.475	152.5	100	0	2759.975
702	2026-01-01T08:00:00	180	U	3524.955	322.5	100	20	3967.455
703	2026-01-01T08:00:00	181	U	4012.055	337.5	100	20	4469.555
704	2026-01-01T08:00:00	187	U	131	0	0	0	131
705	2026-01-01T08:00:00	190	U	532.96	85	100	0	717.96
706	2026-01-01T08:00:00	182	U	2590.475	152.5	100	0	2842.975
707	2026-01-01T08:00:00	186	U	115.24	57.5	0	10	182.74
708	2026-01-01T08:00:00	188	U	166.75	0	0	0	166.75
709	2026-01-01T08:00:00	192	U	617.7	0	0	0	617.7
710	2026-01-01T08:00:00	182	U	2642.87499976	152.5	100	0	2895.37499976
711	2026-01-01T08:00:00	180	U	4857.16499976	322.5	100	20	5299.66499976
712	2026-01-01T08:00:00	183	U	1592.51499976	0	0	0	1592.51499976
713	2026-01-01T08:00:00	191	U	925.56	85	100	0	1110.56
714	2026-01-01T08:00:00	190	U	563.56	85	100	0	748.56
715	2026-01-01T08:00:00	191	U	695.56	85	100	0	880.56
716	2026-01-01T08:00:00	185	U	1322.56	0	0	0	1322.56
717	2026-01-01T08:00:00	183	U	1401.515	0	0	0	1401.515
718	2026-01-01T08:00:00	191	U	648.96	85	100	0	833.96
719	2026-01-01T08:00:00	181	U	2612.755	337.5	100	20	3070.255
720	2026-01-01T08:00:00	180	U	2992.755	322.5	100	20	3435.255
721	2026-01-01T08:00:00	188	U	106.75	0	0	0	106.75
722	2026-01-01T08:00:00	187	U	181	0	0	0	181
723	2026-01-01T08:00:00	186	U	4.64	57.5	0	10	72.14
724	2026-01-01T08:00:00	189	U	4.88	95	0	15	114.88
725	2026-01-01T08:00:00	184	U	4.4	30	0	5	39.4
726	2026-01-01T08:00:00	185	U	113	0	0	0	113
727	2026-01-01T08:00:00	234	U	917.5	0	0	0	917.5
728	2026-01-01T08:00:00	189	U	646.73	95	0	15	756.73
729	2026-01-01T08:00:00	184	U	115	30	0	5	150
730	2026-01-01T08:00:00	183	U	1557.31499976	0	0	0	1557.31499976
731	2026-01-01T08:00:00	182	U	2908.07499976	152.5	100	0	3160.57499976
732	2026-01-01T08:00:00	180	U	5279.38999976	322.5	100	20	5721.88999976
733	2026-01-01T08:00:00	181	U	6181.36499976	337.5	100	20	6638.86499976
734	2026-01-01T08:00:00	190	U	633.56	85	100	0	818.56
735	2026-01-01T08:00:00	186	U	134.665	57.5	0	10	202.165
736	2026-01-01T08:00:00	188	U	176.75	0	0	0	176.75
737	2026-01-01T08:00:00	189	U	696.155	95	0	15	806.155
738	2026-01-01T08:00:00	184	U	116.6	30	0	5	151.6
739	2026-01-01T08:00:00	185	U	1428.56	0	0	0	1428.56
740	2026-01-01T08:00:00	192	U	646.975	0	0	0	646.975
741	2026-01-01T08:00:00	187	U	141	0	0	0	141
742	2026-01-01T08:00:00	180	A	5229.38999976	322.5	100	20	5671.88999976
743	2026-01-01T08:00:00	180	U	5339.38999976	322.5	100	20	5781.88999976
744	2026-01-01T08:00:00	181	U	6251.36499976	337.5	100	20	6708.86499976
\.
INSERT INTO proposed_cost (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, _item_item_pk, status, material_cost, labor_cost, service_cost, overhead_cost, total_cost)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), (b.b+s._item_item_pk), s.status, ROW(s.material_cost,'USD',NULL,s.material_cost)::mono, ROW(s.labor_cost,'USD',NULL,s.labor_cost)::mono, ROW(s.service_cost,'USD',NULL,s.service_cost)::mono, ROW(s.overhead_cost,'USD',NULL,s.overhead_cost)::mono, ROW(s.total_cost,'USD',NULL,s.total_cost)::mono FROM s_proposed_cost s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_supplier (rpk bigint, created timestamptz, "number" text, name text, is_active boolean, _contact_contact_pk bigint, _terms_terms_pk bigint, _currency_currency_pk text, _ship_method_ship_method_pk bigint, score integer, tax_exempt boolean, account_number text, _address_address_pk bigint) ON COMMIT DROP;
COPY s_supplier (rpk, created, "number", name, is_active, _contact_contact_pk, _terms_terms_pk, _currency_currency_pk, _ship_method_ship_method_pk, score, tax_exempt, account_number, _address_address_pk) FROM stdin;
492	2026-01-01T08:00:00	AMAZON	Amazon	t	491	162	USD	165	0	t		490
495	2026-01-01T08:00:00	ETRAILER	eTrailer dot com	t	494	162	USD	165	0	t		493
498	2026-01-01T08:00:00	HARBOR	Harbor	t	497	162	USD	165	0	t		496
501	2026-01-01T08:00:00	HOMDEP	Home Depot	t	500	162	USD	165	0	t		499
504	2026-01-01T08:00:00	IRONMAN	Ironman America	t	503	162	USD	165	0	t		502
507	2026-01-01T08:00:00	METDEP	Metals Depot	t	506	162	USD	165	0	t		505
510	2026-01-01T08:00:00	TIDEWATER	Tidewater Coatings	t	509	163	USD	165	0	t		508
513	2026-01-01T08:00:00	VINTECH	Teardrop trailer parts dot com	t	512	162	USD	165	0	t		511
\.
INSERT INTO supplier (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, "number", name, is_active, _contact_contact_pk, _terms_terms_pk, _currency_currency_pk, _ship_method_ship_method_pk, score, tax_exempt, account_number, _address_address_pk)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s."number", s.name, s.is_active, (b.b+s._contact_contact_pk), (b.b+s._terms_terms_pk), (SELECT r._pk FROM ONLY currency r WHERE r.code = s._currency_currency_pk), (b.b+s._ship_method_ship_method_pk), s.score, s.tax_exempt, s.account_number, (b.b+s._address_address_pk) FROM s_supplier s CROSS JOIN _fbbase b;

CREATE TEMP TABLE s_customer (rpk bigint, created timestamptz, "number" text, name text, is_active boolean, _contact_contact_pk bigint, _bill_to_address_pk bigint, _terms_terms_pk bigint, _currency_currency_pk text, credit_status text, bill_to_is_shipto boolean, _ship_to_address_pk bigint, _site_site_pk bigint, _ship_method_ship_method_pk bigint, discount numeric, taxable boolean, _category_customer_category_pk bigint, notes text, tax_id text) ON COMMIT DROP;
COPY s_customer (rpk, created, "number", name, is_active, _contact_contact_pk, _bill_to_address_pk, _terms_terms_pk, _currency_currency_pk, credit_status, bill_to_is_shipto, _ship_to_address_pk, _site_site_pk, _ship_method_ship_method_pk, discount, taxable, _category_customer_category_pk, notes, tax_id) FROM stdin;
747	2026-01-01T08:00:00	MICRORV	Micro RV	t	746	745	163	USD	G	t	745	171	167	30	f	105		
750	2026-01-01T08:00:00	MESATRAIL	Mesa Trail RV	t	749	748	163	USD	G	t	748	171	167	30	f	105		
753	2026-01-01T08:00:00	LAKESHORE	Lakeshore Campers	t	752	751	163	USD	G	t	751	171	167	25	f	105		
756	2026-01-01T08:00:00	HIGHDESERT	High Desert RV Sales	t	755	754	163	USD	G	t	754	171	167	25	f	105		
759	2026-01-01T08:00:00	BLUERIDGE	Blue Ridge Outfitters	t	758	757	163	USD	G	t	757	171	167	20	f	105		
762	2026-01-01T08:00:00	PINECREST	Pinecrest RV Center	t	761	760	163	USD	G	t	760	171	167	20	f	105		
765	2026-01-01T08:00:00	ONLINE	Online direct	t	764	763	164	USD	G	t	763	171	165	0	f	106		
768	2026-01-01T08:00:00	ATAYLOR	Avery Taylor	t	767	766	164	USD	G	t	766	171	167	0	f	106		
771	2026-01-01T08:00:00	JDOE	John Doe	t	770	769	162	USD	G	t	769	171	165	0	f	106		
\.
INSERT INTO customer (_pk, id, created, created_by, updated, updated_by, is_deleted, owner, etag, "number", name, is_active, _contact_contact_pk, _bill_to_address_pk, _terms_terms_pk, _currency_currency_pk, credit_status, bill_to_is_shipto, _ship_to_address_pk, _site_site_pk, _ship_method_ship_method_pk, discount, taxable, _category_customer_category_pk, notes, tax_id)
SELECT b.b+s.rpk, substr(md5('fbtd'||(b.b+s.rpk)::text),1,12), (s.created + make_interval(days => b.shift)), 'admin', (s.created + make_interval(days => b.shift)), 'admin', false, 'admin', substr(md5('etg'||(b.b+s.rpk)::text),1,12), s."number", s.name, s.is_active, (b.b+s._contact_contact_pk), (b.b+s._bill_to_address_pk), (b.b+s._terms_terms_pk), (SELECT r._pk FROM ONLY currency r WHERE r.code = s._currency_currency_pk), s.credit_status, s.bill_to_is_shipto, (b.b+s._ship_to_address_pk), (b.b+s._site_site_pk), (b.b+s._ship_method_ship_method_pk), s.discount, s.taxable, (b.b+s._category_customer_category_pk), s.notes, s.tax_id FROM s_customer s CROSS JOIN _fbbase b;


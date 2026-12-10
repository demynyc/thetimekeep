# The Time Keep: client, seller and inventory system plan

Draft for review, updated December 10, 2026 with the owner's first answers (see the end of this file).

## Summary and recommended stack

One web app with one database runs all three jobs: client service tracking, band seller consignment, and the owner's inventory. Everyone signs in with email and password, and each role only sees its own data. The current site at thetimekeep.com runs on Shopify, so this system sits beside it as a separate portal (for example portal.thetimekeep.com) and can link into the store later.

| Piece | Recommendation | Why | Cost |
| --- | --- | --- | --- |
| Database and logins | [Supabase](https://supabase.com/pricing) (hosted Postgres with built-in email/password auth and per-row security) | Real relational database, logins included, rules enforced in the database itself so a seller can never read another seller's numbers | Free to build and test. Pro is $25/month once live, because free projects pause after 1 week without use and have no automatic backups |
| Web app | Next.js (React), works on phone and desktop | Same tech the redesigned website can use later, so the two connect easily | Free to start on Vercel or Netlify; about $20/month if the host requires a paid plan for business use |
| Code | This GitHub repository | Version history, and the owner can review plans and changes | Free |
| Email notices | Supabase's built-in email at first, then a sender such as Resend | "Your watch is ready" emails and password resets | Free at this volume |

Expected running cost: $0 while building, then about $25 to $45 a month. Nothing gets bought or signed up for without the owner's OK.

Shopify and Whatnot sync (confirmed): Shopify is the hub for retail sales. Whatnot's official [Shopify integration](https://help.whatnot.com/hc/en-us/articles/44650692889997-Shopify-x-Whatnot-Integration) already syncs products, stock and orders between Whatnot and Shopify, so the portal only needs to sync with Shopify. A sale on Whatnot reaches Shopify, then lowers stock in the portal. Store customer accounts can also be matched to service clients.

## Roles and logins

Four roles share one login page; what a person sees after signing in depends on their role.

| Role | Who | Can see and do |
| --- | --- | --- |
| Owner (admin) | The owner | Everything: all clients, all service tickets, all sellers and balances, full inventory with costs, reports, user management |
| Staff | One staff person to start | Service tickets and inventory counts; no costs, payouts or seller balances unless the owner allows it |
| Client | People who bring in a watch | Only their own watches and tickets: stage, estimate, photos, messages; approve or decline an estimate; update their contact details |
| Band seller | People the owner gives bands to | Only their own consignments: what they hold, what they reported sold, what they owe or are owed; report new sales and returns |

Login details:

- Email and password, with "forgot password" by email.
- The owner creates seller accounts by invitation; sellers log in from a link on the website.
- Clients get their login once their watch arrives: opening a ticket emails them an invite. There is no online service request before they ship it in.
- One person can hold two roles (a seller who also brings in a watch).
- Every change is logged with who did it and when, so disputes about counts can be settled.

## Client portal

When a client logs in they see, each in its own box: client ID, name, email, phone, shipping address, the watches linked to their account and how many, total billed, paid, and balance due. Store credit shows only when they have some. Each watch shows its status, the photos the owner uploads on arrival and during the work, the estimate with Approve and Decline, the service summary, messages with the shop, and tracking once it ships.

## Client accounts (owner view)

Every client has an account the owner can open from the Clients page. Each item sits in its own box:

- Client ID (for example CL-1001), phone, email, and default shipping address.
- Every watch linked to the account, with its repair stage, plus watches bought from the shop or traded in.
- Store credit: credit given for a trade-in or as goodwill, used later on a repair or a watch. Each entry shows date, amount, reason and note, and the balance is always visible.
- Balance: every charge (diagnostic fee, repair, shipping) with paid or due, the outstanding balance, and the total paid all time.

Clients see their own client ID, store credit and balance due when they log in.

## Watches

Every client watch that comes in for service gets its own record and ID, starting at TK0001. An "All watches" page lists every one, with search and filters. Watches the shop owns or sells are out of scope for now; the database can add them later without changes.

A service watch's page shows, each in its own box: watch ID, date received, client, brand, model, type (automatic, quartz or mechanical), caliber, reference, lug size, serial and how it came in. There is no promised or estimated ready date anywhere; the client only sees dates once the watch ships. Below that:

- Cost: labor, parts (added up from the parts assigned to the watch), total, a discount field, and the final amount due, marked paid or unpaid.
- Shipping: carrier, shipping service, tracking number, date shipped.
- Status: Intake, Inspected, Diagnosed, In service, Waiting for parts, Completed, Shipped.
- Service summary.
- Parts for this watch: each part ordered for it links to its order record (supplier, order number, date ordered, expected and received dates, price, quantity, shipping, tracking).
- Parts available for this watch: parts in stock that match its caliber or lug size, with a button to assign one or order it.

## Labels and scanning

Each band, part bag and watch can carry a printed QR label. Scanning it with a phone camera opens the item with one-tap actions: mark sold (Whatnot, Shopify or in person), put a band on a watch, use a part on a repair, or confirm a count.

Bands that leave home stock are recorded as sold on Whatnot, sold on Shopify, sold in person, put on a watch (linked to that watch's ID), or damaged. Once Shopify is connected, Whatnot and Shopify sales record themselves.

## Client watch service tracking

All service is by mail: clients ship their watch in, and the shop ships it back insured with tracking. Each watch that arrives gets a service ticket with a ticket number, and the client follows it through these stages from their phone:

1. Intake: watch arrived by mail, gets its watch ID, inbound tracking saved, arrival photos taken.
2. Inspected: owner looks it over and notes condition.
3. Diagnosed: service summary and price sent; the client approves or declines online.
4. In service.
5. Waiting for parts: shows which part was ordered and when it's expected.
6. Completed: work and tests done.
7. Shipped: carrier, shipping service, tracking number and date shipped shown to the client with a Track package button, and emailed to them. The 6-month warranty starts on delivery.

Side exits: declined (shipped back unrepaired, after paying the diagnostic fee and return shipping) and on hold (waiting on the client).

Shop rules: all repairs are done in-house, a diagnostic fee is charged on every ticket, every repair carries a 6-month warranty from delivery, and clients get updates by email only (no text messages).

What the ticket records:

- Watch: brand, model, reference number, serial number, movement (quartz, automatic, manual), case material and size, dial and strap, photos on arrival, condition notes (scratches, cracked crystal, missing links), accessories left (box, papers, extra links).
- Work: services requested (battery, full service, crystal, strap, polish, pressure test), technician notes, parts used (pulled from inventory automatically), labor hours.
- Shipping: how it arrived (carrier, inbound tracking), return address, return carrier and service, return tracking number, shipping charge, insured value, shipped and delivered dates.
- Money: diagnostic fee, shipping charge, estimate, approved amount, deposit, final price, paid or unpaid, payment method.
- Dates: received, completed, shipped, delivered, warranty end (6 months after delivery).
- Messages: a running thread between the client and the shop, plus an email when the stage changes.
- History: every stage change with time and who made it.

## Band seller consignment

Only bands go to sellers. Each seller pays a fixed price per band sold, sales count as soon as they are reported, and sellers settle up once a month. Launch size: 4 sellers with about 100 bands each, so about 400 bands out at once.

The seller's balance is always: bands given, minus bands sold, minus bands returned, equals bands still out. Money: bands sold times the fixed price, minus what they already paid, equals what they owe.

How it works day to day:

1. Owner hands out bands: picks the seller and the bands (model, color, width, material, quantity), and the system records the date, the fixed price the seller owes per band, and the suggested retail price. Those bands leave band inventory and show as "out with seller".
2. Seller reports sales: logs in, picks the band from their list, enters quantity, sale price, sale date, and optionally the channel (in person, Instagram, Whatnot, eBay) and buyer name.
3. Sales count right away. The owner can flag a sale as disputed if something looks wrong.
4. Monthly settle-up: on the 1st, each seller gets a statement for last month (bands sold, amount due). Their payment is logged (amount, date, method such as cash, Zelle, Venmo) and the statement is marked paid.
5. Returns: unsold or damaged bands come back and go into inventory (or into a "damaged" bin).
6. Monthly count: the owner can ask a seller to confirm what they still hold, to catch missing bands.

What the owner sees:

- Per seller, each in its own box: bands given, on hand, sold, returned, owed all time, paid all time, balance due (outstanding), sold this month, sell-through rate.
- Per band model and color: how many sit in stock, how many are out with sellers, which sellers sell it fastest.
- A printable statement per seller per month.

What a seller sees: their bands on hand, their sales history, what they owe, their payments, and a statement.

## Inventory

Inventory is owner-only and tracks three kinds of stock, each by product and then by variant (color, size, material), with a running count that changes only through logged movements.

| Kind | Tracked by | Examples of fields |
| --- | --- | --- |
| Watches | One record per watch (each is unique) | Brand, model, reference, serial, year, movement, case size and material, dial color, strap or bracelet, condition grade, box and papers, purchase price, source, asking price, status (in stock, in repair, listed on Shopify, on hold, sold), photos |
| Parts | Product and variant with a quantity | Part type (battery, crystal, crown, stem, gasket, spring bar, clasp, movement, hands, dial), compatible movement or models (for example battery 371 or SR920SW), size, supplier, supplier part number, unit cost, quantity, reorder level |
| Bands | Product and variant with a quantity | Model or style, color, lug width (18, 20, 22 mm), length, material (Italian leather, rubber, steel, NATO), buckle color, stitching color, unit cost, retail price, quantity in shop, quantity out with sellers |

Common to all stock:

- SKU and optional barcode or QR label, so items can be scanned with a phone.
- Location: stock is kept at home for now, plus a location per seller for bands out with them. More places can be added later.
- Low-stock alert level per variant, with a "needs reordering" list and optional email.
- Movement log: received from supplier, used in a repair, sold, consigned to a seller, returned, adjusted after a count, damaged. Each entry has date, quantity, who, and why.
- Suppliers and purchase orders: what was ordered, from whom, at what cost, and when it arrived.
- Stock value report: quantity times cost, by kind and in total.
- No stock list exists yet, so [inventory-template.csv](inventory-template.csv) gives a spreadsheet to fill in; it imports in one go. Export to CSV too.

## Database schema

The database has 25 tables in five groups; every table also carries created and updated timestamps. The full SQL is in [supabase/schema.sql](../supabase/schema.sql).

| Table | Group | Holds | Key fields |
| --- | --- | --- | --- |
| profiles | People | Every login | user id, full name, email, phone, roles (owner, staff, client, seller), address, notes, active |
| clients | People | Service customers | client ID (CL-1001), profile id (optional), name, email, phone, preferred contact, shipping address, Shopify customer id, notes |
| store_credit_entries | People | Store credit given and used | client, amount (+ given, − used), reason (trade-in, goodwill, refund as credit, used), ticket, traded watch, note |
| client_payments | People | Money from clients | client, ticket, amount, date, method, reference |
| sellers | People | Band sellers | profile id, display name, phone, payment method, start date, status, notes |
| service_tickets | Service | One visit or repair job | ticket number, client, watch, labor cost, discount, service summary, stage, services requested, condition notes, accessories left, estimate, approved amount, deposit, final price, paid, received, completed, shipped and delivered dates, warranty months, return address, inbound and return carrier and tracking, shipping charge |
| ticket_events | Service | Stage history and messages | ticket, kind (stage change, note, message, photo), from stage, to stage, text, visible to client, author |
| ticket_parts | Service | Parts used on a job | ticket, part variant, quantity, unit cost, price charged |
| ticket_photos | Service | Photos | ticket, file, caption, taken on arrival or before shipping back |
| products | Inventory | A model or style | kind (watch, part, band), brand, model, name, description, part type, compatible movements, default cost and price, Shopify product id |
| product_variants | Inventory | A specific color or size | product, SKU, barcode, color, size or lug width, length, material, buckle color, unit cost, retail price, reorder level, active |
| watches | Watches | Every watch, client or shop | watch ID (TK0001), client or shop, brand, model, type, caliber, reference, serial, lug width, condition, purchase price, asking price, status, traded in by |
| part_compatibility | Inventory | Which parts fit which watches | part, caliber, lug width |
| locations | Inventory | Where stock sits | name (shop, safe, home), or the seller holding consigned stock |
| stock_levels | Inventory | Current count per variant and place | variant, location, quantity |
| stock_movements | Inventory | Every change in count | variant or watch unit, change in quantity, reason (received, used in repair, sold, consigned, returned, adjusted, damaged), linked ticket, consignment or order, note, who |
| suppliers | Inventory | Where stock comes from | name, contact, email, phone, website, notes |
| purchase_orders, po_items | Inventory | Restock orders | supplier, order date, status, expected and received dates; per line: variant, quantity, unit cost |
| consignments | Sellers | One handover of bands | seller, date given, given by, status, notes |
| consignment_items | Sellers | Bands in that handover | consignment, variant, quantity given, fixed price per band, suggested retail, quantity sold, quantity returned |
| seller_sales | Sellers | A reported sale | seller, consignment item, quantity, sale price, sale date, channel, buyer name, status (counted, disputed) |
| seller_statements | Sellers | One monthly statement | seller, month, bands sold, amount due, amount paid, status (open, paid) |
| seller_payments | Sellers | Money from seller to owner | seller, amount, date, method, reference, note |
| audit_log | System | Who changed what | table, row, action, before, after, user, time |

Security rules in the database: clients read only rows tied to their own client record, sellers only their own consignments, sales and payments, and only the owner reads costs, suppliers and the audit log.

## Paying online, selling and recycling, and the look

**Pay now.** The client's main page shows the balance due with a Pay now button beside it. It opens a small payment window in place, not a new page. The balance includes return shipping, which the owner sets on each watch (default $15). Clients can apply store credit. The page states clearly that the balance must be paid before the watch ships. Recommended: create a Shopify draft order for the balance and send the client to its invoice checkout. That way, every payment lands in Shopify alongside shop sales, with Apple Pay, Shop Pay, PayPal and cards. Stripe is the fallback if that proves awkward.

**Sell or recycle a watch.** This brings the "Recycle/Sell Your Watches" page on thetimekeep.com into the client portal. A client picks one of two options:
- **Sell it to us:** the client adds photos and a description, chooses how to be paid (store credit, Zelle or PayPal), and gets an offer.
- **Give it for parts:** the watch's usable parts go into other repairs, and the client gets a thank-you.

Each submission is tracked through five steps:
1. Photos sent
2. Offer made, or accepted for parts
3. Shipping label sent
4. Received and checked
5. Paid, or thank-you sent

The owner handles these on a **Buying** page: make or change an offer, paste the label's tracking number, mark it received, then mark it paid. Store credit payouts go straight onto the client's account.

**Look.** Dark mode by default, built on The Time Keep's black, with blue as the accent and chart color. A Light/Dark switch sits in the header and remembers each person's choice.

## Owner dashboard

The owner's home page groups its boxes into colored sections (Service in blue, Money in green, Stock and sellers in gold), each number in its own box: watches in service, estimates waiting on clients, shipped and on the way, delivered this month, repair revenue this month, what clients owe, what sellers owe, store credit owed to clients, stock value, items running low, bands out with sellers, and seller payments all time. Below that: a "needs your attention" list sorted into Urgent, This week and Good to know, the service queue, sellers with balances due, clients with balances and credit, and recent activity.

## Build phases

The build runs in four phases, and each ends with something the owner can click through before the next starts.

1. Foundation (week 1): database, logins for all four roles, owner dashboard shell. Free tier, no cost.
2. Inventory (week 2): products, variants, watches, parts, bands, counts, movements, low-stock list, spreadsheet import. The owner loads real stock here.
3. Service tracking (weeks 3 and 4): tickets, stages, estimates with client approval, photos, client portal, stage-change emails.
4. Band sellers (week 5): consignments, seller portal, sales reporting, payments, balances and statements.

After that: go live on the paid database plan, then link to Shopify and the redesigned website. The timing assumes quick answers to the questions below and is an estimate, not a promise.

## Owner's answers

| Topic | Answer |
| --- | --- |
| Diagnostic fee | Yes |
| Warranty | 6 months |
| Repairs | All in-house |
| Online service requests | No; clients get access once their watch arrives |
| Client updates | Email only, no texts |
| Seller pricing | Fixed price per band |
| Seller payments | Monthly |
| Reported sales | Count right away |
| Sellers at launch | 4 people, about 100 bands each |
| What sellers carry | Bands only for now |
| Existing stock list | None yet; fill in the template |
| Stock location | Home |
| Shopify and Whatnot sync | Yes |
| Logins | Owner, 1 staff, 4 sellers, plus clients |
| Supabase account | On hold until the owner learns more |

## Questions still open

- [ ] Are the 8 service stages right, or do you use different steps or names?
- [ ] Barcode or QR labels: a small sticker on each band, part bag or watch that a phone camera scans to pull it up, count it or mark it sold. Useful with 400+ bands out; can be added later. Want them?
- [ ] Web address for the portal (options below).

Web address options:

| Option | Example | Cost | Notes |
| --- | --- | --- | --- |
| Subdomain (recommended) | portal.thetimekeep.com | Free | One DNS setting in Shopify's domain settings; looks like part of the business |
| Free host address | thetimekeep.vercel.app | Free | Fine for testing; looks less professional for clients |
| Separate domain | timekeepportal.com | About $10 to $20 a year | Works, but splits the brand |
| Path on the main site | thetimekeep.com/account | Free | Only possible if the redesigned website moves off Shopify; revisit then |

Feedback welcome: comment on this file, open an issue, or reply to demy directly.

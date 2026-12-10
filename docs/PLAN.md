# The Time Keep: client, seller and inventory system plan

Draft for review, December 10, 2026.

## Summary and recommended stack

One web app with one database runs all three jobs: client service tracking, band seller consignment, and the owner's inventory. Everyone signs in with email and password, and each role only sees its own data. The current site at thetimekeep.com runs on Shopify, so this system sits beside it as a separate portal (for example portal.thetimekeep.com) and can link into the store later.

| Piece | Recommendation | Why | Cost |
| --- | --- | --- | --- |
| Database and logins | [Supabase](https://supabase.com/pricing) (hosted Postgres with built-in email/password auth and per-row security) | Real relational database, logins included, rules enforced in the database itself so a seller can never read another seller's numbers | Free to build and test. Pro is $25/month once live, because free projects pause after 1 week without use and have no automatic backups |
| Web app | Next.js (React), works on phone and desktop | Same tech the redesigned website can use later, so the two connect easily | Free to start on Vercel or Netlify; about $20/month if the host requires a paid plan for business use |
| Code | This GitHub repository | Version history, and the owner can review plans and changes | Free |
| Email notices | Supabase's built-in email at first, then a sender such as Resend | "Your watch is ready" emails and password resets | Free at this volume |

Expected running cost: $0 while building, then about $25 to $45 a month. Nothing gets bought or signed up for without the owner's OK.

Shopify link-up (later): when a watch or band sells on the Shopify store, inventory can drop by one automatically, and the store's customer accounts can be matched to service clients.

## Roles and logins

Four roles share one login page; what a person sees after signing in depends on their role.

| Role | Who | Can see and do |
| --- | --- | --- |
| Owner (admin) | The owner | Everything: all clients, all service tickets, all sellers and balances, full inventory with costs, reports, user management |
| Staff | Any technician or helper added later | Service tickets and inventory counts; no costs, payouts or seller balances unless the owner allows it |
| Client | People who bring in a watch | Only their own watches and tickets: stage, estimate, photos, messages; approve or decline an estimate; update their contact details |
| Band seller | People the owner gives bands to | Only their own consignments: what they hold, what they reported sold, what they owe or are owed; report new sales and returns |

Login details:

- Email and password, with "forgot password" by email.
- The owner creates seller accounts by invitation. Clients get an invite when a ticket is opened, or sign up themselves and get matched by email or phone.
- One person can hold two roles (a seller who also brings in a watch).
- Every change is logged with who did it and when, so disputes about counts can be settled.

## Client watch service tracking

Each watch that comes in gets a service ticket with a ticket number, and the client follows it through these stages from their phone:

1. Received: watch checked in, condition photos taken, claim tag printed.
2. Diagnosing: owner inspects the watch.
3. Estimate sent: price and expected finish date; the client approves or declines online.
4. Waiting on parts: optional, shows which part and its expected arrival.
5. In repair.
6. Quality check: timing and water-resistance tests.
7. Ready for pickup (or shipped, with a tracking number).
8. Picked up: ticket closed, warranty period starts.

Side exits: declined (returned to the client unrepaired, with any diagnostic fee) and on hold (waiting on the client).

What the ticket records:

- Watch: brand, model, reference number, serial number, movement (quartz, automatic, manual), case material and size, dial and strap, photos at check-in, condition notes (scratches, cracked crystal, missing links), accessories left (box, papers, extra links).
- Work: services requested (battery, full service, crystal, strap, polish, pressure test), technician notes, parts used (pulled from inventory automatically), labor hours.
- Money: estimate, approved amount, deposit, final price, paid or unpaid, payment method.
- Dates: received, promised, completed, picked up, warranty end.
- Messages: a running thread between the client and the shop, plus an email when the stage changes.
- History: every stage change with time and who made it.

## Band seller consignment

Every band handed to a seller is recorded as a consignment, and the seller's balance is always: bands given, minus bands sold, minus bands returned, equals bands still out. Money works the same way: what they sold, minus their cut, minus what they already paid, equals what they owe.

How it works day to day:

1. Owner hands out bands: picks the seller and the bands (model, color, width, material, quantity), and the system records the date, the wholesale or consignment price, the suggested retail price, and the seller's commission. Those bands leave band inventory and show as "out with seller".
2. Seller reports sales: logs in, picks the band from their list, enters quantity, sale price, sale date, and optionally the channel (in person, Instagram, Whatnot, eBay) and buyer name.
3. Owner confirms: sales can be auto-accepted or wait for the owner's OK.
4. Seller pays the owner: payments are logged (amount, date, method such as cash, Zelle, Venmo), and the balance updates.
5. Returns: unsold or damaged bands come back and go into inventory (or into a "damaged" bin).
6. Monthly count: the owner can ask a seller to confirm what they still hold, to catch missing bands.

What the owner sees:

- Per seller: bands out, sold this month, owed, paid, sell-through rate, oldest unsold band.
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
- Location (shop drawer, safe, bench, home).
- Low-stock alert level per variant, with a "needs reordering" list and optional email.
- Movement log: received from supplier, used in a repair, sold, consigned to a seller, returned, adjusted after a count, damaged. Each entry has date, quantity, who, and why.
- Suppliers and purchase orders: what was ordered, from whom, at what cost, and when it arrived.
- Stock value report: quantity times cost, by kind and in total.
- Import from a spreadsheet to load existing stock in one go, and export to CSV.

## Database schema

The database has 22 tables in five groups; every table also carries created and updated timestamps. The full SQL is in [supabase/schema.sql](../supabase/schema.sql).

| Table | Group | Holds | Key fields |
| --- | --- | --- | --- |
| profiles | People | Every login | user id, full name, email, phone, roles (owner, staff, client, seller), address, notes, active |
| clients | People | Service customers | profile id (optional), name, email, phone, preferred contact, address, Shopify customer id, notes |
| sellers | People | Band sellers | profile id, display name, phone, payout method, default commission %, start date, status, notes |
| client_watches | Service | Watches a client owns | client id, brand, model, reference, serial, movement, case size and material, dial, year |
| service_tickets | Service | One visit or repair job | ticket number, client, watch, stage, services requested, condition notes, accessories left, estimate, approved amount, deposit, final price, paid, received, promised, completed and picked-up dates, warranty months, shipping tracking |
| ticket_events | Service | Stage history and messages | ticket, kind (stage change, note, message, photo), from stage, to stage, text, visible to client, author |
| ticket_parts | Service | Parts used on a job | ticket, part variant, quantity, unit cost, price charged |
| ticket_photos | Service | Photos | ticket, file, caption, taken at check-in or completion |
| products | Inventory | A model or style | kind (watch, part, band), brand, model, name, description, part type, compatible movements, default cost and price, Shopify product id |
| product_variants | Inventory | A specific color or size | product, SKU, barcode, color, size or lug width, length, material, buckle color, unit cost, retail price, reorder level, active |
| watch_units | Inventory | One physical watch for sale | product, serial, year, condition grade, box and papers, purchase price, purchased from, asking price, status, location |
| locations | Inventory | Where stock sits | name (shop, safe, home), or the seller holding consigned stock |
| stock_levels | Inventory | Current count per variant and place | variant, location, quantity |
| stock_movements | Inventory | Every change in count | variant or watch unit, change in quantity, reason (received, used in repair, sold, consigned, returned, adjusted, damaged), linked ticket, consignment or order, note, who |
| suppliers | Inventory | Where stock comes from | name, contact, email, phone, website, notes |
| purchase_orders, po_items | Inventory | Restock orders | supplier, order date, status, expected and received dates; per line: variant, quantity, unit cost |
| consignments | Sellers | One handover of bands | seller, date given, given by, status, notes |
| consignment_items | Sellers | Bands in that handover | consignment, variant, quantity given, consignment price, suggested retail, commission %, quantity sold, quantity returned |
| seller_sales | Sellers | A reported sale | seller, consignment item, quantity, sale price, sale date, channel, buyer name, status (reported, confirmed, disputed) |
| seller_payments | Sellers | Money from seller to owner | seller, amount, date, method, reference, note |
| audit_log | System | Who changed what | table, row, action, before, after, user, time |

Security rules in the database: clients read only rows tied to their own client record, sellers only their own consignments, sales and payments, and only the owner reads costs, suppliers and the audit log.

## Build phases

The build runs in four phases, and each ends with something the owner can click through before the next starts.

1. Foundation (week 1): database, logins for all four roles, owner dashboard shell. Free tier, no cost.
2. Inventory (week 2): products, variants, watches, parts, bands, counts, movements, low-stock list, spreadsheet import. The owner loads real stock here.
3. Service tracking (weeks 3 and 4): tickets, stages, estimates with client approval, photos, client portal, stage-change emails.
4. Band sellers (week 5): consignments, seller portal, sales reporting, payments, balances and statements.

After that: go live on the paid database plan, then link to Shopify and the redesigned website. The timing assumes quick answers to the questions below and is an estimate, not a promise.

## Questions for the owner

Service:

- [ ] Are the 8 service stages right, or do you use different steps or names?
- [ ] Do you charge a diagnostic fee or take deposits? Do you offer a warranty, and for how long?
- [ ] Do you do repairs in-house, or send some watches out to another watchmaker? (If so, we track "sent out" as a stage.)
- [ ] Should clients be able to request a service online before dropping off, or only after check-in?
- [ ] Email only for updates, or text messages too? (Texts cost a few cents each.)

Band sellers:

- [ ] How are sellers paid: a fixed price per band you charge them, or a percentage of each sale?
- [ ] Do sellers pay you per sale, or on a schedule (weekly, monthly)?
- [ ] Should a reported sale count right away, or wait for your OK?
- [ ] Roughly how many sellers, and how many bands each?
- [ ] Do you only consign bands, or could watches go to sellers too?

Inventory:

- [ ] Do you have a current stock list (spreadsheet, notebook, Shopify) we can import?
- [ ] Which places does stock sit in (shop, safe, home, a booth)?
- [ ] Should stock sync with the Shopify store, and with Whatnot sales?
- [ ] Do you want barcode or QR labels printed?

Setup:

- [ ] Who besides the owner needs an owner or staff login?
- [ ] OK to create a free Supabase account for building, with the $25/month plan only at go-live?
- [ ] Should the portal live at a web address like portal.thetimekeep.com?

Feedback welcome: comment on this file, open an issue, or reply to demy directly.

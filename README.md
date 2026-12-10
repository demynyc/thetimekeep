# The Time Keep: client, seller and inventory system

**Status: plan and draft database design, for the owner's review.** No app code yet.

One web app with one database for [The Time Keep](https://www.thetimekeep.com/):

1. **Client service tracking**: clients log in and follow their watch through each repair stage.
2. **Band seller consignment**: track every band given to each seller, the sales they report, payments and balances.
3. **Inventory** (owner only): watches, parts and bands by brand, model, color, size and material, with low-stock alerts.

- **Clickable mockup:** https://demynyc.github.io/thetimekeep/
- Full plan: [docs/PLAN.md](docs/PLAN.md)
- Draft database: [supabase/schema.sql](supabase/schema.sql)
- **Questions for the owner (please answer these):** [docs/PLAN.md#questions-for-the-owner](docs/PLAN.md#questions-for-the-owner)

## Proposed stack
- Database and logins: Supabase (Postgres + email/password auth + row-level security). Free while building, $25/month at go-live.
- Web app: Next.js, works on phone and desktop. Hosted on Vercel or Netlify.
- Sits beside the existing Shopify store (e.g. portal.thetimekeep.com) and can sync with it later.

# CTRL Wonder Studio — storefront + admin

Reference-inspired black-and-purple all-content storefront with a shared Supabase catalog and click events. Product categories now include Digital Art, Manga & Comics, Video & Film, Apparel, Prints & Posters, and Collectibles. This is CTRL Wonder Studio's creative-content hub, not a clothing-only shop.

## URLs (once GitHub Pages is enabled)
- Storefront: https://brando2moon.github.io/ctrlwonder-studio/
- Admin: https://brando2moon.github.io/ctrlwonder-studio/admin.html
- GitHub Pages settings: https://github.com/Brando2moon/ctrlwonder-studio/settings/pages

GitHub Pages settings: deploy from branch `gh-pages` and directory `/(root)`.

## Dashboard access
The admin page uses **Supabase Auth**. Admin access is restricted by database Row Level Security policies to the authenticated email `ctrlwonderstudio@gmail.com`.

**First-time setup:** In [Supabase Auth users](https://supabase.com/dashboard/project/vhxmczybvvsolbgmprzk/auth/users), invite/create the admin user for this email, then sign in to the admin page with that user's password. For email-link sign-in, allow `https://brando2moon.github.io/ctrlwonder-studio/admin.html` under [Auth URL configuration](https://supabase.com/dashboard/project/vhxmczybvvsolbgmprzk/auth/url-configuration).

The GitHub website source contains only the **public publishable key**; do not add service-role, Printify, or Stripe secret keys to this repository.

## Shared data
Tables created in existing active Supabase project `vhxmczybvvsolbgmprzk`:
- `public.ctrlwonder_products`: inventory and sample pricing; product changes propagate to all visitors on page reload.
- `public.ctrlwonder_events`: page_view, product_view, add_to_cart, checkout_click, nav_click. Readable by the authenticated admin only; anonymous visitors can write allowlisted action events.

The initial 8 creative studio listings (including concept references to Veil of the Holy War, Hood in the New World, Tournament of Wonder, and When Will You Be Home?) are **fake demonstration inventory** with third-party placeholder photos. Sample listing prices and stars are not verified customer ratings. Replace with actual Printify mockups and variants before trading.

## Important
- The checkout control deliberately does not accept money.
- Product click counts do NOT represent completed sales or unique visitors.
- Unauthenticated event submission can be spammed. Add server-side bot protection/rate limiting before depending on public analytics at scale.
- Digital downloads, video delivery, and licensing are not implemented yet. Do not treat previews or sample prices as live inventory.
- This is a static website, **not** a complete Printify integration. Real checkout requires secure Stripe backend, webhook verification, Printify order synchronization, tracking, tax and refund policies.

## Wonder Tournament and customer accounts
- Customer account: https://brando2moon.github.io/ctrlwonder-studio/account.html
- Tournament: https://brando2moon.github.io/ctrlwonder-studio/tournament.html
- The customer portal supports email/password sign-up, sign-in, password reset, display-name editing, and account-specific vote and order histories.
- Activate the existing Supabase project, inspect existing tables, and apply `customer-accounts.sql`. This migration supersedes the earlier anonymous-browser poll proposal (`tournament-voting.sql`); it creates separate new tables. Do NOT apply the old proposal for the current account-based voting page.
- In Supabase Auth, enable email/password signup with email confirmations, and allow `https://brando2moon.github.io/ctrlwonder-studio/account.html` in the Auth redirect URLs. Configure production SMTP for reliable verification and reset email delivery. Keep the existing admin redirect and admin RLS policies.
- Profile rows and individual votes are visible only to their owning signed-in user. A unique (poll, user) key enforces one vote per account; a private database trigger increments public totals in the same transaction. Public users can read only the totals. Account sign-up and voting are not yet live until the backend setup is completed. The first poll is Kinetic Command vs Gravity Forge. Account creation is not a guarantee of one vote per *person*; consider bot and signup-abuse protection before high-stakes voting.
- Order rows are readable only by their buyer; the browser cannot create or modify orders. The payment/Printify backend must write verified order records using server-only credentials after payment and update fulfillment status from trusted webhooks. No fake orders are displayed. Never put a Printify, Stripe, or Supabase secret/service-role key in public GitHub code.

## Studio video library and watch history
- Watch page: https://brando2moon.github.io/ctrlwonder-studio/watch.html
- After restoring the existing Supabase project and applying the customer-account setup, apply `watch-history.sql` in the SQL editor. The studio video catalog contains no invented videos. A trusted admin/backend can insert a video with a unique slug, title, direct HTTPS MP4/WebM media URL, optional HTTPS poster URL, and `published=true` once approved for publication. Do not paste an ordinary TikTok/Instagram/YouTube page URL into the native video player; those providers need separately supported players and progress APIs.
- Signed-in customers can play videos, save progress approximately every ten seconds or on pause/end, resume playback and see completion in their account's Watch History section. Guest viewing does not create account history. Playback history is private to its owner via RLS; only published video metadata is public. Playback progress is self-reported and not suitable as proof of viewing for prizes or payments. Videos longer than 24 hours are not tracked. No video has been uploaded or published by this change.

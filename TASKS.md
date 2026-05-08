# Task Breakdown (from `SRS.md`)

Two-person split:
- **Person A (Frontend/UI + light integration)**: screens, UI components, navigation, video feed UX, map UI + interpolation on client, polish/micro-interactions.
- **Person B (Core features + backend/state)**: Supabase schema + realtime, order state machine enforcement, courier simulator (1Hz), AI/NLP parsing + filtering, push notifications wiring, guardrails/edge-cases.

---

## Phase 0 — Project setup (do first)

### Person B (core)
- [ ] Create Supabase project, set `SUPABASE_URL` + `SUPABASE_ANON_KEY` in `.env`
- [ ] Implement the **SRS schema** in Supabase:
  - [ ] `users` (uuid from Firebase UID, `role`, `name`, `created_at`)
  - [ ] `restaurants`
  - [ ] `dishes` (with `media_url`, `dietary_flags`, `created_at`)
  - [ ] `orders` (status enum + courier coords)
  - [ ] `order_items`
- [ ] Add basic RLS policies (demo-safe): customers see their orders, owners see their restaurant orders
- [ ] Seed demo data (1–3 restaurants, 10–20 dishes with vertical media URLs)
- [ ] Decide delivery constraint for **>5km** (reject at checkout or cap courier speed) and implement server-side

### Person A (frontend)
- [ ] Add a real `README.md` with:
  - [ ] Setup steps (`flutter pub get`, `.env.example` → `.env`)
  - [ ] How to run (Android + Chrome)
  - [ ] Where to set Gemini + Supabase keys
- [ ] Add app-wide theme tokens (colors/typography/spacings) aligned to Gen-Z short-form feed UX
- [ ] Define navigation structure for the two roles (Customer / Owner)

---

## Phase 1 — Auth + role selection (FR-1.1)

### Person B (core)
- [ ] Firebase Auth (Google login) wired end-to-end
- [ ] On first login: write/update user row in Supabase `users` with `id = Firebase UID`, `name`, and selected `role`
- [ ] Ensure role is persisted and loaded on app start

### Person A (frontend)
- [ ] Login screen UI: Google sign-in + **role selector** (Customer / Owner)
- [ ] Role-based routing after login
- [ ] Profile screen UX (basic) to show role + user info (optional but helpful for demo)

---

## Phase 2 — Customer discovery feed (FR-2.x)

### Person B (core)
- [ ] Supabase query + realtime subscribe for `dishes` (new dishes appear within **5 seconds**)
- [ ] Data model mapping for dishes (name, restaurant, price, media_url, dietary flags)

### Person A (frontend)
- [ ] Build vertical full-screen feed:
  - [ ] Swipe up/down next/prev
  - [ ] Auto-play video with sound on (mute toggle optional)
  - [ ] Overlay: dish name, restaurant name, price, **Add-to-Cart**
- [ ] Dish detail screen:
  - [ ] Full description, restaurant, ratings placeholder, Add-to-Cart
- [ ] Loading/empty/error states for feed + graceful media failures

---

## Phase 3 — Cart + checkout (FR-3.x)

### Person B (core)
- [ ] Cart rules enforced:
  - [ ] Multi-items allowed **only within same restaurant**
  - [ ] Cross-restaurant add prompts user (no silent merging)
- [ ] Checkout calculation utilities: subtotal, delivery fee, service fee, total
- [ ] Create order in Supabase:
  - [ ] `orders` row with `pending`
  - [ ] `order_items` rows with `price_at_time`
- [ ] Confirmation returns **order ID**

### Person A (frontend)
- [ ] Cart screen:
  - [ ] Item list + quantity stepper
  - [ ] Prompt modal when adding from another restaurant
- [ ] Checkout screen:
  - [ ] Price breakdown UI (subtotal/delivery/service/total)
  - [ ] Address input (single address for MVP)
- [ ] Confirmation screen showing order ID + CTA to tracking

---

## Phase 4 — Owner: orders management (FR-5.x) + status machine (FR-7.1–7.2)

### Person B (core)
- [ ] Owner orders list query (newest first) + realtime updates (Supabase Realtime)
- [ ] Implement strict **server-side** status transitions:
  - [ ] `pending → confirmed → preparing → ready → out_for_delivery → delivered`
  - [ ] `cancelled` allowed before `out_for_delivery`
  - [ ] Prevent customers from skipping ahead
- [ ] Owner action API (Supabase RPC / Edge Function) to advance status safely
- [ ] Cancel flow:
  - [ ] If customer cancels while `pending` → set `cancelled`
  - [ ] Ensure cancelled orders disappear from owner list within 5 seconds (NFR-2.1)

### Person A (frontend)
- [ ] Owner orders list UI with status badges
- [ ] Owner order detail UI: items, customer name, address, total
- [ ] Single “Advance Status” button UI + “Cancel order” action (only when allowed)

---

## Phase 5 — Owner: menu management (FR-6.x) + 5-second sync (NFR-1.1)

### Person B (core)
- [ ] Insert dish into `dishes` table + ensure realtime broadcasts
- [ ] Media upload flow to Supabase Storage (bucket + public or signed URLs)
- [ ] Dietary flags support (`text[]`) + basic filters for them

### Person A (frontend)
- [ ] Owner dishes list UI
- [ ] Add dish screen UI:
  - [ ] Name, price, description
  - [ ] Pick photo/video
  - [ ] Dietary flags multi-select (vegetarian/spicy/etc.)
- [ ] Upload progress UI + success/error feedback

---

## Phase 6 — Courier simulator (1Hz) + customer tracking map (FR-7.3–7.4, FR-8.x)

### Person B (core)
- [ ] Implement courier simulator (Edge Function / worker):
  - [ ] Starts when status becomes `out_for_delivery`
  - [ ] Updates `courier_lat`/`courier_lng` at **1Hz**
  - [ ] Auto-set `delivered` when reaching dropoff (but never flip a `cancelled` order) (NFR-2.2)
- [ ] Persist/restore: app relaunch should restore active order + latest courier coords (NFR-2.3)

### Person A (frontend)
- [ ] Order detail tracking UI:
  - [ ] Status progress indicator (pending → delivered)
  - [ ] When `out_for_delivery`: show map with courier marker
- [ ] Smooth motion:
  - [ ] Interpolate courier marker between 1Hz updates (no jumps) (FR-8.3)
- [ ] Marker tap sheet: courier name, vehicle type, ETA (FR-8.4)

---

## Phase 7 — AI / NLP search (FR-4.x)

### Person B (core)
- [ ] Gemini integration for NLP parsing:
  - [ ] Prompt to return strict JSON filters (dietary, cuisine, max_price, etc.)
  - [ ] Validate JSON and apply to Supabase query (no substring-only matching)
- [ ] Fallback behavior if LLM fails: show error + keep unfiltered feed
- [ ] Add basic caching/debouncing for search requests

### Person A (frontend)
- [ ] Search UI on feed:
  - [ ] Query bar + recent chips (optional)
  - [ ] Filter state indicator + clear button
- [ ] Results UX: update feed based on parsed filters; show “interpreted filters” preview (optional)

---

## Phase 8 — Push notifications (optional / BF-2)

### Person B (core)
- [ ] FCM token registration and mapping to user/order (minimal)
- [ ] Trigger notifications on status change (confirmed, out_for_delivery, delivered)

### Person A (frontend)
- [ ] Permission prompt UX + settings toggle
- [ ] In-app banners/snackbars when app is foregrounded

---

## Phase 9 — Demo polish + reliability (NFRs + BF-6)

### Person B (core)
- [ ] Edge cases:
  - [ ] Cancelled order never becomes delivered (NFR-2.2)
  - [ ] Long delivery >5km handled (reject/cap speed) (NFR-2.4)
  - [ ] Realtime latency sanity check (<5s) for dishes + orders
- [ ] Basic logging/telemetry (debugPrints okay for hackathon)

### Person A (frontend)
- [ ] Micro-interactions: haptics, swipe-to-add animation, skeleton loaders
- [ ] Empty states (no dishes, no orders), offline-ish messaging
- [ ] Visual pass: spacing, typography, iconography, consistent buttons


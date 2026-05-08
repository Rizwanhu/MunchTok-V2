# Person A — Frontend/UI Detailed Tasks (screen-by-screen)

Owner: **Person A (Frontend/UI + light integration)**  
Goal: deliver a polished, demo-ready app UI for **Customer** + **Owner** roles, wired to the core services that Person B provides.

This is intentionally **step-by-step**. Treat each checkbox as a small unit of work you can complete, test quickly, and move on.

---

## 0) Working agreements (do first)

- [ ] **Branch + cadence**
  - [ ] Create a feature branch for UI work (or agree naming with Person B)
  - [ ] Keep PRs small: 1 screen / 1 workflow per PR if possible
- [ ] **Design baseline**
  - [ ] Pick a single visual style (modern dark-first recommended for the feed)
  - [ ] Define spacing scale (e.g. 4/8/12/16/24)
  - [ ] Define typography scale (title, subtitle, body, caption)
- [ ] **Demo-first**
  - [ ] Every screen has: loading, empty, error states
  - [ ] Every action has: disabled/busy state + success/failure message

---

## 1) App foundations (theme, routing, shared UI)

### 1.1 Theme + UI kit
- [ ] Create/confirm theme tokens in `lib/theme/` (colors, typography, radius, elevation)
- [ ] Standardize components (create a `lib/ui/` folder):
  - [ ] `PrimaryButton`, `SecondaryButton`, `DangerButton`
  - [ ] `AppTextField` (label, hint, error)
  - [ ] `LoadingView` / `ShimmerSkeleton` (optional)
  - [ ] `EmptyState` (icon + title + subtitle + CTA)
  - [ ] `StatusChip` (pending/confirmed/preparing/ready/out_for_delivery/delivered/cancelled)
  - [ ] `PriceRow` (label + value)
  - [ ] `NetworkMedia` wrapper (video/image fallback + retry)

### 1.2 Navigation structure (dual role)
- [ ] Define top-level routes:
  - [ ] Auth flow: `Login` → `RoleSelect` (if not combined) → `AppShell`
  - [ ] Customer shell: Feed, Cart, Orders/Tracking, Profile (optional)
  - [ ] Owner shell: Orders, Menu, Profile (optional)
- [ ] Implement a single “role-aware router” that:
  - [ ] Reads role from app state (provided by Person B)
  - [ ] Sends `customer` to CustomerShell, `owner` to OwnerShell
  - [ ] Handles logged-out state to Login

### 1.3 README (quick)
- [ ] Replace empty `README.md` with:
  - [ ] Setup: `.env.example → .env`, `flutter pub get`
  - [ ] Run: Android + Chrome
  - [ ] Where to paste `SUPABASE_*` and `GEMINI_*`
  - [ ] Demo script quick notes (optional)

---

## 2) Auth + role selection UX (FR-1.1)

### 2.0 First-time onboarding (WOW + professional)
- [ ] Add a first-launch gate (stored locally) so onboarding shows only once:
  - [ ] `OnboardingScreen` shows when `hasSeenOnboarding == false`
  - [ ] After completion, persist flag and route into Login/Role flow
- [ ] Onboarding pages (3–5 screens, fast, swipeable):
  - [ ] **Welcome**: 1-line value prop + “Start” CTA
  - [ ] **How it works**: “Swipe to discover → add to cart → track live”
  - [ ] **Personalize** (optional): dietary preferences chips (veg/spicy/etc.) saved locally
  - [ ] **Permissions**: explain + request
    - [ ] Notifications (for order updates)
    - [ ] Location (optional; if you want autofill dropoff / better demo)
  - [ ] **Ready**: “Continue” → Login
- [ ] Onboarding polish:
  - [ ] Smooth page indicator, subtle animations
  - [ ] Skip button + “Back” where appropriate
  - [ ] Keep it under 15 seconds for demo

### 2.1 Login screen (UI)
- [ ] Create `LoginScreen` layout:
  - [ ] App logo/title + short tagline
  - [ ] Google sign-in button (calls Person B’s auth flow)
  - [ ] Loading state while signing in
  - [ ] Error snackbar/toast on failure

### 2.2 Role selection (UI + workflow)
- [ ] Create role selector UI (Customer / Owner):
  - [ ] Two cards with icons + short descriptions
  - [ ] “Continue” button disabled until role chosen
  - [ ] Persist selection via Person B’s role-save method
- [ ] Ensure the flow:
  - [ ] Fresh login → role select
  - [ ] Returning user → auto-route to correct shell

### 2.3 (Optional) Profile screen
- [ ] Show: display name + role + logout
- [ ] Provide a “switch role” action only if SRS allows (otherwise hide)

---

## 2.x Global UX “pro” checklist (apply across all screens)

- [ ] Add consistent feedback patterns:
  - [ ] Busy states on buttons (“Loading…”)
  - [ ] Success toast/snackbar for critical actions (order placed, dish added)
  - [ ] Error handling with retry CTAs
- [ ] Add polished loading states:
  - [ ] Skeletons for lists/cards
  - [ ] Shimmer for feed placeholder (optional)
- [ ] Add empty states everywhere:
  - [ ] Feed empty (no dishes)
  - [ ] Cart empty
  - [ ] Owner orders empty
  - [ ] Owner menu empty
- [ ] Accessibility + quality:
  - [ ] Tap targets ≥ 44px
  - [ ] Contrast check for overlays on videos
  - [ ] Text scaling doesn’t break layout
- [ ] Offline-ish UX:
  - [ ] Banner when network is lost
  - [ ] “Retry” buttons where it matters
- [ ] Performance basics:
  - [ ] Avoid rebuilding video widgets unnecessarily
  - [ ] Preload next/previous feed item media if possible
  - [ ] Cache thumbnails / preview images (optional)

---

## 2.y Flutter performance + smooth UI checklist (const, rebuilds, animation)

### Use `const` everywhere it’s valid (easy wins)
- [ ] Make constructors `const` for widgets that don’t depend on runtime values
- [ ] Prefer `const` for:
  - [ ] `Text`, `Icon`, `SizedBox`, `EdgeInsets`, `BorderRadius`, `Duration`
  - [ ] Static `Decorations`/`BoxDecoration` where possible
  - [ ] Route widgets/screens with no runtime args (e.g. `const LoginScreen()`)
- [ ] In large widget trees, **const-ify from the leaves up** (small widgets first)

### Reduce rebuild scope (biggest real-world win)
- [ ] Split screens into small widgets:
  - [ ] `FeedOverlay`, `AddToCartButton`, `DishMeta`, `StatusProgress`
- [ ] Keep `build()` methods shallow:
  - [ ] Move heavy UI into child widgets
  - [ ] Avoid creating big lists/maps inline inside `build()`
- [ ] Prefer `BlocBuilder`/selectors at the smallest possible subtree:
  - [ ] Only rebuild the widget that shows `themeMode` / cart count / status
- [ ] Add `const` `Key`s where list items can reorder (orders, dishes):
  - [ ] Use stable IDs (`ValueKey(orderId)`, `ValueKey(dishId)`)

### Scrolling + lists
- [ ] Use `ListView.builder` / paged builders (avoid building everything at once)
- [ ] Add `cacheExtent` carefully for smoother scroll (don’t overdo memory)
- [ ] Wrap expensive list items with `RepaintBoundary` if you see jank
- [ ] Avoid `Opacity` animations on huge subtrees (prefer `FadeTransition`)

### Video feed smoothness (core UX)
- [ ] Keep only 1–2 video controllers alive (current + next/prev)
- [ ] Dispose controllers immediately when off-screen
- [ ] Preload next item’s media while idle (best-effort)
- [ ] Make overlay a separate layer so it doesn’t force video repaint:
  - [ ] Use `Stack` with minimal invalidation (static overlay widgets should be `const` where possible)

### Map + courier animation (1Hz updates, FR-8.3)
- [ ] Decouple realtime updates from UI animation:
  - [ ] Store “target” position from realtime
  - [ ] Animate marker from current → target over ~1s using an `AnimationController`
- [ ] When an update arrives early/late:
  - [ ] If early: retarget smoothly (don’t jump)
  - [ ] If late: slow down animation (don’t extrapolate too far)
- [ ] Keep map widget rebuilds minimal:
  - [ ] Rebuild only the marker layer, not the entire page

### Avoid unnecessary work inside `build()`
- [ ] Don’t parse/format repeatedly:
  - [ ] Currency formatting: compute once (or memoize)
  - [ ] Date/time formatting: compute once per item
- [ ] Avoid creating new `TextStyle`s each build; use theme styles or cached styles

### Smooth animations (professional feel)
- [ ] Standardize animation durations/curves:
  - [ ] Fast UI: 150–220ms
  - [ ] Page transitions: 250–350ms
  - [ ] Use consistent curves (e.g. `Curves.easeOutCubic`)
- [ ] Prefer implicit animations for simple transitions:
  - [ ] `AnimatedContainer`, `AnimatedOpacity`, `AnimatedSwitcher`
- [ ] Avoid animating layout-heavy widgets in long lists (can cause jank)

### Quick performance sanity checks (no deep profiling needed)
- [ ] Turn on performance overlay during dev for the feed + map flows
- [ ] Scroll the feed for 30–60 seconds:
  - [ ] No memory blowups
  - [ ] No stutters on swipe
- [ ] Dispatch an order and watch the courier:
  - [ ] Marker never “teleports”
  - [ ] UI remains responsive while updates stream

## 3) Customer flow — Discovery feed (FR-2.x)

### 3.1 Feed screen layout (core loop)
- [ ] Build `CustomerFeedScreen`:
  - [ ] Full screen vertical paging (swipe up/down)
  - [ ] Each page is a `DishFeedItem` component
  - [ ] Pull-to-refresh (optional; realtime should cover new dishes)
- [ ] Feed item overlay UI:
  - [ ] Dish name (big)
  - [ ] Restaurant name (small)
  - [ ] Price
  - [ ] Add-to-cart CTA (primary)
  - [ ] Tap area on info opens details

### 3.2 Media playback behavior
- [ ] Auto-play video when visible
- [ ] Stop/pause previous item when swiped away
- [ ] Sound on by default (mute toggle optional)
- [ ] Fallbacks:
  - [ ] If video fails, show image placeholder + retry
  - [ ] If media_url missing, show “No media” card

### 3.3 Dish detail screen (FR-2.5)
- [ ] Create `DishDetailScreen`:
  - [ ] Hero media (video/image)
  - [ ] Name, restaurant, price
  - [ ] Description
  - [ ] Dietary flags chips (if present)
  - [ ] Ratings placeholder (since schema doesn’t include it yet)
  - [ ] Add-to-cart button

### 3.4 Feed UX states
- [ ] Loading skeleton while first fetch happens
- [ ] Empty state: “No dishes yet” + CTA (maybe refresh)
- [ ] Error state: retry button

---

## 4) Customer flow — Cart (FR-3.1–FR-3.3)

### 4.1 Cart screen
- [ ] Create `CartScreen`:
  - [ ] Restaurant header (name)
  - [ ] List of items with:
    - [ ] Name + price
    - [ ] Quantity stepper (− / +)
    - [ ] Remove item action
  - [ ] Sticky footer CTA “Checkout”

### 4.2 Cross-restaurant prompt (FR-3.2)
- [ ] Implement modal/bottom-sheet when adding a dish from another restaurant:
  - [ ] Message: “Your cart has items from X. Start a new cart for Y?”
  - [ ] Actions: “Cancel”, “Clear cart & add”
  - [ ] Ensure no silent merge

### 4.3 Busy/error UX
- [ ] Disable controls while updating quantities
- [ ] Show snackbar on failure (e.g., network error)

---

## 5) Customer flow — Checkout + confirmation (FR-3.4–FR-3.5)

### 5.1 Checkout screen
- [ ] Create `CheckoutScreen`:
  - [ ] Address section (single address MVP)
  - [ ] Price breakdown:
    - [ ] Subtotal
    - [ ] Delivery fee
    - [ ] Service fee
    - [ ] Total (highlight)
  - [ ] “Place order” CTA
- [ ] Validate inputs:
  - [ ] Address required
  - [ ] Show inline errors

### 5.2 Confirmation screen
- [ ] Create `OrderConfirmationScreen`:
  - [ ] Success icon/animation
  - [ ] Order ID prominently
  - [ ] CTA: “Track order”

---

## 6) Owner flow — Orders management (FR-5.x)

### 6.1 Owner orders list
- [ ] Create `OwnerOrdersScreen`:
  - [ ] List sorted newest first (UI assumes B provides sorted data)
  - [ ] Each cell shows:
    - [ ] Order short id (or last 6 chars)
    - [ ] Customer name
    - [ ] Total
    - [ ] Status badge (`StatusChip`)
    - [ ] Created time (optional)
- [ ] States:
  - [ ] Loading
  - [ ] Empty (“No incoming orders”)
  - [ ] Error + retry

### 6.2 Owner order detail
- [ ] Create `OwnerOrderDetailScreen`:
  - [ ] Items list (name, qty, price_at_time)
  - [ ] Customer name + dropoff address
  - [ ] Total amount
  - [ ] Primary button: “Advance status”
  - [ ] Secondary/danger: “Cancel order” (only if allowed; hide/disable otherwise)
- [ ] Status copy:
  - [ ] Show current status label + next status label

### 6.3 Realtime updates UX
- [ ] When an order status updates from realtime:
  - [ ] Update badge in list immediately
  - [ ] If detail screen open, animate status progression indicator (simple)

---

## 7) Owner flow — Menu management (FR-6.x)

### 7.1 Owner dishes list
- [ ] Create `OwnerMenuScreen`:
  - [ ] List/grid of dishes with thumbnail + name + price
  - [ ] “Add new dish” FAB/CTA
  - [ ] Loading/empty/error states

### 7.2 Add dish screen
- [ ] Create `AddDishScreen` form:
  - [ ] Name (required)
  - [ ] Price (required, numeric)
  - [ ] Description
  - [ ] Dietary flags multi-select (veg/spicy/etc.)
  - [ ] Pick media (photo/video)
  - [ ] Submit button
- [ ] Upload UX:
  - [ ] Show upload progress indicator
  - [ ] Disable submit while uploading
  - [ ] On success: toast + navigate back + new dish appears in list within 5s
  - [ ] On failure: show error + retry

---

## 8) Customer flow — Order tracking (FR-8.x)

### 8.1 Order detail screen (customer)
- [ ] Create `CustomerOrderDetailScreen`:
  - [ ] Order ID + restaurant name
  - [ ] Status progress indicator (pending → delivered)
  - [ ] Items summary + total (optional)

### 8.2 Map UI when dispatched
- [ ] When status is `out_for_delivery`:
  - [ ] Show map section with courier marker + dropoff marker
  - [ ] Keep map visible and update marker position from realtime

### 8.3 Smooth marker interpolation (FR-8.3)
- [ ] Implement interpolation between 1Hz updates:
  - [ ] Keep last position + next position + timestamp
  - [ ] Animate marker with a `Ticker` / animation controller to avoid jumps
  - [ ] If updates stop, freeze gracefully (don’t extrapolate wildly)

### 8.4 Courier info sheet (FR-8.4)
- [ ] Tap courier marker opens bottom sheet:
  - [ ] Courier name
  - [ ] Vehicle type
  - [ ] ETA (from B; if missing, show “Calculating…”)

### 8.5 Restore state (NFR-2.3)
- [ ] On app relaunch with an active order:
  - [ ] Immediately show last known status
  - [ ] If out_for_delivery, show map with last known courier position

---

## 9) AI/NLP Search UI (FR-4.x)

### 9.1 Search entry points
- [ ] Add search bar on Feed screen:
  - [ ] Placeholder examples: “spicy vegetarian under 500”
  - [ ] Clear button
  - [ ] Optional recent queries/chips

### 9.2 UX during AI parse
- [ ] While parsing/querying:
  - [ ] Show loading indicator (small)
  - [ ] Disable repeated submissions (debounce)
- [ ] On success:
  - [ ] Update feed results
  - [ ] Optional: show “Interpreted filters” chips (dietary, max price, etc.)
- [ ] On failure:
  - [ ] Snackbar: “Couldn’t understand that. Try again.”
  - [ ] Keep unfiltered feed visible

---

## 10) Notifications UX (optional, BF-2)

- [ ] Permission prompt UX:
  - [ ] Explain why notifications help (order updates)
  - [ ] One-tap allow/skip
- [ ] Foreground notifications:
  - [ ] Snackbar/banner when status changes while app open
- [ ] Settings toggle (optional): enable/disable notifications

---

## 11) Final polish + demo checklist (BF-6 + reliability)

### 11.1 Micro-interactions
- [ ] Swipe-to-add animation on feed (small delight)
- [ ] Haptic feedback on add-to-cart, status advanced (where supported)
- [ ] Smooth transitions (Hero/animations on detail open)

### 11.2 Quality pass
- [ ] Ensure all buttons have disabled/busy states
- [ ] Ensure all lists have empty/error/loading states
- [ ] Ensure text overflow is handled (long dish names)
- [ ] Ensure light/dark mode works with `themeMode` from app state

### 11.3 Demo script (quick)
- [ ] Customer: login → feed → add to cart → checkout → confirm → tracking
- [ ] Owner: login → see order → advance statuses → dispatch → watch map move
- [ ] AI: run 1 natural language search on feed


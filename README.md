<p align="center">
  <img src="docs/screenshots/ss1.jpeg" alt="MunchTok app icon" width="120" />
</p>

<h1 align="center">MunchTok</h1>

<p align="center">
  <strong>Swipe. Crave. Order.</strong><br/>
  A TikTok-style food discovery app with real-time delivery, built with Flutter + Supabase.
</p>

<p align="center">
  Customer reel feed · Stripe checkout · OSM maps · Push notifications · Owner dashboard
</p>

---

## What is this?

**MunchTok** is a full-stack mobile food delivery platform. Customers browse dishes in a **vertical video feed** (like Reels/TikTok), add items to cart, pay with **Stripe**, pick a delivery pin on a **map**, and track orders live. Restaurant **owners** manage their menu, promos, location, incoming orders, and customer reviews from a separate in-app experience.

The repo contains:

| Layer | Tech |
|--------|------|
| Mobile app | Flutter (Dart), BLoC, Material 3 UI |
| Backend | Supabase (Postgres, Auth, Storage, RLS, Edge Functions) |
| Payments | Stripe (mobile) |
| Maps | OpenStreetMap + Nominatim search (`flutter_map`) |
| Push | Firebase Cloud Messaging + local notifications |
| AI search | Gemini (optional natural-language menu search) |

---

## Features

### Customer
- **Reel feed** — swipe through dish videos, see restaurant ratings, promos, and prices
- **Promo pricing** — % off + free delivery badges on feed and cart
- **Cart & checkout** — per-dish delivery fee, map-based drop-off, Stripe payment
- **Order tracking** — status progress bar + live route map when out for delivery
- **Reviews** — rate and review after delivery
- **Push notifications** — updates on every status change (confirmed → preparing → ready → out for delivery → delivered)
- **AI menu search** — describe what you want in plain language (optional)

### Restaurant owner
- **Menu management** — add/edit dishes with video, price, delivery fee, dietary tags
- **Dish promos** — limited-time % off and/or free delivery; end anytime from edit screen
- **Restaurant profile** — name + map pin with place search
- **Order pipeline** — advance order status step-by-step; view customer reviews on delivered orders
- **Reviews panel** — see ratings on menu and restaurant edit screen

---

## Screenshots

Screens are ordered **ss1 → ss17** (owner flow first, then customer flow).

### Branding & launch

| | |
|:---:|:---:|
| App icon | Splash / onboarding |
| ![ss1](docs/screenshots/ss1.jpeg) | ![ss2](docs/screenshots/ss2.jpeg) |

### Owner app

| Orders inbox | Order detail + review |
|:---:|:---:|
| ![ss3](docs/screenshots/ss3.jpeg) | ![ss4](docs/screenshots/ss4.jpeg) |

| Menu & promos | Edit dish promo |
|:---:|:---:|
| ![ss5](docs/screenshots/ss5.jpeg) | ![ss6](docs/screenshots/ss6.jpeg) |

| Edit restaurant (map) | Profile (dark) |
|:---:|:---:|
| ![ss7](docs/screenshots/ss7.jpeg) | ![ss8](docs/screenshots/ss8.jpeg) |

| Profile (light) | |
|:---:|:---:|
| ![ss9](docs/screenshots/ss9.jpeg) | |

### Customer app

| Feed — dish reel | Feed — promo badges |
|:---:|:---:|
| ![ss10](docs/screenshots/ss10.jpeg) | ![ss11](docs/screenshots/ss11.jpeg) |

| Cart (promo applied) | Checkout + map |
|:---:|:---:|
| ![ss12](docs/screenshots/ss12.jpeg) | ![ss13](docs/screenshots/ss13.jpeg) |

| Stripe payment | Order tracking (map) |
|:---:|:---:|
| ![ss14](docs/screenshots/ss14.jpeg) | ![ss15](docs/screenshots/ss15.jpeg) |

| Order tracking (dark) | Push notifications |
|:---:|:---:|
| ![ss16](docs/screenshots/ss16.jpeg) | ![ss17](docs/screenshots/ss17.jpeg) |

> Screenshots live in [`docs/screenshots/`](docs/screenshots/).

---

## How it works (high level)

```mermaid
flowchart LR
  subgraph Customer
    Feed[Reel feed]
    Cart[Cart]
    Pay[Stripe checkout]
    Track[Order tracking]
  end

  subgraph Owner
    Menu[Menu + promos]
    Orders[Orders inbox]
    Status[Advance status]
  end

  subgraph Supabase
    DB[(Postgres)]
    Storage[Video storage]
    Edge[order-status-notifier]
  end

  subgraph Firebase
    FCM[FCM push]
  end

  Feed --> Cart --> Pay --> DB
  Pay --> Track
  Menu --> DB
  Orders --> Status --> DB
  Status --> Edge --> FCM --> Track
  Menu --> Storage
  Feed --> Storage
```

1. Owner uploads dish **video** to Supabase Storage and sets price / delivery fee / optional **promo**.
2. Customer sees dishes in the **feed**, adds to cart, pays via **Stripe**, sets **map drop-off**.
3. Owner moves order through statuses; **edge function** sends **FCM** push on each change.
4. Customer sees **route map** when status is `out_for_delivery` and can **review** when `delivered`.

---

## Project structure

```
lib/
  screens/
    customer/     # Feed, cart, checkout, orders
    owner/        # Menu, orders, restaurant edit, add dish
  services/       # Supabase, Stripe, promos, reviews, FCM, …
  widgets/        # Maps, promo badges, shared UI
  bloc/           # Cart state
supabase/
  functions/      # Edge functions (e.g. order notifications)
docs/
  screenshots/    # README images (ss1–ss17)
```

---

## Tech stack

- [Flutter](https://flutter.dev)
- [Supabase](https://supabase.com)
- [Stripe](https://stripe.com)
- [OpenStreetMap](https://www.openstreetmap.org) / [Nominatim](https://nominatim.org)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)

---

## License

This project is for educational / portfolio use unless a license file is added separately.

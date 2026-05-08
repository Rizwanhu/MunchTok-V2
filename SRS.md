# Software Requirements Specification (SRS)
## Project: Food Discovery & Delivery App (Code Rush Hackathon)

### 1. Introduction

#### 1.1 Purpose
The purpose of this document is to define the software requirements for a new food-delivery mobile application. This app aims to solve the "discovery" problem in existing food delivery platforms by introducing a short-form vertical video feed (similar to TikTok/Instagram Reels) for Gen Z users to discover new food, while also providing a seamless ordering and real-time delivery tracking experience.

#### 1.2 Scope
The system is a core mobile application delivered as a single binary that supports two distinct user roles (Customer and Owner). It is backed by a **Hybrid Architecture** utilizing Firebase for Identity and Push Notifications, and Supabase for the real-time Relational Database. 

#### 1.3 Definitions, Acronyms, and Abbreviations
* **SRS**: Software Requirements Specification
* **NLP**: Natural Language Processing
* **LLM**: Large Language Model
* **APK**: Android Package Kit
* **ETA**: Estimated Time of Arrival

---

### 2. Overall Description

#### 2.1 Product Perspective
The product is a standalone mobile application built using cross-platform frameworks (like React Native or Flutter) or native technologies. It is backed by a **Hybrid Architecture**: **Firebase** handles Identity (Google Login) and Push Notifications, while **Supabase** provides the real-time Relational Database to ensure seamless synchronization between customers and restaurant owners.

#### 2.2 User Classes and Characteristics
* **Customer**: End-users looking to discover and order food. They expect a highly visual, fast, and intuitive interface with real-time feedback.
* **Restaurant Owner**: Business users who need to efficiently manage incoming orders, update order statuses, and add new menu items.

#### 2.3 Operating Environment
* **Mobile Platforms**: Android (APK) and/or iOS.
* **Backend**: Hybrid Cloud Backend (Firebase + Supabase).

#### 2.4 Assumptions and Dependencies
* Active internet connection is required for real-time sync and AI features.
* Access to a free-tier LLM API (OpenRouter, Gemini, OpenAI, Claude, etc.) for NLP search.
* Courier fleet is simulated entirely by the backend/shared state layer.

---

### 3. Functional Requirements

#### 3.1 User Authentication & Role Selection
* **FR-1.1 (Dual-Role Binary)**: The app must be a single binary providing a login screen with a role selector for 'Customer' and 'Owner' roles.

#### 3.2 Customer Flow: Discovery Feed
* **FR-2.1 (The Core Loop)**: The app must display a vertical full-screen video discovery feed of dishes for customers.
* **FR-2.2**: Users must be able to swipe up/down to advance to the next/previous video.
* **FR-2.3**: Each video must display the dish name, restaurant name, price, and a tappable "Add-to-Cart" button.
* **FR-2.4**: Videos must auto-play with sound on (muting is optional).
* **FR-2.5**: Tapping dish info must open a detail screen showing full description, restaurant, ratings, and an "Add-to-Cart" button.

#### 3.3 Customer Flow: Cart and Checkout
* **FR-3.1**: Users can add multiple items from the same restaurant.
* **FR-3.2**: If a user attempts to add items from a different restaurant, the app must prompt them (no silent merging).
* **FR-3.3**: The cart must provide quantity controls for each item.
* **FR-3.4**: The checkout screen must display a consistent price breakdown: subtotal, delivery fee, service fee, and total.
* **FR-3.5**: Checkout must lead to a confirmation screen displaying an order ID.

#### 3.4 Customer Flow: AI / NLP Search
* **FR-4.1 (AI/NLP Search)**: Customers must be able to search the menu using natural language (e.g., "spicy vegetarian under 500").
* **FR-4.2**: The system must parse the natural language query into structured filters (cuisine, dietary, price range, popularity, distance) and apply them to the menu. Substring matching is insufficient.

#### 3.5 Owner Flow: Order Management
* **FR-5.1**: Owners must see a list of incoming orders with status badges, sorted newest first.
* **FR-5.2**: Tapping an order must display items, customer name, delivery address, and total.
* **FR-5.3 (The Core Loop)**: Owners must have a single button to advance the order through a step-by-step status machine.
* **FR-5.4**: Owners can cancel an order from any state prior to `out_for_delivery`.

#### 3.6 Owner Flow: Menu Management
* **FR-6.1**: Owners must be able to view a list of dishes.
* **FR-6.2**: Owners must be able to add a new dish (name, price, photo/video, description, dietary flags).

#### 3.7 Order Status Machine & Courier Simulation
* **FR-7.1**: Orders must follow a strict status flow: `pending` → `confirmed` → `preparing` → `ready` → `out_for_delivery` → `delivered`.
* **FR-7.2**: The status machine must be enforced server-side. Customers cannot skip ahead.
* **FR-7.3 (1Hz Courier Simulator)**: When an order is marked `out_for_delivery`, the system must advance the courier position at a 1Hz frequency and push updates to the live map.
* **FR-7.4**: The system must automatically update the status to `delivered` when the courier reaches the dropoff point.

#### 3.8 Customer Flow: Order Tracking
* **FR-8.1**: The order detail screen must show a visual progress indicator for the current status.
* **FR-8.2**: Once dispatched, the app must display a map with a courier marker moving toward the customer, updated at 1Hz.
* **FR-8.3**: The marker motion must be interpolated between updates to look continuous (no position jumps).
* **FR-8.4**: Tapping the courier marker must show their name, vehicle type, and ETA.

---

### 4. Non-Functional Requirements

#### 4.1 Real-time Synchronization
* **NFR-1.1 (5-Second Sync)**: Newly added dishes must appear in the customer's feed within 5 seconds of being saved.
* **NFR-1.2**: State changes must reflect across devices with minimal lag using Supabase Realtime.

#### 4.2 Edge Cases & Reliability
* **NFR-2.1**: If a customer cancels a `pending` order, it goes to `cancelled` and disappears from the owner's list within 5 seconds.
* **NFR-2.2**: If a courier reaches the dropoff of a cancelled order, the status must remain `cancelled` (do not flip to `delivered`).
* **NFR-2.3**: If the app is killed and reopened, active order states must restore correctly, including the courier's live map position.
* **NFR-2.4**: For deliveries > 5 km, the app must either reject the order at checkout or cap the simulated courier speed to ensure a reasonable demo time.

---

### 5. System Architecture

#### 5.1 Hybrid Cloud Backend
* **Firebase**: Utilized exclusively for **Identity (Google Login)** and **Cloud Messaging (Push Notifications)**.
* **Supabase**: Serves as the primary **Real-time Relational Database** (PostgreSQL). It handles all core state, including order statuses, menu items, and courier coordinates, utilizing Supabase Realtime for live data broadcasting.
* **AI/NLP Service**: An external LLM API (e.g., OpenAI, Claude, Gemini) integrated to process natural language queries into structured JSON filters.

#### 5.2 Client Application
* **Dual-Role Binary**: A single mobile application package containing both the Customer and Owner interfaces. The UI dynamically renders the appropriate flows based on the user's selected role upon authentication.

---

### 6. Database Schema (Supabase)

To support the core loop, real-time tracking, and role management, the following minimal PostgreSQL schema will be implemented in Supabase. Note that authentication is handled by Firebase, but we store user profiles in Supabase to link them to orders and restaurants.

#### `users` (Synced from Firebase Auth)
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | Primary Key | Matches Firebase UID |
| `role` | `enum` | Not Null | `customer` or `owner` |
| `name` | `text` | | User's display name |
| `created_at` | `timestamp` | Default `now()` | |

#### `restaurants`
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | Primary Key | |
| `owner_id` | `uuid` | Foreign Key (`users.id`) | Links to the owner |
| `name` | `text` | Not Null | |
| `lat` | `float8` | Not Null | Restaurant latitude (Pickup point) |
| `lng` | `float8` | Not Null | Restaurant longitude (Pickup point) |

#### `dishes` (Menu Items)
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | Primary Key | |
| `restaurant_id` | `uuid` | Foreign Key (`restaurants.id`) | |
| `name` | `text` | Not Null | |
| `description` | `text` | | |
| `price` | `numeric` | Not Null | |
| `media_url` | `text` | Not Null | URL for vertical video or photo |
| `dietary_flags` | `text[]` | | Array of flags (e.g., `['vegetarian', 'spicy']`) |
| `created_at` | `timestamp` | Default `now()` | Used for the 5-second sync |

#### `orders`
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | Primary Key | |
| `customer_id` | `uuid` | Foreign Key (`users.id`) | |
| `restaurant_id` | `uuid` | Foreign Key (`restaurants.id`) | |
| `status` | `enum` | Not Null | `pending`, `confirmed`, `preparing`, `ready`, `out_for_delivery`, `delivered`, `cancelled` |
| `total_amount` | `numeric` | Not Null | |
| `dropoff_lat` | `float8` | Not Null | Customer's delivery latitude |
| `dropoff_lng` | `float8` | Not Null | Customer's delivery longitude |
| `courier_lat` | `float8` | | Current courier latitude (updated at 1Hz) |
| `courier_lng` | `float8` | | Current courier longitude (updated at 1Hz) |
| `created_at` | `timestamp` | Default `now()` | |

#### `order_items`
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | Primary Key | |
| `order_id` | `uuid` | Foreign Key (`orders.id`) | |
| `dish_id` | `uuid` | Foreign Key (`dishes.id`) | |
| `quantity` | `integer` | Not Null | |
| `price_at_time` | `numeric` | Not Null | Price when ordered |

---

### 7. Technical Workflow

#### 7.1 Authentication & Role Management
1. User authenticates via **Firebase Authentication** (Google Login).
2. The app prompts the user to select a role ('Customer' or 'Owner').
3. Role and user metadata are synced to the **Supabase** `users` table to maintain referential integrity with orders and restaurants.

#### 7.2 The Core Loop Workflow
* **Customer Discovery**: The app subscribes to the Supabase `dishes` table. Videos are fetched and displayed in a vertical discovery feed.
* **Owner Order Management**: The app subscribes to the Supabase `orders` table. Owners advance the step-by-step status machine (`pending` → `confirmed` → `preparing` → `ready` → `out_for_delivery` → `delivered`), triggering database updates that instantly reflect on the customer's tracking screen via Supabase Realtime.

#### 7.3 1Hz Courier Simulator Workflow
1. Owner marks an order as `out_for_delivery`.
2. A simulator process (running via an edge function or a dedicated backend worker) initializes the courier's route.
3. The simulator ticks at a **1Hz frequency**, calculating the new lat/lng based on constant speed.
4. At each tick, the simulator updates the `courier_lat` and `courier_lng` in the Supabase `orders` table.
5. **Supabase Realtime** pushes the coordinate updates to the customer's live map, where the client app interpolates the movement for smooth animation.

#### 7.4 AI/NLP Search Workflow
1. Customer inputs a natural language query (e.g., "spicy vegetarian under 500").
2. The app sends the raw string to the LLM API with a strict prompt to return a structured JSON object.
3. The LLM parses the intent and returns structured filters: `{ "dietary": ["vegetarian"], "flavor": ["spicy"], "max_price": 500 }`.
4. The app translates this JSON into a Supabase relational query to filter the `dishes` table and updates the video feed accordingly.

#### 7.5 5-Second Sync Workflow
1. Owner uploads a new dish (video/photo) and saves the details.
2. Data is inserted into the Supabase `dishes` table.
3. **Supabase Realtime** immediately broadcasts the `INSERT` event.
4. Active customer apps receive the broadcast and prepend the new dish to their vertical discovery feed, guaranteeing visibility within the **5-second SLA**.

---

### 8. Bonus Features (Optional / Tiebreakers)
* **BF-1**: Real Stripe integration (test mode) with payment method tokenization.
* **BF-2**: Push notifications for status changes (even in background) via Firebase Cloud Messaging.
* **BF-3**: Multiple saved addresses per customer with a default selector at checkout.
* **BF-4**: 1–5 star reviews with optional photos after delivery, displayed on dish details.
* **BF-5**: Promo codes validated against the backend at checkout.
* **BF-6**: Micro-interactions (e.g., animated swipe-to-add-to-cart on video with haptic feedback).
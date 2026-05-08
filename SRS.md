# Software Requirements Specification (SRS)
## Project: Food Discovery & Delivery App (Code Rush Hackathon)

### 1. Introduction

#### 1.1 Purpose
The purpose of this document is to define the software requirements for a new food-delivery mobile application. This app aims to solve the "discovery" problem in existing food delivery platforms by introducing a short-form vertical video feed (similar to TikTok/Instagram Reels) for Gen Z users to discover new food, while also providing a seamless ordering and real-time delivery tracking experience.

#### 1.2 Scope
The system is a core mobile application delivered as a single binary that supports two distinct user roles:
1. **Customers**: Can swipe through dish videos, add items to their cart, place orders, and track deliveries in real-time on a live map.
2. **Restaurant Owners**: Can view incoming orders, manage order statuses through the kitchen pipeline, and manage their menu (add new dishes with videos/photos).

The system includes a custom-built delivery courier simulator and integrates AI/NLP for natural language menu searching.

#### 1.3 Definitions, Acronyms, and Abbreviations
* **SRS**: Software Requirements Specification
* **NLP**: Natural Language Processing
* **LLM**: Large Language Model
* **APK**: Android Package Kit
* **ETA**: Estimated Time of Arrival

---

### 2. Overall Description

#### 2.1 Product Perspective
The product is a standalone mobile application (built using cross-platform frameworks like React Native or Flutter, or native technologies) backed by a cloud-based shared state layer (e.g., Firebase, Supabase, or custom backend) to ensure real-time synchronization between customers and restaurant owners.

#### 2.2 User Classes and Characteristics
* **Customer**: End-users looking to discover and order food. They expect a highly visual, fast, and intuitive interface with real-time feedback.
* **Restaurant Owner**: Business users who need to efficiently manage incoming orders, update order statuses, and add new menu items.

#### 2.3 Operating Environment
* **Mobile Platforms**: Android (APK) and/or iOS.
* **Backend**: Cloud backend capable of real-time data synchronization (WebSocket, FCM, Firestore, Supabase Realtime, etc.).

#### 2.4 Assumptions and Dependencies
* Active internet connection is required for real-time sync and AI features.
* Access to a free-tier LLM API (OpenRouter, Gemini, OpenAI, Claude, etc.) for NLP search.
* Courier fleet is simulated entirely by the backend/shared state layer.

---

### 3. Functional Requirements

#### 3.1 User Authentication & Role Selection
* **FR-1.1**: The app must provide a login screen with a role selector (Customer vs. Owner) OR provide pre-seeded accounts documented in the README.

#### 3.2 Customer Flow: Discovery Feed
* **FR-2.1**: The app must display a vertical full-screen video feed of dishes.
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
* **FR-3.6**: Payment can be simulated with a success button (mocked).

#### 3.4 Customer Flow: AI / NLP Search
* **FR-4.1**: Customers must be able to search the menu using natural language (e.g., "Something spicy and vegetarian under 500").
* **FR-4.2**: The system must parse the query using an LLM into structured filters (cuisine, dietary, price range, popularity, distance) and apply them to the menu. Substring matching is insufficient.

#### 3.5 Owner Flow: Order Management
* **FR-5.1**: Owners must see a list of incoming orders with status badges, sorted newest first.
* **FR-5.2**: Tapping an order must display items, customer name, delivery address, and total.
* **FR-5.3**: Owners must have a single button to advance the order status one step at a time.
* **FR-5.4**: Owners can cancel an order from any state prior to `out_for_delivery`.

#### 3.6 Owner Flow: Menu Management
* **FR-6.1**: Owners must be able to view a list of dishes.
* **FR-6.2**: Owners must be able to add a new dish (name, price, photo/video, description, dietary flags).
* **FR-6.3**: Newly added dishes must appear in the customer's discovery feed within 5 seconds.

#### 3.7 Order Status Machine & Courier Simulation
* **FR-7.1**: Orders must follow a strict status flow: `pending` → `confirmed` → `preparing` → `ready` → `out_for_delivery` → `delivered`.
* **FR-7.2**: The status machine must be enforced server-side. Customers cannot skip ahead.
* **FR-7.3**: When an order is marked `out_for_delivery`, the system must simulate a courier moving from the restaurant to the customer's address at a constant speed.
* **FR-7.4**: The simulator must advance active orders at 1 Hz or faster, updating the courier's lat/lng position and pushing the new state to watchers.
* **FR-7.5**: The system must automatically update the status to `delivered` when the courier reaches the dropoff point.

#### 3.8 Customer Flow: Order Tracking
* **FR-8.1**: The order detail screen must show a visual progress indicator for the current status.
* **FR-8.2**: Once dispatched, the app must display a map with a courier marker moving toward the customer.
* **FR-8.3**: The marker motion must be interpolated between updates to look continuous (no position jumps).
* **FR-8.4**: Tapping the courier marker must show their name, vehicle type, and ETA.

---

### 4. Non-Functional Requirements

#### 4.1 Real-time Synchronization
* **NFR-1.1**: The app must use real-time push technologies (WebSocket, FCM, Firestore, etc.) to keep Customer and Owner devices in sync.
* **NFR-1.2**: State changes must reflect across devices with minimal lag (polling at 5+ seconds is only acceptable as a fallback).

#### 4.2 Edge Cases & Reliability
* **NFR-2.1**: If a customer cancels a `pending` order, it goes to `cancelled` and disappears from the owner's list within 5 seconds.
* **NFR-2.2**: If a courier reaches the dropoff of a cancelled order, the status must remain `cancelled` (do not flip to `delivered`).
* **NFR-2.3**: If the app is killed and reopened, active order states must restore correctly, including the courier's live map position.
* **NFR-2.4**: For deliveries > 5 km, the app must either reject the order at checkout or cap the simulated courier speed to ensure a reasonable demo time (must be documented in README).

#### 4.3 UI/UX & Stability
* **NFR-3.1**: The app must not crash on launch.
* **NFR-3.2**: The UI must be stable and responsive on a physical device.

---

### 5. Bonus Features (Optional / Tiebreakers)
* **BF-1**: Real Stripe integration (test mode) with payment method tokenization.
* **BF-2**: Push notifications for status changes (even in background).
* **BF-3**: Multiple saved addresses per customer with a default selector at checkout.
* **BF-4**: 1–5 star reviews with optional photos after delivery, displayed on dish details.
* **BF-5**: Promo codes validated against the backend at checkout.
* **BF-6**: Micro-interactions (e.g., animated swipe-to-add-to-cart on video with haptic feedback).

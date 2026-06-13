# Customermates Pages & Modules Guide

This document outlines the frontend routing layout, UI page organization, and backend functional modularization of Customermates.

---

## 🗂️ Project Directory Structure

Customermates implements a clean, modular code layout, dividing domain features from framework routing:

```
├── app/                  # Next.js App Router endpoints & page layouts
│   ├── [locale]/         # Multilingual routing root (en, de, system)
│   │   ├── (protected)/  # Authenticated pages (dashboard, CRM tables)
│   │   ├── (public)/     # Public pages (auth, signup, waitlist, invitations)
│   │   └── (static)/     # Static content (docs via Fumadocs, legal, landing)
│   └── api/              # API endpoints (/auth, /v1, /cron)
├── components/           # Reusable UI component library (design tokens, forms)
├── core/                 # App core: DI containers, decorators, tenancy context, base classes
├── ee/                   # Enterprise Edition features (audit log, licensing, subscriptions)
├── features/             # Domain modules: repositories, interactors, schemas, and listeners
└── prisma/               # Database schemas, seeds, and migration scripts
```

---

## 🧭 Next.js UI Pages Overview

### 🔐 Authenticated Group (`(protected)`)

The routes inside `(protected)` require session credentials (managed via cookie session validation in `RouteGuardService`).

#### 1. Main Dashboard (`/dashboard`)
- **Purpose**: High-level telemetry of the company's CRM state.
- **Features**: Customizable grid layouts containing interactive Recharts widgets (Doughnut charts, Bar charts, metrics) aggregating deal value, quantity, or entity count.
- **Controls**: Date selectors, entity filters, and options to create templates or add new widgets.

#### 2. Contacts module (`/contacts` & `/contacts/[id]`)
- **Purpose**: Manage individual people profiles.
- **Features**: Paginated table view, advanced filters (logic operators `AND`/`OR`), markdown notes, custom field editors.
- **Interaction**: Directly link contacts to multiple Organizations, Deals, and Tasks.

#### 3. Organizations module (`/organizations` & `/organizations/[id]`)
- **Purpose**: Manage client companies.
- **Features**: Company profile fields, interactive lists of associated contacts, deals, and notes.

#### 4. Deals module (`/deals` & `/deals/[id]`)
- **Purpose**: Sales pipeline management.
- **Features**: Pipeline boards (Kanban) or tabular grids displaying deal names, values, associated services, and ownership.

#### 5. Services module (`/services` & `/services/[id]`)
- **Purpose**: Product catalog management.
- **Features**: Set base currency values, track quantities, and bundle services directly into deals.

#### 6. Tasks module (`/tasks` & `/tasks/[id]`)
- **Purpose**: Action item tracking.
- **Features**: Custom todo lists associated with contacts or deals.

#### 7. Profile Settings (`/profile`)
- **Purpose**: Personal settings.
- **Features**: User details, avatar upload, language preference, theme toggles, and API key generation.

#### 8. Company Console (`/company`)
- **Purpose**: Tenant-level workspace configurations.
- **Features**: 
  - **Custom Columns**: Create/manage custom field definitions (Currency, Link, Select fields) for any entity.
  - **Webhooks**: Register HTTPS listener endpoints for system events.
  - **Roles & Permissions**: Manage RBAC schemas.
  - **Members**: Invite new teammates and manage invitations.

---

## 🔓 Public & Static Groups

### 🚪 Public Group (`(public)`)
These endpoints are exposed to unauthenticated users or verify token validation via database hooks.
- **`/auth/signin` & `/auth/signup`**: Standard login/registration forms with Microsoft and Google OAuth providers.
- **`/auth/verify-email` & `/auth/reset-password`**: Flows to verify signup or handle password recovery.
- **`/invitation`**: Dynamic endpoint allowing users to accept workspace invitations using secure cryptographic tokens.
- **`/contact`**: Public contact inquiry form.

### 📄 Static Group (`(static)`)
Informational landing pages compiled at build time for optimal performance.
- **`/docs`**: Developer documentation, tool guides, and API schemas compiled and styled using **Fumadocs**.
- **`/pricing`**: Details about Customermates pricing tiers and subscription options.
- **`/privacy` & `/terms` & `/imprint`**: General legal compliance disclosures.

---

## 🛠️ Domain Modules (`features/`)

To enforce clean separation of concerns, the backend uses modularized boundaries under `/features`. Each module implements:

1. **Schemas (`*.schema.ts`)**: Define input validation, DTO (Data Transfer Object) structures, and serialization schemas using Zod.
2. **Interactors (`*.interactor.ts`)**: Encapsulate business logic rules and act as single-use interactors (use cases). They validate permissions, perform CRUD logic, and trigger domain events.
3. **Repositories (`*-repository.ts` / `*.repo.ts`)**: Abstract database interactions. Production implementations use Prisma to interface with PostgreSQL.
4. **Listeners (`listener/`)**: Event listeners that hook into system-wide lifecycle events (e.g. creating a default task checklist when a user is pending authorization).

### Key Modules

- **`features/auth`**: Interfaces with Better Auth to manage user sessions and passwords.
- **`features/company`**: Handles tenant settings, invitation tokens, and member management.
- **`features/custom-column`**: Coordinates user-defined columns, ensuring correct type mapping and storage within the custom field JSON payloads.
- **`features/webhook`**: Tracks outgoing webhook registrations and manages the cron-based queue of webhook retry and dispatch events.
- **`features/widget`**: Formulates dashboard widget schemas, layouts, and data aggregations.
- **`features/mcp-tools`**: Maps CRM entity interactors into standardized Model Context Protocol tools.

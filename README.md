<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="public/images/dark/customermates.svg">
    <source media="(prefers-color-scheme: light)" srcset="public/images/light/customermates.svg">
    <img src="public/images/light/customermates.svg" height="80" alt="Customermates Logo">
  </picture>
</p>

<h1 align="center">Customermates</h1>

<p align="center">
  <strong>The Developer-First Open-Source CRM for Modern Teams</strong>
</p>

<p align="center">
  <em>Equipped with AI Agents (MCP), Webhooks, n8n Automation, Robust Multi-Tenancy, and Clean Architecture.</em>
</p>

<p align="center">
  <a href="https://customermates.com">Website</a> •
  <a href="https://demo.customermates.com">Interactive Demo</a> •
  <a href="https://customermates.com/docs">Documentation Portal</a> •
  <a href="https://github.com/customermates/customermates">GitHub Repository</a> •
  <a href="https://youtu.be/A7juUe3Iaco">Video Walkthrough</a>
</p>

<hr />

Customermates is a modern Customer Relationship Management (CRM) platform built from the ground up to solve the complexity and bloated workflows of traditional enterprise CRMs. It provides clean, lightning-fast workflows for tracking **Contacts, Organizations, Deals, Services, and Tasks** without the enterprise overhead, while delivering first-class developer tooling: deep API access, event-driven webhooks, n8n integration, and native **Model Context Protocol (MCP)** tool exposure for AI agents.

Deploy it instantly on the managed **[Customermates Cloud](https://customermates.com)** or self-host on your own infrastructure using Docker and PostgreSQL.

---

## ✨ Key Features

- **Core CRM Entities**: Structured management of Contacts, Organizations, Deals, Services, and Tasks.
- **Model Context Protocol (MCP)**: Out-of-the-box MCP endpoint exposing 57 structured CRM tools directly to LLMs (Claude Desktop, Cursor, ChatGPT, etc.).
- **Developer-First API**: Fully-documented OpenAPI 3.1.0 REST interface authenticated via hashed API keys.
- **Event-Driven Webhooks**: Subscriptions with active diff tracing (before/after changes) to eliminate API polling.
- **Multi-Tenant Isolation**: Enforced single-tenant scoping at App, Prisma, and Interactor decorator levels.
- **Granular RBAC**: Role-based access control with resource/action permission rules (Contacts, Deals, Tasks, etc.).
- **Custom Columns**: Extensible schema with 8 distinct custom data types (Currency, Date, Link, Single-select, etc.).
- **Interactive Dashboards**: Real-time widgets aggregating deal values, quantities, and counts.
- **Enterprise-Ready (EE)**: Audit logging, Single Sign-On (SSO), and usage-based subscriptions (Lemon Squeezy).

---

## 🚀 Getting Started

### Quick Start Options

| Deployment Model | Setup Time | Best For | Link |
|---|---|---|---|
| **Customermates Cloud** | < 2 Minutes | Fast setup, automatic backups, zero maintenance, hosted in EU. | [Sign Up Now](https://customermates.com) |
| **Self-Hosted** | ~15 Minutes | Full data sovereignty, local servers, custom scaling. | [Self-Hosting Guide](#🐳-self-hosting) |

For details on differences, review the [Cloud vs. Self-Hosted Comparison](https://customermates.com/docs/self-hosting).

---

## 🐳 Self-Hosting

Deploy Customermates on your server using Caddy (for TLS/Reverse Proxy), Docker, and PostgreSQL.

### Prerequisites

- Docker Engine & Docker Compose v2+
- A domain name with DNS pointed to your server (for HTTPS/TLS)
- ~2 GB RAM, 2 CPU cores, and SSD storage

### Setup Instructions

1. Create a dedicated directory:
   ```bash
   mkdir customermates && cd customermates
   ```
2. Download the deployment templates:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/customermates/customermates/main/docker-compose.yml -o docker-compose.yml
   curl -fsSL https://raw.githubusercontent.com/customermates/customermates/main/.env.selfhost.template -o .env
   ```
3. Open `.env` and fill in the required environment variables:
   - `BASE_URL`: Public URL of your CRM (e.g., `https://crm.yourdomain.com`).
   - `BETTER_AUTH_SECRET`: Generate a secure key using `openssl rand -hex 32`.
   - `CRON_SECRET`: Generate a secure key for internal workers.
   - `POSTGRES_PASSWORD`: Choose a strong password.
   - `RESEND_API_KEY`: API Key from [Resend](https://resend.com) for authentication/invitations.
4. Run the containers:
   ```bash
   docker compose up -d
   ```
5. Customermates will automatically run migrations and start the application on port `4000`.

### Operations Commands

```bash
docker compose pull && docker compose up -d   # Pull updates and apply without downtime
docker compose restart                         # Restart application containers
docker compose logs -f app                     # Monitor real-time logs
```

---

## 🛠️ Development Setup

If you want to contribute, develop custom features, or build plugins, set up Customermates locally.

### Technical Stack
- **Framework**: Next.js 16 (App Router, Turbopack)
- **Database**: PostgreSQL with Prisma ORM
- **Authentication**: Better Auth
- **AI/LLM**: AI SDK, Model Context Protocol SDK
- **Styling**: TailwindCSS & Sass
- **Package Manager**: Yarn

### Setup

1. Clone the repository and install dependencies:
   ```bash
   git clone https://github.com/customermates/customermates.git
   cd customermates
   yarn install
   ```
2. Set up your local `.env` using the cloud or self-host template:
   ```bash
   cp .env.selfhost.template .env
   ```
3. Start the Next.js development server:
   ```bash
   yarn dev
   ```
4. View the dashboard locally at `http://localhost:4000`.

### Available Scripts

- `yarn dev`: Launches Next.js dev server on port 4000.
- `yarn build`: Compiles production assets and generates OpenAPI/docs manifests.
- `yarn openapi:generate`: Regenerates OpenAPI schemas from Zod objects.
- `yarn db:reset`: Drops, recreates, and seeds the local database.
- `yarn db:reseed`: Reseeds the database with mock records.
- `yarn test`: Runs the test suite via Vitest.
- `yarn lint`: Runs ESLint with standard configurations.

---

## 📚 Technical Documentation Directory

For deep architectural and developer-level specifications, see the dedicated documentation files:

1. 📂 **[System Architecture](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/documentation/SYSTEM_ARCHITECTURE.md)**: Architectural breakdown of multi-tenancy, clean architecture, RBAC, domain event loops, and MCP implementation.
2. 📂 **[REST API Reference](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/documentation/API_DOCUMENTATION.md)**: Full REST API specs for Contacts, Deals, Tasks, Users, and Webhooks.
3. 📂 **[Database Schema Design](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/documentation/DATABASE_SCHEMA.sql)**: Raw production-ready SQL layouts for PostgreSQL and MySQL.
4. 📂 **[Modules & Pages Guide](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/documentation/PAGES_MODULES.md)**: Breakdown of file layout, Next.js routing, pages, and modular directory structures.

---

## 📄 Licensing & Contribution

Customermates is published under a dual open-core model:
- **Community Core**: Licensed under the [AGPLv3](./LICENSE) License.
- **Enterprise Features (`ee/`)**: Covered under the commercial license terms in [ee/LICENSE.md](./ee/LICENSE.md).

For contributions, please sign the Contributor License Agreement in [`.github/CLA.md`](./.github/CLA.md).
# Crm-Customermates

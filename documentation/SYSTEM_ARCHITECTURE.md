# Customermates System Architecture Overview

This document describes the architectural patterns, multi-tenant isolation mechanics, security policies, and integrations of the Customermates CRM system.

---

## 🏗️ Core Architectural Design

Customermates is built as a modular Next.js application following **Clean Architecture** patterns. By separating HTTP routing from core domain interactors, the system achieves testability and clean boundary separation.

```mermaid
graph TD
    UI[Next.js App Router UI] --> Interactors[Interactors / Use Cases]
    REST[REST API Endpoints] --> Interactors
    MCP[MCP Endpoint / AI Tools] --> Interactors
    Interactors --> Repositories[Repositories - Prisma/PG]
    Interactors --> Services[Domain Services - Auth, Email, Events]
    Repositories --> DB[(PostgreSQL Database)]
```

### Modular Directory Setup
- **App Router Routing Layer (`app/`)**: Handles HTTP requests, Next.js server actions, page layouts, and internationalized routing (`next-intl`).
- **Domain Interactor Layer (`features/*/get`, `features/*/upsert`, etc.)**: Encapsulates single-purpose use cases (e.g., `CreateContactInteractor`, `GetDealByIdInteractor`). These interactors run inside a **Tenant Context** and apply permission rules.
- **Repository Interface Layer (`features/*/*-repository.ts` / `prisma-*.repository.ts`)**: Decouples the database engine (Prisma/PostgreSQL) from the business logic layer.
- **Shared Infrastructure (`core/`)**: Houses global singletons, error handling, validation filters, database adapters, and the Better Auth setup.

---

## 🔒 Multi-Tenancy & Data Isolation

Customermates enforces strict multi-tenancy at the database and application layers, ensuring a tenant's data cannot leak or be accessed by unauthorized sessions.

### 1. The Tenancy Context (`AsyncLocalStorage`)
When an API request or page load initiates, Customermates resolves the user's session. The resulting user profile and company context are stored in an **`AsyncLocalStorage`** container (`tenantStorage` inside [tenant-context.ts](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/core/decorators/tenant-context.ts)). 
This context remains bound to the execution thread, allowing subsequent layers to query the tenant's metadata without passing variables manually down the call stack.

### 2. Automatic Prisma Scoping Extension
To prevent developers from accidentally querying across company boundaries, the database connection is wrapped in a Prisma Client Extension ([db.ts](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/prisma/db.ts)):

- **Write Guard**: For any insert, update, or batch write operation, the extension checks if `companyId` matches the tenant user's `companyId` in the local storage context. Any mismatch immediately aborts and throws an exception.
- **Read Guard**: For select and filter queries, the extension intercepts the query AST at runtime and injects `companyId` inside the `where` constraints automatically.

> [!WARNING]
> Database queries that do not supply a `companyId` (where it is required for validation) or try to query another tenant's `companyId` will throw an error at the database adapter level, preventing cross-tenant leakage.

---

## 🔑 Authentication & API Key Integrity

Customermates supports three distinct mechanisms to resolve identity, all handled via **Better Auth**:

1. **Session Cookies (UI)**: Signed, HTTP-only, `Secure` cookie sets (`app.session_token`) with standard CSRF protection.
2. **Social OAuth Integrations**: Standard integrations for Google and Microsoft OAuth provider flows.
3. **API Keys (`x-api-key`)**: Used by developers and external AI integrations. 
   - Keys use a recognizable, secure prefix (e.g., `cm_live_...`).
   - The key is SHA-256 hashed at rest inside the database (`Apikey` table) and compared in constant-time checks during request resolution.

---

## 🛡️ Authorization & Role-Based Access Control (RBAC)

Customermates implements granular Resource/Action authorization:

### 1. Resources & Actions
- **Resources**: `contacts`, `deals`, `organizations`, `services`, `users`, `company`, `tasks`, `api`, `auditLog`.
- **Actions**: `create`, `readOwn`, `readAll`, `update`, `delete`.

### 2. Declarative Decorator Validation
Interactors are decorated with `@TentantInteractor({ resource, action })` ([tenant-interactor.decorator.ts](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/core/decorators/tenant-interactor.decorator.ts)). The decorator intercepts invocation, retrieves user details from the tenancy context, verifies the user's role permissions against the required resource/action, and aborts with a `ForbiddenError` (HTTP 403) if unauthorized.

---

## 🤖 Model Context Protocol (MCP) Integration

Exposing CRM details to LLMs (Claude, Cursor, ChatGPT) is handled natively via the **Model Context Protocol (MCP)** endpoint at `/api/v1/mcp`.

```mermaid
sequenceDiagram
    participant Agent as LLM/MCP Client (Cursor, Claude)
    participant Server as Customermates Server (/api/v1/mcp)
    participant Auth as Auth & Tenancy Context
    participant Interactor as Tenant Scoped Interactor
    
    Agent->>Server: HTTP POST /mcp (Header x-api-key)
    Server->>Auth: Validate Key & Bind Tenant Context
    Auth-->>Server: Context Active (User/Company)
    Server->>Interactor: Invoke Target Tool
    Interactor-->>Server: Return Structured JSON
    Server-->>Agent: JSON-RPC Response Payload
```

### Safety Guardrails
- **Imperative Naming**: Exposes clear tool names (e.g., `create_contacts`, `delete_widget`) instead of generic routes, allowing models to select the correct tool.
- **Relationship Safety**: LLMs are restricted from setting relationships to `null`. Deletion tools require explicit ID arrays, preventing bulk destruction.
- **Error Routing**: Wrong custom column update requests (e.g., updating a currency column with a date tool) are intercepted, returning helpful hints to guide the LLM.

---

## ⚡ Event-Driven Architecture & Webhook Queues

Customermates handles writes and background operations asynchronously via a decoupling event service:

### 1. Domain Event Lifecycle
Write interactors publish domain events (e.g., `DomainEvent.CONTACT_CREATED`) via the **`EventService`** ([event.service.ts](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/features/event/event.service.ts)):
- Resolves matching `taskListeners` in-memory.
- Commits audit trail logs (`AuditLog` table) for compliance tracking.
- Inserts formatted payloads into the webhook delivery table (`WebhookDelivery` table) in a `pending` state.

### 2. Outgoing Webhook Workers
A cron job calls `ProcessWebhookDeliveriesInteractor` to process the queue:
- **Concurrency & Claiming**: Claims a batch of jobs in a thread-safe manner, marking them as `processing`.
- **Cryptographic Signature**: Computes a SHA-256 HMAC signature of the JSON request payload using the tenant webhook's registered `secret`.
- **Transmission**: Dispatches the payload to the target URL with the signature in the `X-Webhook-Signature` header.
- **Logging**: Updates the delivery status (`success` or `failed`) along with HTTP status codes and responses.

# Customermates REST API v1 Reference Manual

This documentation provides comprehensive details for integrating with the Customermates REST API. The API is designed around REST principles, using standard HTTP verbs, JSON request/response formats, and standard status codes.

---

## 🔐 Authentication & Global Configurations

### Base URL
All API requests must be sent to the following base endpoint:
```
https://<your-domain>/api/v1
```
*(If running locally: `http://localhost:4000/api/v1`)*

### Authentication
Customermates uses API Key Authentication.
1. Generate an API Key from the User Profile page in the UI.
2. Include the key in the `x-api-key` header for every HTTP request.

```http
x-api-key: cm_live_a7f3b2c9...
Content-Type: application/json
```

> [!IMPORTANT]
> Keep your API keys secure. Hashed representations are stored in the database, meaning they cannot be recovered if lost. If leaked, immediately revoke the key and generate a new one.

---

## 🚫 Standard Status Codes & Error Formats

Customermates endpoints return uniform HTTP status codes indicating success or failure.

| HTTP Status | Meaning | Description |
|---|---|---|
| **200 OK** | Success | Request succeeded. Returns the requested resource or listing. |
| **201 Created** | Success | Resource created successfully. Returns the new object. |
| **400 Bad Request** | Validation Failure | Parameter missing or invalid format. Returns a validation error message. |
| **401 Unauthorized** | Authentication Error | Missing or invalid `x-api-key` header. |
| **403 Forbidden** | Authorization Error | The authenticated user does not have permission for the resource/action. |
| **404 Not Found** | Resource Missing | The requested resource ID does not exist or belongs to another company. |
| **500 Internal Error** | Server Error | An unexpected server error occurred. |

### Validation/Error Payload Format
When an API error occurs (e.g., status `400`), the API returns a string message describing the validation failure or error code:
```json
"Invalid UUID format for 'organizationIds[0]'"
```
Or for authorization failures (status `403`):
```json
"Forbidden: Insufficient permissions to read contacts"
```

---

## 👥 Contacts API

Manage customer contacts.

### 1. Create Contact
* **Endpoint**: `POST /contacts`
* **Request Payload**:
```json
{
  "firstName": "Jane",
  "lastName": "Doe",
  "emails": ["jane.doe@example.com"],
  "notes": "## Customer Profile\nAcquired via Q2 outbound marketing campaign.",
  "organizationIds": ["a9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "userIds": ["u9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "dealIds": ["d9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "taskIds": [],
  "customFieldValues": [
    {
      "columnId": "c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d",
      "value": "Enterprise Prospect"
    }
  ]
}
```
* **Response (201 Created)**: Returns the complete Contact object.

### 2. Batch Operations
To perform bulk actions, use the `/many` endpoint.

* **Create Multiple**: `POST /contacts/many`
  * **Payload**: Array of contact objects: `[ { ...CreatePayload }, ... ]`
* **Update Multiple**: `PUT /contacts/many`
  * **Payload**: Array of contact objects containing the `id`: `[ { "id": "...", "firstName": "Jane", ... }, ... ]`
* **Delete Multiple**: `DELETE /contacts/many`
  * **Payload**: Array of UUIDs to delete: `["id-1", "id-2", ...]`

### 3. Search & List Contacts
* **Endpoint**: `POST /contacts/search`
* **Payload**: Supports pagination, filters, and sorting:
```json
{
  "searchTerm": "Jane",
  "pagination": {
    "page": 1,
    "limit": 50
  },
  "sortDescriptor": {
    "column": "lastName",
    "direction": "ascending"
  },
  "filters": {
    "logic": "and",
    "rules": [
      { "field": "emails", "operator": "contains", "value": "@example.com" }
    ]
  }
}
```
* **Response (200 OK)**:
```json
{
  "items": [
    {
      "id": "e0b1c2d3-4e5f-6a7b-8c9d-0e1f2a3b4c5d",
      "firstName": "Jane",
      "lastName": "Doe",
      "emails": ["jane.doe@example.com"],
      "notes": "Markdown notes...",
      "createdAt": "2026-06-11T20:12:24Z",
      "updatedAt": "2026-06-11T20:12:24Z",
      "organizations": [{ "id": "...", "name": "Initech" }],
      "users": [{ "id": "...", "firstName": "Julia", "lastName": "Smith", "email": "julia@example.com" }],
      "deals": [{ "id": "...", "name": "Q2 SaaS Contract" }],
      "tasks": [],
      "customFieldValues": [{ "columnId": "...", "value": "Enterprise Prospect" }]
    }
  ],
  "total": 1
}
```

### 4. Single Contact Operations
* **Get by ID**: `GET /contacts/{id}`
  * **Response**: Returns contact details plus available custom columns:
    ```json
    {
      "contact": { ...ContactDto },
      "customColumns": [ ...CustomColumnDefinitions ]
    }
    ```
* **Update by ID**: `PUT /contacts/{id}`
  * **Payload**: Partial or full Contact fields (similar to create payload).
* **Delete by ID**: `DELETE /contacts/{id}`

---

## 🏢 Organizations API

Manage customer accounts and companies.

### Endpoints Structure
* **Create**: `POST /organizations`
* **Batch Operations**:
  * `POST /organizations/many` (Create bulk)
  * `PUT /organizations/many` (Update bulk)
  * `DELETE /organizations/many` (Delete bulk)
* **Search/Query**: `POST /organizations/search`
* **Get Custom Configurations**: `GET /organizations/configuration`
* **Single Org Actions**:
  * `GET /organizations/{id}`
  * `PUT /organizations/{id}`
  * `DELETE /organizations/{id}`

### Example Create Payload
```json
{
  "name": "Acme Corporation",
  "notes": "Acme is a global supplier of industrial tools.",
  "contactIds": ["c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "dealIds": [],
  "taskIds": [],
  "customFieldValues": []
}
```

---

## 💼 Deals API

Track sales opportunities, pipelines, and revenue.

### Endpoints Structure
* **Create**: `POST /deals`
* **Batch Operations**:
  * `POST /deals/many`, `PUT /deals/many`, `DELETE /deals/many`
* **Search/Query**: `POST /deals/search`
* **Get Configurations**: `GET /deals/configuration`
* **Single Deal Actions**:
  * `GET /deals/{id}`, `PUT /deals/{id}`, `DELETE /deals/{id}`

### Example Create Payload
```json
{
  "name": "Enterprise Subscription Plan",
  "totalValue": 12000.00,
  "totalQuantity": 1,
  "notes": "Yearly billing, 100 user licenses.",
  "organizationIds": ["o9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "contactIds": ["c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "userIds": ["u9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "serviceIds": ["s9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "taskIds": [],
  "customFieldValues": []
}
```

---

## 🛠️ Services API

Manage product catalogs, offerings, or consulting units.

### Endpoints Structure
* **Create**: `POST /services`
* **Batch Operations**:
  * `POST /services/many`, `PUT /services/many`, `DELETE /services/many`
* **Search/Query**: `POST /services/search`
* **Get Configurations**: `GET /services/configuration`
* **Single Service Actions**:
  * `GET /services/{id}`, `PUT /services/{id}`, `DELETE /services/{id}`

### Example Create Payload
```json
{
  "name": "Cloud Setup & Training Integration",
  "amount": 2500.00,
  "notes": "Flat one-time onboarding fee.",
  "userIds": ["u9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "dealIds": [],
  "taskIds": []
}
```

---

## 📝 Tasks API

Lightweight task management for users and client entities.

### Endpoints Structure
* **Create**: `POST /tasks`
* **Batch Operations**:
  * `POST /tasks/many`, `PUT /tasks/many`, `DELETE /tasks/many`
* **Search/Query**: `POST /tasks/search`
* **Get Configurations**: `GET /tasks/configuration`
* **Single Task Actions**:
  * `GET /tasks/{id}`, `PUT /tasks/{id}`, `DELETE /tasks/{id}`

### Example Create Payload
```json
{
  "name": "Send Q2 Proposal Draft",
  "type": "custom",
  "notes": "Follow up with details discussed during the kickoff call.",
  "userIds": ["u9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "contactIds": ["c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "organizationIds": [],
  "dealIds": ["d9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d"],
  "serviceIds": []
}
```

---

## 🤖 Model Context Protocol (MCP) API

Integrate external LLMs (Claude Code, Cursor, ChatGPT) directly with your CRM data.

* **Endpoint**: `/mcp`
* **Supported Methods**: `GET` (Tool discovery), `POST` (Tool invocation)
* **Authentication**: Expose via the `x-api-key` header in the MCP client configurations.

For setup details, see [System Architecture Guide](file:///c:/Users/mamou/Desktop/Pre%20code/n8n/customermates/documentation/SYSTEM_ARCHITECTURE.md).

---

## ⚡ Outgoing Webhooks

Whenever write operations occur on entities, Customermates dispatches real-time HTTPS webhooks to your specified listener URLs.

### Supported Events
- `contact.created`, `contact.updated`, `contact.deleted`
- `organization.created`, `organization.updated`, `organization.deleted`
- `deal.created`, `deal.updated`, `deal.deleted`
- `service.created`, `service.updated`, `service.deleted`
- `task.created`, `task.updated`, `task.deleted`

### Event Diffs (`changes` object)
For update events (`*.updated`), Customermates includes a `changes` payload demonstrating the properties that changed:
```json
{
  "event": "contact.updated",
  "entityId": "c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d",
  "companyId": "comp-uuid",
  "timestamp": "2026-06-11T20:14:06Z",
  "payload": {
    "contact": {
      "id": "c9b0c1d2-3e4f-5a6b-7c8d-9e0f1a2b3c4d",
      "firstName": "Jane",
      "lastName": "Smith",
      "emails": ["jane.smith@newdomain.com"]
    },
    "changes": {
      "lastName": {
        "from": "Doe",
        "to": "Smith"
      },
      "emails": {
        "from": ["jane.doe@example.com"],
        "to": ["jane.smith@newdomain.com"]
      }
    }
  }
}
```

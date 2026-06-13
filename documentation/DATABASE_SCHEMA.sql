-- =============================================================================
-- CUSTOMERMATES DATABASE SCHEMA DESIGN
-- This file contains production-level SQL scripts for both PostgreSQL and MySQL.
-- Enforces multi-tenancy, Clean Architecture relations, and index optimizations.
-- =============================================================================

-- =============================================================================
-- PART 1: POSTGRESQL DDL SCHEMA (Primary Datastore)
-- =============================================================================

-- --- 1. Enumerated Types & Custom Functions ---

CREATE TYPE "WebhookDeliveryStatus" AS ENUM ('pending', 'processing', 'success', 'failed');
CREATE TYPE "Resource" AS ENUM ('contacts', 'deals', 'organizations', 'services', 'users', 'company', 'tasks', 'api', 'auditLog');
CREATE TYPE "Action" AS ENUM ('create', 'readOwn', 'readAll', 'update', 'delete');
CREATE TYPE "Locale" AS ENUM ('system', 'de', 'en');
CREATE TYPE "Theme" AS ENUM ('system', 'dark', 'light');
CREATE TYPE "Status" AS ENUM ('active', 'inactive', 'pendingAuthorization');
CREATE TYPE "CountryCode" AS ENUM (
  'af', 'ao', 'al', 'ad', 'ae', 'ar', 'am', 'ag', 'au', 'at', 'az', 'bi', 'be', 'bj', 
  'bf', 'bd', 'bg', 'bh', 'bs', 'ba', 'by', 'bz', 'bo', 'br', 'bb', 'bn', 'bt', 'bw', 
  'cf', 'ca', 'ch', 'cl', 'cn', 'ci', 'cm', 'cd', 'cg', 'co', 'km', 'cv', 'cr', 'cu', 
  'cy', 'cz', 'de', 'dj', 'dm', 'dk', 'do', 'dz', 'ec', 'eg', 'er', 'es', 'ee', 'et', 
  'fi', 'fj', 'fr', 'fm', 'ga', 'gb', 'ge', 'gh', 'gn', 'gm', 'gw', 'gq', 'gr', 'gd', 
  'gt', 'gy', 'hn', 'hr', 'ht', 'hu', 'id', 'in', 'ie', 'ir', 'iq', 'is', 'il', 'it', 
  'jm', 'jo', 'jp', 'ke', 'kg', 'kh', 'ki', 'kn', 'kp', 'kr', 'kw', 'kz', 'la', 'lb', 
  'lc', 'li', 'lk', 'lr', 'ls', 'lt', 'lu', 'lv', 'ly', 'ma', 'mc', 'md', 'me', 'mg', 
  'mh', 'mk', 'ml', 'mm', 'mn', 'mr', 'mt', 'mu', 'mv', 'mw', 'mx', 'my', 'mz', 'na', 
  'ne', 'ng', 'ni', 'nl', 'no', 'np', 'nr', 'nz', 'om', 'pa', 'pe', 'pg', 'ph', 'pk', 
  'pl', 'pt', 'pw', 'py', 'qa', 'ro', 'rs', 'ru', 'rw', 'sa', 'sb', 'sc', 'sd', 'se', 
  'sg', 'si', 'sk', 'sl', 'sm', 'sn', 'so', 'sr', 'ss', 'st', 'sv', 'sy', 'sz', 'td', 
  'tg', 'th', 'tj', 'tl', 'tm', 'tn', 'to', 'tr', 'tt', 'tv', 'tz', 'ua', 'ug', 'us', 
  'uy', 'uz', 'va', 'vc', 've', 'vn', 'vu', 'ws', 'ye', 'za', 'zm', 'zw'
);
CREATE TYPE "TaskType" AS ENUM ('userPendingAuthorization', 'custom');
CREATE TYPE "CustomColumnType" AS ENUM ('currency', 'date', 'dateRange', 'dateTime', 'dateTimeRange', 'email', 'plain', 'link', 'phone', 'singleSelect');
CREATE TYPE "EntityType" AS ENUM ('contact', 'organization', 'deal', 'service', 'task');
CREATE TYPE "Currency" AS ENUM ('eur', 'usd', 'gbp', 'jpy', 'cny', 'inr', 'brl', 'cad', 'aud', 'chf', 'sek', 'nok', 'dkk', 'pln', 'czk', 'huf', 'try', 'twd', 'zar', 'mxn', 'krw', 'hkd', 'sgd', 'nzd', 'aed', 'sar', 'ils');
CREATE TYPE "WidgetGroupByType" AS ENUM ('contact', 'organization', 'deal', 'service', 'customColumn', 'none');
CREATE TYPE "AggregationType" AS ENUM ('count', 'dealValue', 'dealQuantity');
CREATE TYPE "SubscriptionStatus" AS ENUM ('trial', 'active', 'cancelled', 'expired', 'pastDue', 'unPaid');
CREATE TYPE "SalesType" AS ENUM ('product', 'service');

-- Helper function for search optimization on array columns
CREATE OR REPLACE FUNCTION emails_to_search_text(emails TEXT[]) RETURNS TEXT AS $$
BEGIN
  RETURN array_to_string(emails, ' ');
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Custom field range helper functions
CREATE OR REPLACE FUNCTION custom_field_range_start(val TEXT) RETURNS TEXT AS $$
BEGIN
  RETURN split_part(val, ',', 1);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

CREATE OR REPLACE FUNCTION custom_field_range_end(val TEXT) RETURNS TEXT AS $$
BEGIN
  RETURN split_part(val, ',', 2);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- --- 2. Tables & Constraints ---

-- Tenant Organization
CREATE TABLE "Company" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "name" VARCHAR(255),
  "country" "CountryCode" NOT NULL DEFAULT 'de',
  "currency" "Currency" NOT NULL DEFAULT 'eur',
  "street" VARCHAR(255),
  "city" VARCHAR(255),
  "postalCode" VARCHAR(50),
  "vatNumber" VARCHAR(100),
  "website" VARCHAR(255),
  "phone" VARCHAR(100),
  "email" VARCHAR(255),
  "salesType" "SalesType",
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Identity / Better Auth Tables
CREATE TABLE "AuthUser" (
  "id" VARCHAR(255) PRIMARY KEY,
  "name" VARCHAR(255) NOT NULL,
  "email" VARCHAR(255) NOT NULL,
  "emailVerified" BOOLEAN NOT NULL DEFAULT false,
  "image" TEXT,
  "companyId" VARCHAR(255),
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX "authuser_email_key" ON "AuthUser"("email");
CREATE INDEX "authuser_email_idx" ON "AuthUser"("email");

CREATE TABLE "AuthSession" (
  "id" VARCHAR(255) PRIMARY KEY,
  "expiresAt" TIMESTAMP NOT NULL,
  "token" TEXT NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL,
  "ipAddress" VARCHAR(45),
  "userAgent" TEXT,
  "userId" VARCHAR(255) NOT NULL,
  FOREIGN KEY ("userId") REFERENCES "AuthUser"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "authsession_token_key" ON "AuthSession"("token");
CREATE INDEX "authsession_userid_idx" ON "AuthSession"("userId");
CREATE INDEX "authsession_token_idx" ON "AuthSession"("token");

CREATE TABLE "AuthAccount" (
  "id" VARCHAR(255) PRIMARY KEY,
  "accountId" VARCHAR(255) NOT NULL,
  "providerId" VARCHAR(255) NOT NULL,
  "userId" VARCHAR(255) NOT NULL,
  "accessToken" TEXT,
  "refreshToken" TEXT,
  "idToken" TEXT,
  "accessTokenExpiresAt" TIMESTAMP,
  "refreshTokenExpiresAt" TIMESTAMP,
  "scope" TEXT,
  "password" TEXT,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL,
  FOREIGN KEY ("userId") REFERENCES "AuthUser"("id") ON DELETE CASCADE
);
CREATE INDEX "authaccount_userid_idx" ON "AuthAccount"("userId");

CREATE TABLE "AuthVerification" (
  "id" VARCHAR(255) PRIMARY KEY,
  "identifier" VARCHAR(255) NOT NULL,
  "value" TEXT NOT NULL,
  "expiresAt" TIMESTAMP NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX "authverification_identifier_idx" ON "AuthVerification"("identifier");

-- Developer API Keys
CREATE TABLE "Apikey" (
  "id" VARCHAR(255) PRIMARY KEY,
  "name" VARCHAR(255),
  "start" VARCHAR(10),
  "prefix" VARCHAR(10),
  "key" VARCHAR(255) NOT NULL,
  "userId" VARCHAR(255) NOT NULL,
  "refillInterval" INTEGER,
  "refillAmount" INTEGER,
  "lastRefillAt" TIMESTAMP,
  "enabled" BOOLEAN DEFAULT true,
  "rateLimitEnabled" BOOLEAN DEFAULT true,
  "rateLimitTimeWindow" INTEGER DEFAULT 86400000,
  "rateLimitMax" INTEGER DEFAULT 10,
  "requestCount" INTEGER DEFAULT 0,
  "remaining" INTEGER,
  "lastRequest" TIMESTAMP,
  "expiresAt" TIMESTAMP,
  "createdAt" TIMESTAMP NOT NULL,
  "updatedAt" TIMESTAMP NOT NULL,
  "permissions" TEXT,
  "metadata" TEXT,
  FOREIGN KEY ("userId") REFERENCES "AuthUser"("id") ON DELETE CASCADE
);
CREATE INDEX "apikey_key_idx" ON "Apikey"("key");
CREATE INDEX "apikey_userid_idx" ON "Apikey"("userId");

-- Roles and RBAC Permissions
CREATE TABLE "UserRole" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "name" VARCHAR(255) NOT NULL,
  "description" TEXT,
  "isSystemRole" BOOLEAN NOT NULL DEFAULT false,
  "companyId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "userrole_name_company_key" ON "UserRole"("name", "companyId");
CREATE INDEX "userrole_company_idx" ON "UserRole"("companyId");
CREATE INDEX "userrole_company_system_idx" ON "UserRole"("companyId", "isSystemRole");

CREATE TABLE "RolePermission" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "roleId" UUID NOT NULL,
  "companyId" UUID NOT NULL,
  "resource" "Resource" NOT NULL,
  "action" "Action" NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("roleId") REFERENCES "UserRole"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "roleperm_role_resource_action_key" ON "RolePermission"("roleId", "resource", "action");
CREATE INDEX "roleperm_role_idx" ON "RolePermission"("roleId");
CREATE INDEX "roleperm_company_idx" ON "RolePermission"("companyId");
CREATE INDEX "roleperm_company_res_act_idx" ON "RolePermission"("companyId", "resource", "action");
CREATE INDEX "roleperm_res_act_idx" ON "RolePermission"("resource", "action");

-- Application Users (Scoped inside Company)
CREATE TABLE "User" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "email" VARCHAR(255) NOT NULL UNIQUE,
  "firstName" VARCHAR(255) NOT NULL,
  "lastName" VARCHAR(255) NOT NULL,
  "companyId" UUID NOT NULL,
  "roleId" UUID,
  "status" "Status" NOT NULL DEFAULT 'pendingAuthorization',
  "displayLanguage" "Locale" NOT NULL DEFAULT 'system',
  "formattingLocale" "Locale" NOT NULL DEFAULT 'system',
  "theme" "Theme" NOT NULL DEFAULT 'system',
  "country" "CountryCode" NOT NULL DEFAULT 'de',
  "avatarUrl" VARCHAR(255),
  "agreeToTerms" BOOLEAN NOT NULL DEFAULT false,
  "lastActiveAt" TIMESTAMP,
  "welcomeEmailSentAt" TIMESTAMP,
  "trialExpiredOfferSentAt" TIMESTAMP,
  "trialInactivationReminderSentAt" TIMESTAMP,
  "trialInactivationNoticeSentAt" TIMESTAMP,
  "onboardingWizardCompletedAt" TIMESTAMP,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE,
  FOREIGN KEY ("roleId") REFERENCES "UserRole"("id") ON SET NULL
);
CREATE INDEX "user_company_idx" ON "User"("companyId");
CREATE INDEX "user_company_status_idx" ON "User"("companyId", "status");
CREATE INDEX "user_role_idx" ON "User"("roleId");

-- Personalization Configurations (P13n)
CREATE TABLE "P13n" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "userId" UUID NOT NULL,
  "companyId" UUID NOT NULL,
  "p13nId" VARCHAR(255) NOT NULL,
  "filters" JSONB,
  "savedFilterPresets" JSONB,
  "searchTerm" TEXT,
  "sortDescriptor" JSONB,
  "pagination" JSONB,
  "columnOrder" TEXT[],
  "columnWidths" JSONB,
  "hiddenColumns" TEXT[],
  "viewMode" VARCHAR(50) DEFAULT 'table',
  "groupingColumnId" VARCHAR(255),
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "p13n_comp_user_p13n_key" ON "P13n"("companyId", "userId", "p13nId");
CREATE INDEX "p13n_company_idx" ON "P13n"("companyId");
CREATE INDEX "p13n_user_idx" ON "P13n"("userId");

-- CRM Entities

-- Tasks
CREATE TABLE "Task" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "type" "TaskType" NOT NULL,
  "companyId" UUID NOT NULL,
  "name" VARCHAR(255) NOT NULL,
  "relatedUserId" UUID,
  "notes" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE,
  FOREIGN KEY ("relatedUserId") REFERENCES "User"("id") ON SET NULL
);
CREATE INDEX "task_company_idx" ON "Task"("companyId");
CREATE INDEX "task_type_company_idx" ON "Task"("type", "companyId");
CREATE INDEX "task_related_user_idx" ON "Task"("relatedUserId");

-- Contacts
CREATE TABLE "Contact" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "firstName" VARCHAR(255) NOT NULL,
  "lastName" VARCHAR(255) NOT NULL,
  "emails" TEXT[] DEFAULT '{}',
  "emailsText" TEXT GENERATED ALWAYS AS (emails_to_search_text(emails)) STORED,
  "companyId" UUID NOT NULL,
  "notes" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "contact_company_idx" ON "Contact"("companyId");
CREATE INDEX "contact_firstname_idx" ON "Contact"("firstName");
CREATE INDEX "contact_lastname_idx" ON "Contact"("lastName");
CREATE INDEX "contact_emails_idx" ON "Contact" USING gin ("emails");
CREATE INDEX "contact_emailstext_idx" ON "Contact"("emailsText");

-- Organizations
CREATE TABLE "Organization" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "name" VARCHAR(255) NOT NULL,
  "companyId" UUID NOT NULL,
  "notes" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "org_company_idx" ON "Organization"("companyId");
CREATE INDEX "org_name_idx" ON "Organization"("name");

-- Deals
CREATE TABLE "Deal" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "name" VARCHAR(255) NOT NULL,
  "totalValue" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  "totalQuantity" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  "companyId" UUID NOT NULL,
  "notes" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "deal_company_idx" ON "Deal"("companyId");
CREATE INDEX "deal_name_idx" ON "Deal"("name");
CREATE INDEX "deal_created_idx" ON "Deal"("createdAt");
CREATE INDEX "deal_totalvalue_idx" ON "Deal"("totalValue");
CREATE INDEX "deal_totalqty_idx" ON "Deal"("totalQuantity");

-- Services
CREATE TABLE "Service" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "name" VARCHAR(255) NOT NULL,
  "amount" DOUBLE PRECISION NOT NULL,
  "companyId" UUID NOT NULL,
  "notes" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "service_company_idx" ON "Service"("companyId");
CREATE INDEX "service_name_idx" ON "Service"("name");

-- Custom Column Management
CREATE TABLE "CustomColumn" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "label" VARCHAR(255) NOT NULL,
  "type" "CustomColumnType" NOT NULL,
  "entityType" "EntityType" NOT NULL,
  "options" JSONB,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "custcol_company_idx" ON "CustomColumn"("companyId");
CREATE INDEX "custcol_comp_entity_idx" ON "CustomColumn"("companyId", "entityType");

CREATE TABLE "CustomFieldValue" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "entityType" "EntityType" NOT NULL,
  "columnId" UUID NOT NULL,
  "value" TEXT,
  "rangeStart" TEXT GENERATED ALWAYS AS (custom_field_range_start(value)) STORED,
  "rangeEnd" TEXT GENERATED ALWAYS AS (custom_field_range_end(value)) STORED,
  "numericValue" DECIMAL(20, 4),
  "type" "CustomColumnType" NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  "contactId" UUID,
  "organizationId" UUID,
  "dealId" UUID,
  "serviceId" UUID,
  "taskId" UUID,
  FOREIGN KEY ("columnId") REFERENCES "CustomColumn"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE,
  FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE CASCADE,
  FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("serviceId") REFERENCES "Service"("id") ON DELETE CASCADE,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE
);
CREATE INDEX "cfv_entity_col_idx" ON "CustomFieldValue"("entityType", "columnId");
CREATE INDEX "cfv_column_idx" ON "CustomFieldValue"("columnId");
CREATE INDEX "cfv_col_value_idx" ON "CustomFieldValue"("columnId", "value");
CREATE INDEX "cfv_value_idx" ON "CustomFieldValue"("value");
CREATE INDEX "cfv_range_start_idx" ON "CustomFieldValue"("rangeStart");
CREATE INDEX "cfv_range_end_idx" ON "CustomFieldValue"("rangeEnd");
CREATE INDEX "cfv_company_idx" ON "CustomFieldValue"("companyId");
CREATE INDEX "cfv_contact_idx" ON "CustomFieldValue"("contactId");
CREATE INDEX "cfv_org_idx" ON "CustomFieldValue"("organizationId");
CREATE INDEX "cfv_deal_idx" ON "CustomFieldValue"("dealId");
CREATE INDEX "cfv_service_idx" ON "CustomFieldValue"("serviceId");
CREATE INDEX "cfv_task_idx" ON "CustomFieldValue"("taskId");

-- --- 3. Junction Tables (M:N Relations) ---

-- Service - Deal
CREATE TABLE "ServiceDeal" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "serviceId" UUID NOT NULL,
  "dealId" UUID NOT NULL,
  "quantity" DOUBLE PRECISION NOT NULL DEFAULT 1.0,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("serviceId") REFERENCES "Service"("id") ON DELETE CASCADE,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "svc_deal_key" ON "ServiceDeal"("serviceId", "dealId");
CREATE INDEX "svc_deal_deal_idx" ON "ServiceDeal"("dealId");
CREATE INDEX "svc_deal_svc_idx" ON "ServiceDeal"("serviceId");
CREATE INDEX "svc_deal_company_idx" ON "ServiceDeal"("companyId");

-- Service - User
CREATE TABLE "ServiceUser" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "serviceId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("serviceId") REFERENCES "Service"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "svc_user_key" ON "ServiceUser"("serviceId", "userId");
CREATE INDEX "svc_user_svc_idx" ON "ServiceUser"("serviceId");
CREATE INDEX "svc_user_user_idx" ON "ServiceUser"("userId");
CREATE INDEX "svc_user_company_idx" ON "ServiceUser"("companyId");

-- Deal - Organization
CREATE TABLE "DealOrganization" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "dealId" UUID NOT NULL,
  "organizationId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "deal_org_key" ON "DealOrganization"("dealId", "organizationId");
CREATE INDEX "deal_org_deal_idx" ON "DealOrganization"("dealId");
CREATE INDEX "deal_org_org_idx" ON "DealOrganization"("organizationId");
CREATE INDEX "deal_org_company_idx" ON "DealOrganization"("companyId");

-- Deal - User
CREATE TABLE "DealUser" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "dealId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "deal_user_key" ON "DealUser"("dealId", "userId");
CREATE INDEX "deal_user_deal_idx" ON "DealUser"("dealId");
CREATE INDEX "deal_user_user_idx" ON "DealUser"("userId");
CREATE INDEX "deal_user_company_idx" ON "DealUser"("companyId");

-- Deal - Contact
CREATE TABLE "DealContact" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "dealId" UUID NOT NULL,
  "contactId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "deal_contact_key" ON "DealContact"("dealId", "contactId");
CREATE INDEX "deal_contact_deal_idx" ON "DealContact"("dealId");
CREATE INDEX "deal_contact_contact_idx" ON "DealContact"("contactId");
CREATE INDEX "deal_contact_company_idx" ON "DealContact"("companyId");

-- Contact - User
CREATE TABLE "ContactUser" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "contactId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "contact_user_key" ON "ContactUser"("contactId", "userId");
CREATE INDEX "contact_user_contact_idx" ON "ContactUser"("contactId");
CREATE INDEX "contact_user_user_idx" ON "ContactUser"("userId");
CREATE INDEX "contact_user_company_idx" ON "ContactUser"("companyId");

-- Organization - User
CREATE TABLE "OrganizationUser" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "organizationId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "org_user_key" ON "OrganizationUser"("organizationId", "userId");
CREATE INDEX "org_user_org_idx" ON "OrganizationUser"("organizationId");
CREATE INDEX "org_user_user_idx" ON "OrganizationUser"("userId");
CREATE INDEX "org_user_company_idx" ON "OrganizationUser"("companyId");

-- Task - User
CREATE TABLE "TaskUser" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "taskId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "task_user_key" ON "TaskUser"("taskId", "userId");
CREATE INDEX "task_user_task_idx" ON "TaskUser"("taskId");
CREATE INDEX "task_user_user_idx" ON "TaskUser"("userId");
CREATE INDEX "task_user_company_idx" ON "TaskUser"("companyId");

-- Task - Contact
CREATE TABLE "TaskContact" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "taskId" UUID NOT NULL,
  "contactId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE,
  FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "task_contact_key" ON "TaskContact"("taskId", "contactId");
CREATE INDEX "task_contact_task_idx" ON "TaskContact"("taskId");
CREATE INDEX "task_contact_contact_idx" ON "TaskContact"("contactId");
CREATE INDEX "task_contact_company_idx" ON "TaskContact"("companyId");

-- Task - Organization
CREATE TABLE "TaskOrganization" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "taskId" UUID NOT NULL,
  "organizationId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE,
  FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "task_org_key" ON "TaskOrganization"("taskId", "organizationId");
CREATE INDEX "task_org_task_idx" ON "TaskOrganization"("taskId");
CREATE INDEX "task_org_org_idx" ON "TaskOrganization"("organizationId");
CREATE INDEX "task_org_company_idx" ON "TaskOrganization"("companyId");

-- Task - Deal
CREATE TABLE "TaskDeal" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "taskId" UUID NOT NULL,
  "dealId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE,
  FOREIGN KEY ("dealId") REFERENCES "Deal"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "task_deal_key" ON "TaskDeal"("taskId", "dealId");
CREATE INDEX "task_deal_task_idx" ON "TaskDeal"("taskId");
CREATE INDEX "task_deal_deal_idx" ON "TaskDeal"("dealId");
CREATE INDEX "task_deal_company_idx" ON "TaskDeal"("companyId");

-- Task - Service
CREATE TABLE "TaskService" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "taskId" UUID NOT NULL,
  "serviceId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE,
  FOREIGN KEY ("serviceId") REFERENCES "Service"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "task_service_key" ON "TaskService"("taskId", "serviceId");
CREATE INDEX "task_service_task_idx" ON "TaskService"("taskId");
CREATE INDEX "task_service_svc_idx" ON "TaskService"("serviceId");
CREATE INDEX "task_service_company_idx" ON "TaskService"("companyId");

-- Contact - Organization
CREATE TABLE "ContactOrganization" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "contactId" UUID NOT NULL,
  "organizationId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE CASCADE,
  FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE UNIQUE INDEX "contact_org_key" ON "ContactOrganization"("contactId", "organizationId");
CREATE INDEX "contact_org_contact_idx" ON "ContactOrganization"("contactId");
CREATE INDEX "contact_org_org_idx" ON "ContactOrganization"("organizationId");
CREATE INDEX "contact_org_company_idx" ON "ContactOrganization"("companyId");

-- --- 4. System & Integration Tables ---

-- Invite Tokens
CREATE TABLE "InviteToken" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "token" VARCHAR(255) NOT NULL UNIQUE,
  "companyId" UUID NOT NULL,
  "createdById" UUID NOT NULL,
  "expiresAt" TIMESTAMP NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE,
  FOREIGN KEY ("createdById") REFERENCES "User"("id") ON DELETE CASCADE
);
CREATE INDEX "invtoken_company_idx" ON "InviteToken"("companyId");
CREATE INDEX "invtoken_comp_expires_idx" ON "InviteToken"("companyId", "expiresAt");
CREATE INDEX "invtoken_expires_idx" ON "InviteToken"("expiresAt");

-- Enterprise Audit Log
CREATE TABLE "AuditLog" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "event" VARCHAR(255) NOT NULL,
  "eventData" JSONB NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "companyId" UUID NOT NULL,
  "userId" UUID NOT NULL,
  "entityId" VARCHAR(255) NOT NULL,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE,
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE
);
CREATE INDEX "audit_event_idx" ON "AuditLog"("event");
CREATE INDEX "audit_company_idx" ON "AuditLog"("companyId");
CREATE INDEX "audit_user_idx" ON "AuditLog"("userId");
CREATE INDEX "audit_entity_idx" ON "AuditLog"("entityId");

-- Dashboard Widgets
CREATE TABLE "Widget" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "userId" UUID NOT NULL,
  "companyId" UUID NOT NULL,
  "name" VARCHAR(255) NOT NULL,
  "entityType" "EntityType" NOT NULL,
  "entityFilters" JSONB,
  "dealFilters" JSONB,
  "displayOptions" JSONB,
  "groupByType" "WidgetGroupByType" NOT NULL,
  "groupByCustomColumnId" UUID,
  "aggregationType" "AggregationType" NOT NULL,
  "layout" JSONB,
  "data" JSONB,
  "isTemplate" BOOLEAN NOT NULL DEFAULT false,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE,
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "widget_user_idx" ON "Widget"("userId");
CREATE INDEX "widget_company_idx" ON "Widget"("companyId");
CREATE INDEX "widget_company_template_idx" ON "Widget"("companyId", "isTemplate");
CREATE INDEX "widget_company_entity_idx" ON "Widget"("companyId", "entityType");

-- Webhooks & Deliveries
CREATE TABLE "Webhook" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "url" VARCHAR(2048) NOT NULL,
  "description" TEXT,
  "events" TEXT[] DEFAULT '{}',
  "secret" VARCHAR(255),
  "enabled" BOOLEAN NOT NULL DEFAULT true,
  "companyId" UUID NOT NULL,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "webhook_company_idx" ON "Webhook"("companyId");

CREATE TABLE "WebhookDelivery" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "url" VARCHAR(2048) NOT NULL,
  "companyId" UUID NOT NULL,
  "event" VARCHAR(255) NOT NULL,
  "requestBody" JSONB NOT NULL,
  "statusCode" INTEGER,
  "responseMessage" TEXT,
  "success" BOOLEAN NOT NULL DEFAULT false,
  "status" "WebhookDeliveryStatus" NOT NULL DEFAULT 'pending',
  "lockedAt" TIMESTAMP,
  "deliveredAt" TIMESTAMP,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "wh_delivery_company_idx" ON "WebhookDelivery"("companyId");
CREATE INDEX "wh_delivery_created_idx" ON "WebhookDelivery"("createdAt");
CREATE INDEX "wh_delivery_status_locked_idx" ON "WebhookDelivery"("status", "lockedAt");
CREATE INDEX "wh_delivery_comp_created_idx" ON "WebhookDelivery"("companyId", "createdAt");

-- Enterprise Subscription billing
CREATE TABLE "Subscription" (
  "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "companyId" UUID NOT NULL UNIQUE,
  "lemonSqueezyId" VARCHAR(255) UNIQUE,
  "lemonSqueezyVariantId" VARCHAR(255),
  "status" "SubscriptionStatus" NOT NULL DEFAULT 'trial',
  "quantity" INTEGER,
  "trialEndDate" TIMESTAMP,
  "currentPeriodEnd" TIMESTAMP,
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  "updatedAt" TIMESTAMP NOT NULL DEFAULT NOW(),
  FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE
);
CREATE INDEX "sub_company_idx" ON "Subscription"("companyId");
CREATE INDEX "sub_lemonsqueezy_idx" ON "Subscription"("lemonSqueezyId");


-- =============================================================================
-- PART 2: MYSQL DDL SCHEMA (Alternative Datastore)
-- =============================================================================

-- MySQL implementation does not support native custom Enum types. Enums are defined 
-- inline in tables using standard `ENUM(...)` declarations. Arrays are handled via JSON.

/*

-- Setup database
CREATE DATABASE IF NOT EXISTS customermates;
USE customermates;

-- Company
CREATE TABLE Company (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(255),
  country VARCHAR(5) NOT NULL DEFAULT 'de',
  currency VARCHAR(5) NOT NULL DEFAULT 'eur',
  street VARCHAR(255),
  city VARCHAR(255),
  postalCode VARCHAR(50),
  vatNumber VARCHAR(100),
  website VARCHAR(255),
  phone VARCHAR(100),
  email VARCHAR(255),
  salesType ENUM('product', 'service'),
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB;

-- Better Auth user
CREATE TABLE AuthUser (
  id VARCHAR(255) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  emailVerified TINYINT(1) NOT NULL DEFAULT 0,
  image TEXT,
  companyId VARCHAR(255),
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  INDEX idx_authuser_email (email)
) ENGINE=InnoDB;

-- Session
CREATE TABLE AuthSession (
  id VARCHAR(255) PRIMARY KEY,
  expiresAt DATETIME(3) NOT NULL,
  token VARCHAR(255) NOT NULL UNIQUE,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  ipAddress VARCHAR(45),
  userAgent TEXT,
  userId VARCHAR(255) NOT NULL,
  FOREIGN KEY (userId) REFERENCES AuthUser(id) ON DELETE CASCADE,
  INDEX idx_authsession_userId (userId),
  INDEX idx_authsession_token (token)
) ENGINE=InnoDB;

-- Account
CREATE TABLE AuthAccount (
  id VARCHAR(255) PRIMARY KEY,
  accountId VARCHAR(255) NOT NULL,
  providerId VARCHAR(255) NOT NULL,
  userId VARCHAR(255) NOT NULL,
  accessToken TEXT,
  refreshToken TEXT,
  idToken TEXT,
  accessTokenExpiresAt DATETIME(3),
  refreshTokenExpiresAt DATETIME(3),
  scope TEXT,
  password TEXT,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (userId) REFERENCES AuthUser(id) ON DELETE CASCADE,
  INDEX idx_authaccount_userId (userId)
) ENGINE=InnoDB;

-- Verification
CREATE TABLE AuthVerification (
  id VARCHAR(255) PRIMARY KEY,
  identifier VARCHAR(255) NOT NULL,
  value TEXT NOT NULL,
  expiresAt DATETIME(3) NOT NULL,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  INDEX idx_verification_identifier (identifier)
) ENGINE=InnoDB;

-- API Key
CREATE TABLE Apikey (
  id VARCHAR(255) PRIMARY KEY,
  name VARCHAR(255),
  `start` VARCHAR(10),
  prefix VARCHAR(10),
  `key` VARCHAR(255) NOT NULL,
  userId VARCHAR(255) NOT NULL,
  refillInterval INT,
  refillAmount INT,
  lastRefillAt DATETIME(3),
  enabled TINYINT(1) DEFAULT 1,
  rateLimitEnabled TINYINT(1) DEFAULT 1,
  rateLimitTimeWindow INT DEFAULT 86400000,
  rateLimitMax INT DEFAULT 10,
  requestCount INT DEFAULT 0,
  remaining INT,
  lastRequest DATETIME(3),
  expiresAt DATETIME(3),
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  permissions TEXT,
  metadata TEXT,
  FOREIGN KEY (userId) REFERENCES AuthUser(id) ON DELETE CASCADE,
  INDEX idx_apikey_key (`key`),
  INDEX idx_apikey_userId (userId)
) ENGINE=InnoDB;

-- Role
CREATE TABLE UserRole (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  isSystemRole TINYINT(1) NOT NULL DEFAULT 0,
  companyId VARCHAR(36) NOT NULL,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  UNIQUE KEY uq_role_name_company (name, companyId),
  INDEX idx_role_company (companyId)
) ENGINE=InnoDB;

-- RolePermission
CREATE TABLE RolePermission (
  id VARCHAR(36) PRIMARY KEY,
  roleId VARCHAR(36) NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  resource ENUM('contacts', 'deals', 'organizations', 'services', 'users', 'company', 'tasks', 'api', 'auditLog') NOT NULL,
  action ENUM('create', 'readOwn', 'readAll', 'update', 'delete') NOT NULL,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  FOREIGN KEY (roleId) REFERENCES UserRole(id) ON DELETE CASCADE,
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  UNIQUE KEY uq_role_res_act (roleId, resource, action),
  INDEX idx_permission_role (roleId),
  INDEX idx_permission_company (companyId)
) ENGINE=InnoDB;

-- User
CREATE TABLE User (
  id VARCHAR(36) PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  firstName VARCHAR(255) NOT NULL,
  lastName VARCHAR(255) NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  roleId VARCHAR(36),
  status ENUM('active', 'inactive', 'pendingAuthorization') NOT NULL DEFAULT 'pendingAuthorization',
  displayLanguage ENUM('system', 'de', 'en') NOT NULL DEFAULT 'system',
  formattingLocale ENUM('system', 'de', 'en') NOT NULL DEFAULT 'system',
  theme ENUM('system', 'dark', 'light') NOT NULL DEFAULT 'system',
  country VARCHAR(5) NOT NULL DEFAULT 'de',
  avatarUrl VARCHAR(255),
  agreeToTerms TINYINT(1) NOT NULL DEFAULT 0,
  lastActiveAt DATETIME(3),
  welcomeEmailSentAt DATETIME(3),
  trialExpiredOfferSentAt DATETIME(3),
  trialInactivationReminderSentAt DATETIME(3),
  trialInactivationNoticeSentAt DATETIME(3),
  onboardingWizardCompletedAt DATETIME(3),
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  FOREIGN KEY (roleId) REFERENCES UserRole(id) ON SET NULL,
  INDEX idx_user_company (companyId),
  INDEX idx_user_company_status (companyId, status)
) ENGINE=InnoDB;

-- P13n
CREATE TABLE P13n (
  id VARCHAR(36) PRIMARY KEY,
  userId VARCHAR(36) NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  p13nId VARCHAR(255) NOT NULL,
  filters JSON,
  savedFilterPresets JSON,
  searchTerm TEXT,
  sortDescriptor JSON,
  pagination JSON,
  columnOrder JSON, -- Stored as JSON array in MySQL
  columnWidths JSON,
  hiddenColumns JSON, -- Stored as JSON array in MySQL
  viewMode VARCHAR(50) DEFAULT 'table',
  groupingColumnId VARCHAR(255),
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (userId) REFERENCES User(id) ON DELETE CASCADE,
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  UNIQUE KEY uq_p13n_comp_user (companyId, userId, p13nId),
  INDEX idx_p13n_company (companyId),
  INDEX idx_p13n_user (userId)
) ENGINE=InnoDB;

-- Task
CREATE TABLE Task (
  id VARCHAR(36) PRIMARY KEY,
  type ENUM('userPendingAuthorization', 'custom') NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  name VARCHAR(255) NOT NULL,
  relatedUserId VARCHAR(36),
  notes JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  FOREIGN KEY (relatedUserId) REFERENCES User(id) ON SET NULL,
  INDEX idx_task_company (companyId)
) ENGINE=InnoDB;

-- Contact
CREATE TABLE Contact (
  id VARCHAR(36) PRIMARY KEY,
  firstName VARCHAR(255) NOT NULL,
  lastName VARCHAR(255) NOT NULL,
  emails JSON, -- Stored as JSON Array of Strings in MySQL
  companyId VARCHAR(36) NOT NULL,
  notes JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  INDEX idx_contact_company (companyId),
  INDEX idx_contact_name (firstName, lastName)
) ENGINE=InnoDB;

-- Organization
CREATE TABLE Organization (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  notes JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  INDEX idx_org_company (companyId),
  INDEX idx_org_name (name)
) ENGINE=InnoDB;

-- Deal
CREATE TABLE Deal (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  totalValue DOUBLE NOT NULL DEFAULT 0.0,
  totalQuantity DOUBLE NOT NULL DEFAULT 0.0,
  companyId VARCHAR(36) NOT NULL,
  notes JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  INDEX idx_deal_company (companyId),
  INDEX idx_deal_name (name)
) ENGINE=InnoDB;

-- Service
CREATE TABLE Service (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  amount DOUBLE NOT NULL,
  companyId VARCHAR(36) NOT NULL,
  notes JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  INDEX idx_svc_company (companyId)
) ENGINE=InnoDB;

-- Custom Columns
CREATE TABLE CustomColumn (
  id VARCHAR(36) PRIMARY KEY,
  label VARCHAR(255) NOT NULL,
  type ENUM('currency', 'date', 'dateRange', 'dateTime', 'dateTimeRange', 'email', 'plain', 'link', 'phone', 'singleSelect') NOT NULL,
  entityType ENUM('contact', 'organization', 'deal', 'service', 'task') NOT NULL,
  options JSON,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  companyId VARCHAR(36) NOT NULL,
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  INDEX idx_cc_company (companyId),
  INDEX idx_cc_comp_entity (companyId, entityType)
) ENGINE=InnoDB;

-- Custom Field Value
CREATE TABLE CustomFieldValue (
  id VARCHAR(36) PRIMARY KEY,
  entityType ENUM('contact', 'organization', 'deal', 'service', 'task') NOT NULL,
  columnId VARCHAR(36) NOT NULL,
  value TEXT,
  numericValue DECIMAL(20, 4),
  type ENUM('currency', 'date', 'dateRange', 'dateTime', 'dateTimeRange', 'email', 'plain', 'link', 'phone', 'singleSelect') NOT NULL,
  createdAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updatedAt DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  companyId VARCHAR(36) NOT NULL,
  contactId VARCHAR(36),
  organizationId VARCHAR(36),
  dealId VARCHAR(36),
  serviceId VARCHAR(36),
  taskId VARCHAR(36),
  FOREIGN KEY (columnId) REFERENCES CustomColumn(id) ON DELETE CASCADE,
  FOREIGN KEY (companyId) REFERENCES Company(id) ON DELETE CASCADE,
  FOREIGN KEY (contactId) REFERENCES Contact(id) ON DELETE CASCADE,
  FOREIGN KEY (organizationId) REFERENCES Organization(id) ON DELETE CASCADE,
  FOREIGN KEY (dealId) REFERENCES Deal(id) ON DELETE CASCADE,
  FOREIGN KEY (serviceId) REFERENCES Service(id) ON DELETE CASCADE,
  FOREIGN KEY (taskId) REFERENCES Task(id) ON DELETE CASCADE,
  INDEX idx_cfv_col (columnId),
  INDEX idx_cfv_company (companyId),
  INDEX idx_cfv_entities (contactId, organizationId, dealId, serviceId, taskId)
) ENGINE=InnoDB;

-- Junction tables (omitted keys details for space, exact duplicate structures from Postgres but using VARCHAR(36) for IDs)
-- ...

*/

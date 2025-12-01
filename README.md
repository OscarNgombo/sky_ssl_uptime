# Uptime Monitoring & SSL Check - Installation Guide

A comprehensive guide to installing and configuring the Uptime Monitoring and SSL Check application.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Database Setup](#database-setup)
3. [Backend Installation](#backend-installation)
4. [Frontend Installation](#frontend-installation)
5. [Initial Configuration](#initial-configuration)
6. [Verification](#verification)
7. [API Documentation](#api-documentation)
8. [System Architecture](#system-architecture)
9. [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before you begin, ensure you have the following installed:

- **Java 17+** (for backend)
- **PostgreSQL 14+**
- **Node.js 18+** and pnpm (for frontend)
- **Git** (for cloning repositories)
- **Maven 3.8+** (for building the backend)

### Required Access

- Request collaborator access to the private backend repository from the repository owner
- Ensure you have database admin privileges to create schemas and tables

---

## Database Setup

### Step 1: Install Database Connector

First, install the required database connector library:

**Follow the detailed installation guide:**

```bash
git clone https://github.com/OscarNgombo/dbConnector.git
cd dbConnector
```

[DB Connector Installation Guide](db-connector-thin-jar-user-guide.md)

### Step 2: Initialize Database Schema

Once PostgreSQL is running and the connector is installed:

1. **Create a new database** (if not exists):

   ```sql
   CREATE DATABASE uptime_monitoring;
   ```

2. **Run the DDL script** to create all tables, functions, and partitions:

   ```bash
   psql -U postgres -d uptime_monitoring -f init.sql
   ```

   **DDL Script:** [init.sql](init.sql)

   This script creates:
   - Core tables (users, services, probes, etc.)
   - Partitioned tables for uptime_checks and ssl_checks
   - Materialized views for statistics
   - Database functions and triggers

---

## Backend Installation

### Step 1: Clone the Repository

Request collaborator access to the private repository, then clone:

```bash
git clone https://github.com/OscarNgombo/uptime_monitoring.git
cd uptime_monitoring
```

🔒 **Note:** This is a private repository. Contact the repository owner if you don't have access.

### Step 2: Configure the Application

Create a configuration file based on the provided template:

**Configuration Template:** [config.xml](config.xml)

1. **Copy the template**:

   ```bash
   cp config.xml.example config.xml
   ```

2. **Edit database connection details**:

   ```xml
   <database>
     <host>localhost</host>
     <port>5432</port>
     <name>uptime_monitoring</name>
     <user>your_db_user</user>
     <password>your_db_password</password>
   </database>
   ```

3. **Configure email settings** (for notifications):

   ```xml
   <smtp>
     <smtp_host>smtp.gmail.com</smtp_host>
     <smtp_port>587</smtp_port>
     <username>your_email@example.com</username>
     <password>your_app_password</password>
   </smtp>
   ```

4. **Set application port** (default: 9876):

   ```xml
   <server>
     <port>9876</port>
   </server>
   ```

💡 **Tip:** Check the [DB Connector documentation](installationGuide.md) for additional configuration options available in the module.

### Step 3: Build the Application

Follow the instructions in the backend repository's README:

```bash
# Install dependencies and build
mvn clean install

# Or build without running tests
mvn clean install -DskipTests
```

### Step 4: Create Initial Data

Before starting the application, set up essential system data:

#### A. Create Default User

Execute the following SQL to create an initial admin user:

```sql
INSERT INTO users (username, email, password_hash, role, is_active, created_at)
VALUES (
  'admin',
  'admin@example.com',
  -- Use bcrypt hash for 'admin123' or your preferred password
  '$2a$10$...',  
  'ADMIN',
  true,
  NOW()
);
```

#### B. Create Default Probe Types

Create the required probe nodes with exact names:

```sql
-- Create uptime_check probe
INSERT INTO probes (probe_name, probe_type, description, is_active)
VALUES (
  'uptime_check',
  'HTTP',
  'Default uptime monitoring probe',
  true
);

-- Create ssl_check probe
INSERT INTO probes (probe_name, probe_type, description, is_active)
VALUES (
  'ssl_check',
  'SSL',
  'Default SSL certificate monitoring probe',
  true
);
```

⚠️ **Important:** Use these exact names: `uptime_check` and `ssl_check` (case-sensitive)

#### C. Populate Audit Log Types

Insert standard audit log event types:

```sql
INSERT INTO audit_log_types (type_name, description) VALUES
('USER_LOGIN', 'User authentication event'),
('USER_LOGOUT', 'User logout event'),
('SERVICE_CREATED', 'New service created'),
('SERVICE_UPDATED', 'Service configuration updated'),
('SERVICE_DELETED', 'Service removed'),
('ALERT_TRIGGERED', 'Alert notification sent'),
('CONFIG_CHANGED', 'System configuration modified');
```

### Step 5: Start the Backend

Run the application:

```bash
# Using Maven
mvn clean package

# and run the JAR directly
java -jar target/uptime_monitoring-1.0-SNAPSHOT.jar
```

The backend should start on `http://localhost:9876` (or your configured port).

### Step 6: Verify Welcome Email

Check the email inbox of the default user you created. You should receive a welcome email confirming:

- Account activation
- Login credentials
- Link to the application

---

## Frontend Installation

### Step 1: Clone the Frontend Repository

```bash
git clone https://github.com/OscarNgombo/umsc.git
cd umsc
```

### Step 2: Install Dependencies

```bash
pnpm install
```

### Step 3: Configure Environment

Create a `.env` file in the frontend root:

```env
VITE_API_BASE_URL=http://localhost:9876
```

### Step 4: Start the Frontend

```bash
pnpm run dev
```

The frontend should be accessible at `http://localhost:3000` (or the port shown in terminal).

### Step 5: Follow Frontend README

Refer to the frontend repository's README for additional setup instructions and configuration options.

---

## Initial Configuration

### First Login

1. Navigate to `http://localhost:3000`
2. Log in with the admin credentials you created
3. You'll be redirected to the dashboard

### Add Your First Service

1. Go to **Services** → **Add Service**
2. Fill in:
   - **Service Name**: e.g., "My API Server"
   - **URL**: e.g., "<https://api.example.com>"
   - **Check Interval**: e.g., 5 minutes
3. Click **Save**

### Configure Notifications

1. Go to **Settings** → **Notifications**
2. Add notification channels (Email, Slack, etc.)
3. Set up alert rules for downtime events

---

## Verification

### Check Backend Health

Verify the backend is running properly:

```bash
curl http://localhost:9876/api/health
```

Expected response:

```json
{
  "status": "UP",
  "database": "connected",
  "version": "1.0.0"
}
```

### Check Monitoring Status

View the monitoring dashboard to confirm:

- ✅ Services are being monitored
- ✅ Uptime checks are executing
- ✅ SSL checks are running (for HTTPS services)
- ✅ Statistics are updating

### Review Logs

Check application logs for any errors:

```bash
tail -f logs/application.log
```

Look for successful startup messages:

- `Application started successfully`
- `HTTP server started on port 9876`
- `Connection pool initialized`

---

## API Documentation

### Interactive API Explorer (Swagger)

Once the backend is running, access the interactive API documentation:

🌐 **Swagger UI:** `http://localhost:9876/api/swagger/`

This provides:

- Complete API endpoint listing
- Request/response schemas
- Try-it-out functionality
- Authentication testing

### Postman Collection

For advanced API testing and automation:

📦 **Import Collection:** [postman_collection.json](postman_collection.json)

**How to use:**

1. Open Postman
2. Click **Import** → **Upload Files**
3. Select `postman_collection.json`
4. Configure environment variables (base URL, auth token)
5. Execute requests

---

## System Architecture

### Entity Relationship Diagram

Understand the core entities and their relationships:

**View ERD:** [Entity Relationship Diagram](erd.png)

**Key Entities:**

- **Users**: System users with role-based access
- **Services**: Monitored endpoints
- **Probes**: Monitoring check types (uptime, SSL)
- **Uptime Checks**: Historical uptime data (partitioned)
- **SSL Checks**: SSL certificate status (partitioned)
- **Incidents**: Downtime events and resolution tracking
- **Alerts**: Notification configurations
- **Audit Logs**: System activity tracking

### Architecture Overvie

```

┌─────────────────┐
│   Frontend      │
│   (React)       │
└────────┬────────┘
         │ HTTP/REST
         ▼
┌─────────────────┐
│   Backend       │
│   (Java)        │
└────────┬────────┘
         │ JDBC
         ▼
┌─────────────────┐
│  PostgreSQL     │
└─────────────────┘
```

---

## Troubleshooting

### Common Issues

#### Database Connection Failed

**Symptom:** `Connection refused` or `Authentication failed`

**Solution:**

1. Verify PostgreSQL is running: `systemctl status postgresql`
2. Check credentials in `config.xml`
3. Ensure database exists: `psql -l | grep uptime_monitoring`
4. Test connection: `psql -U your_user -d uptime_monitoring`

#### Partition Creation Errors

**Symptom:** `ERROR: syntax error at or near "OF"`

**Solution:**

1. Verify PostgreSQL version is 10+
2. Check partition function syntax in `init.sql`
3. Re-run DDL script
4. Review logs for specific line numbers

#### Email Not Received

**Symptom:** No welcome email after user creation

**Solution:**

1. Check email configuration in `config.xml`
2. Verify SMTP credentials
3. Check spam/junk folder
4. Review backend logs for email sending errors
5. Test SMTP connection separately

#### Frontend Can't Connect to Backend

**Symptom:** `Network Error` or CORS errors

**Solution:**

1. Verify backend is running on correct port
2. Check `VITE_API_BASE_URL` in frontend `.env`
3. Check browser console for specific errors

#### SSE (Server-Sent Events) Failures

**Symptom:** `Failed to subscribe SSE client: Exchange already complete`

**Solution:**

1. This is often caused by database transaction errors
2. Check for partition creation issues
3. Restart the backend to clear connection pool
4. Review database connection pool settings

### Getting Help

If you encounter issues not covered here:

1. **Check Logs:**
   - Backend: `logs/application.log`
   - Frontend: Browser console
   - Database: PostgreSQL logs

2. **Review Documentation:**
   - Backend README
   - Frontend README
   - DB Connector docs

3. **Contact Support:**
   - Open an issue on GitHub (if you have access)
   - Contact the repository owner

---

## Screenshots

### Login/Authentication View

![Login Screen](files/ui/login.png)

### Dashboard View

![Dashboard Welcome](image.png)

![Welcome uncollapsed](files/ui/dashboard/screencapture-localhost-3000-2025-12-01-02_24_09.png)

![Initial Service](files/ui/dashboard/screencapture-localhost-3000-2025-12-01-02_22_40.png)

![Different service](files/ui/dashboard/screencapture-localhost-3000-2025-12-01-02_25_00.png)

![Last Dash](files/ui/dashboard/screencapture-localhost-3000-2025-12-01-02_22_14.png)
*Real-time monitoring overview with uptime statistics*

### User Management

![User Management](files/ui/user/user.png)
![Create User](<files/ui/user/Screenshot from 2025-12-01 02-36-47-1.png>)

### Service Management

![User Management](files/ui/user/user.png)
![Service Management](files/ui/user/screencapture-localhost-3000-users-management-2025-12-01-02_25_43.png)
![alt text](files/ui/user/screencapture-localhost-3000-services-manage-2025-12-01-02_32_04.png)
*Add, edit, and Users using the system*

### Group and Member Contacts

![Group Create](screencapture-localhost-3000-contacts-groups-2025-12-01-02_39_22.png)

![Create Member](screencapture-localhost-3000-contacts-Mg-members-2025-12-01-02_41_48.png)

### Logs & Reports

![uptime checks](files/ui/user/screencapture-localhost-3000-reports-2025-12-01-02_42_44.png)

![SSL logs](files/ui/user/screencapture-localhost-3000-reports-2025-12-01-02_44_52.png)
*Detailed uptime trends and performance metrics*

---

## Next Steps

After successful installation:

1. **Add more services** to monitor
2. **Configure alert channels** (Slack, Email, SMS)
3. **Improve incident response workflows**
4. **Create custom dashboards** for different teams
5. **Review and adjust monitoring intervals**
6. **Set up backup and monitoring for the monitoring system itself**

---

## Additional Resources

- [Backend Repository](https://github.com/OscarNgombo/uptime_monitoring)
- [Frontend Repository](https://github.com/OscarNgombo/umsc)
- [DB Connector Installation Guide](installationGuide.md)
- [Configuration Reference](config.xml)
- [Database Schema (DDL)](init.sql)
- [API Documentation (Postman)](postman_collection.json)
- [System ERD](erd.png)

---

**Version:** 1.0.0  
**Last Updated:** December 2025  
**Maintained By:** Oscar Ngombo

For questions or support, please contact the repository maintainer.

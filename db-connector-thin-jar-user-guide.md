# dbConnector (thin jar)

Lightweight JDBC connection-pool and secure configuration helper packaged as a thin JAR.

This repository produces a thin JAR (application jar + `target/lib/*` runtime jars). The jar provides:

- XML configuration loader with AES-GCM field encryption and RSA-wrapped AES keys.
- Integrity signing (SHA256withRSA) of the configuration file.
- A small, dependency-light custom `ConnectionPool` with:
    - minIdle preloading
    - blocking acquire with timeout
    - validation query with a timeout
    - dynamic-proxy `Connection` which intercepts `close()` and returns the connection to the pool
    - housekeeper thread that prunes invalid/expired connections and keeps `minIdle`
    - enforcement of `maxIdleTimeMs` and `maxLifeMs` (configurable; -1 disables)
- Example `App` demonstrating initialization and a JVM shutdown hook.
- Lightweight task framework with a scheduler and handlers:
    - `ProbeTaskHandler` to upsert uptime data into your DB (Option A locking via `SELECT ... FOR UPDATE`).
    - `RefreshMvTaskHandler` to `REFRESH MATERIALIZED VIEW CONCURRENTLY` on configured views.

## Build

From the project root (Windows PowerShell):

```powershell
mvn -DskipTests package
```

This produces:

- `target/dbConnector-1.0.0.jar` (main thin JAR)
- `target/lib/` containing runtime dependency jars referenced from the manifest's Class-Path

To publish for reuse, either install to a local Maven repo (`mvn install`) or push the artifact to your internal Maven repository.

## How to use this thin JAR in another project

Because the jar is built as a thin artifact, include it as a dependency in your consuming project's `pom.xml` (or publish to your artifact repository). If you prefer to keep the "thin" runtime layout, copy `dbConnector-1.0-SNAPSHOT.jar` and the `lib/` contents next to your app and ensure the application's classpath contains both the jar and `lib/*.jar` files.

Example consumer `pom.xml` dependency:

```xml
<dependency>
  <groupId>com.skydb.connector</groupId>
  <artifactId>dbConnector</artifactId>
  <version>1.0.0</version>
</dependency>
```

If you use the thin JAR together with the `lib/` runtime directory, the jar's manifest contains `Class-Path: lib/...` entries so running the JAR directly will find the runtime libs.

## Runtime: configuration and keys

Place your `config.xml` next to the jar or point the library to it. The `App` example uses `config.xml` in the project root.

The config flow is:

1. A `KeyManager` is used to load or create an RSA key pair (`public.key`, `private.key`).
2. `handleConfigurations` loads `config.xml` via `ConfigLoader`.
3. If `<encryptedAESKey>` exists and is not marked encrypted, the handler:
    - generates a random AES-128 key,
    - wraps (encrypts) it with the RSA public key (OAEP with SHA-256),
    - stores the Base64-wrapped AES key inside `<encryptedAESKey>` and marks it `encrypted="True"`.
4. The handler will encrypt any plaintext leaf element using AES-GCM and mark them `encrypted="True"` (it skips the `metadata` subtree).
5. It also computes and writes a `<metadata><integrity><signature>...</signature></integrity></metadata>` entry (SHA256withRSA).
6. At runtime the handler decrypts elements into memory for use by your application.

Note: If you add plaintext fields to `config.xml` (e.g., sample `maxIdleTimeMs`), running the `App` will cause the handler to encrypt them and update the integrity signature.

### `config.xml` - pool settings (example)

Below are the important connection-pool related elements. Add `maxIdleTimeMs` and `maxLifeMs` (in milliseconds) to enable eviction.

```xml
<connectionPool>
  <maxConnections>10</maxConnections>
  <minIdleConnections>2</minIdleConnections>
  <connectionTimeoutMs>10000</connectionTimeoutMs>
  <validationTimeoutMs>5000</validationTimeoutMs>
  <maxIdleTimeMs>600000</maxIdleTimeMs>   <!-- 10 minutes; -1 disables -->
  <maxLifeMs>1800000</maxLifeMs>         <!-- 30 minutes; -1 disables -->
  <testQuery>SELECT 1</testQuery>
</connectionPool>
```

After the first run, fields will be encrypted (AES-GCM) and the AES key will be wrapped by RSA and stored in `<encryptedAESKey>`.

## Logging

This library uses SLF4J (`slf4j-api`) as a facade. You must provide a logging binding in your consuming application (for example `logback-classic` or `slf4j-simple`) to avoid the SLF4J NOP warning.

Example (consumer `pom.xml`) to add Logback:

```xml
<dependency>
  <groupId>ch.qos.logback</groupId>
  <artifactId>logback-classic</artifactId>
  <version>1.4.11</version>
</dependency>
```

Or for a simple binding during development:

```xml
<dependency>
  <groupId>org.slf4j</groupId>
  <artifactId>slf4j-simple</artifactId>
  <version>2.0.9</version>
</dependency>
```

## Using the pool from Undertow (example)

Create and initialize the pool on server startup and close it on shutdown. Sketch:

```java
SkyDbEnvironment env = new SkyDbEnvironment(Paths.get("config.xml"), keyProvider);
ConnectionPool pool = env.getPool();
// in request handler
try (Connection conn = pool.acquire()) {
  // use conn
}
// on shutdown
env.close(); // closes pool
```

`App.java` demonstrates initializing the pool and registers a JVM shutdown hook. When embedding in Undertow, integrate `env.close()` into Undertow lifecycle rather than relying on the JVM shutdown hook.

## Task Framework

The app includes a simple task scheduler wired to an in-memory queue, plus two handlers:

- `probe`: records uptime checks and updates `service_state` with row-level locking.
- `refresh-mv`: refreshes materialized views concurrently.

Enable the scheduler via `jobQueue.enabled` in `config.xml`. If disabled or missing, tasks do not run and the app behaves as a pool-only library.

### `config.xml` — task sections

Place these sections alongside `connectionPool` in your root element. Plaintext values will be encrypted on first run.

```xml
<jobQueue>
  <enabled>true</enabled>
  <maxWorkerThreads>2</maxWorkerThreads>
  <batchSize>10</batchSize>
  <pollingIntervalMs>500</pollingIntervalMs>
  <!-- The built-in source is in-memory; MV refresher (below) enqueues tasks automatically. -->
  <!-- For a DB-backed queue, swap the implementation in code in a future iteration. -->
  <encryptedAESKey encrypted="False"></encryptedAESKey>
</jobQueue>

<notifications>
  <maxRetries>3</maxRetries>
  <retryBackoffMs>1000</retryBackoffMs>
  <encryptedAESKey encrypted="False"></encryptedAESKey>
</notifications>

<mvRefresh>
  <enabled>true</enabled>
  <intervalMs>60000</intervalMs>
  <views>
    <view>public.cagg_uptime_hourly</view>
    <view>public.cagg_uptime_daily</view>
  </views>
  <encryptedAESKey encrypted="False"></encryptedAESKey>
</mvRefresh>
```

On startup, any `<encryptedAESKey encrypted="False">` markers cause the AES key to be generated, wrapped by RSA, and the fields encrypted and signed.

### Task payloads

- `probe`: the current demo expects a compact CSV payload: `service_id,probe_id,status,latency_ms,message` (latency and message optional). Example: `42,7,UP,123,OK`.
    - The handler will insert into `uptime_checks` and upsert `service_state` using `SELECT ... FOR UPDATE` to serialize updates per service.
- `refresh-mv`: payload is the fully-qualified view name to refresh, e.g., `public.cagg_uptime_hourly`.

Note: In this version the scheduler uses an internal in-memory queue. The MV refresher periodically enqueues refresh tasks when enabled. For ad-hoc probe submissions, integrate a producer in your application or adapt `App` to submit to the in-memory source.

## Security & Best practices

- Keep `private.key` secure and access-controlled. If the RSA private key is lost, you will not be able to unwrap the AES key.
- Consider using an external KMS (Vault, AWS KMS, GCP KMS) by providing a custom `KeyProvider` implementation instead of the local `KeyManager`.
- If you expect `config.xml` to be edited by external tools or humans, consider switching to canonical XML (C14N) for deterministic signing.

## Using SMTP Configurations

This module allows you to configure SMTP settings for sending emails. The settings are read from the `config.xml` file and can be extracted into an `SmtpConfig` object.

### Extracting SMTP Configuration

To get the SMTP configuration, you can use the `extractSmtpConfig` method from the `handleConfigurations` class:

```java
handleConfigurations handler = new handleConfigurations(filename, keyProvider.getPublicKey(), keyProvider.getPrivateKey());
handler.process();
SmtpConfig smtpConfig = handler.extractSmtpConfig();

// Now you can use the smtpConfig object to access the SMTP settings
String host = smtpConfig.getHost();
int port = smtpConfig.getPort();
boolean auth = smtpConfig.isAuthRequired();
String username = smtpConfig.getUsername();
// and so on...
```

### `config.xml` - SMTP settings (example)

Here is an example of how to configure the SMTP settings in your `config.xml` file. Place this section alongside `connectionPool` and other configurations in your root element.

```xml
<smtp>
  <host>smtp.example.com</host>
  <port>587</port>
  <useStarttls>true</useStarttls>
  <useSsl>false</useSsl>
  <authRequired>true</authRequired>
  <username>user@example.com</username>
  <password>your_password</password>
  <fromAddress>sender@example.com</fromAddress>
</smtp>
```

The fields will be encrypted on the first run, just like the other settings. The `SmtpConfig` object provides the following methods to access the configuration:

*   `getHost()`
*   `getPort()`
*   `isUseStarttls()`
*   `isUseSsl()`
*   `isAuthRequired()`
*   `getUsername()`
*   `getPassword()`
*   `getFromAddress()`

If the `<smtp>` section is not present in `config.xml`, `extractSmtpConfig()` will return a disabled `SmtpConfig` object.

## Tests and CI

Add unit tests for:

- AES-GCM encrypt/decrypt round-trips (including malformed ciphertext handling).
- Signing and verification (including tamper tests).
- Pool behavior: max connections, acquire timeout, housekeeper replenishment, maxIdle/maxLife eviction.

---

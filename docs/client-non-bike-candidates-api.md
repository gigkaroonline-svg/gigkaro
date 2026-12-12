# GigKaro Non-Bike Candidates API

**Audience:** integration partners  
**Version:** 1.0  
**Last updated:** 11 Dec 2026

This API returns the same non-bike candidate pool used by GigKaro Output sheets.

---

## 1. What you get

Candidates who:

- Applied on GigKaro with **bike = No**, or  
- Came from a partner sheet and were marked **No Bike**

Each row includes contact and location fields suitable for outreach / CRM ingest.

---

## 2. Access

| Item | Value |
|------|--------|
| Base URL | `https://<API_HOST>` *(provided by GigKaro)* |
| Endpoint | `GET /api/client/output-candidates` |
| Protocol | HTTPS |
| Format | JSON |

GigKaro will share:

- Live **API host**
- Your private **API key**

Do not share the API key publicly or embed it in mobile/web client code.

---

## 3. Authentication

Send the API key on every request.

**Preferred**

```http
X-Api-Key: YOUR_API_KEY
```

**Also accepted**

```http
Authorization: Bearer YOUR_API_KEY
```

### Example

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://<API_HOST>/api/client/output-candidates"
```

---

## 4. Request

```http
GET /api/client/output-candidates
```

### Query parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `since` | No | — | ISO-8601 datetime. Return only candidates applied on/after this time. |
| `limit` | No | `500` | Maximum number of candidates to return. Allowed range: **1–2000**. |
| `pendingOnly` | No | `false` | If `true` or `1`, return only candidates not yet exported to GigKaro output sheets. |

### Examples

**First sync (up to 500 rows)**

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://<API_HOST>/api/client/output-candidates?limit=500"
```

**Incremental sync**

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://<API_HOST>/api/client/output-candidates?since=2026-12-10T00:00:00.000Z&limit=200"
```

**Only rows not yet pushed to GigKaro sheets**

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://<API_HOST>/api/client/output-candidates?pendingOnly=true&limit=100"
```

---

## 5. Success response

**HTTP status:** `200 OK`

```json
{
  "headers": [
    "Name",
    "Mobile",
    "Bike",
    "City",
    "Locality",
    "Applied at",
    "Record id"
  ],
  "count": 2,
  "candidates": [
    {
      "name": "Ravi Kumar",
      "mobile": "9876543210",
      "bike": "No",
      "city": "Bengaluru",
      "locality": "Koramangala",
      "appliedAt": "2026-12-10T10:15:00.000Z",
      "recordId": "674f1a2b3c4d5e6f78901234",
      "source": "gigkaro",
      "exportId": "gk:674f1a2b3c4d5e6f78901234"
    },
    {
      "name": "Anita S",
      "mobile": "9123456780",
      "bike": "No",
      "city": "Hyderabad",
      "locality": "Madhapur",
      "appliedAt": "2026-12-10T11:02:00.000Z",
      "recordId": "sheet-source-key",
      "source": "sheet",
      "exportId": "sh:sheet-source-key"
    }
  ]
}
```

### Response fields

| Field | Type | Description |
|-------|------|-------------|
| `headers` | string[] | Column names aligned with GigKaro output sheets |
| `count` | number | Number of candidates in this response |
| `candidates` | array | Candidate objects (see below) |

### Candidate object

| Field | Type | Description |
|-------|------|-------------|
| `name` | string | Candidate name |
| `mobile` | string | Mobile number |
| `bike` | string | Always `"No"` for this feed |
| `city` | string | City (may be empty) |
| `locality` | string | Locality (may be empty) |
| `appliedAt` | string | Application time (ISO-8601 UTC) |
| `recordId` | string | Internal record identifier |
| `source` | string | `"gigkaro"` or `"sheet"` |
| `exportId` | string | Stable unique id for deduplication (`gk:…` or `sh:…`) |

---

## 6. Rate limits

| Limit | Value |
|-------|--------|
| Requests per API key | **60 per rolling minute** |

Response headers:

| Header | Meaning |
|--------|---------|
| `X-RateLimit-Limit` | Max requests allowed in the window |
| `X-RateLimit-Remaining` | Remaining requests in the current window |
| `Retry-After` | Seconds to wait when limited (on `429` only) |

If you exceed the limit:

**HTTP status:** `429 Too Many Requests`

```json
{
  "error": "Too many requests. Try again shortly.",
  "limit": 60,
  "windowSeconds": 60,
  "retryAfterSeconds": 12
}
```

Wait for `retryAfterSeconds` (or the `Retry-After` header), then retry.

---

## 7. Error responses

| HTTP status | When |
|-------------|------|
| `400` | Invalid query (for example bad `since`) |
| `401` | Missing or invalid API key |
| `429` | Rate limit exceeded |
| `503` | API not configured on server |
| `500` | Unexpected server error |

Example:

```json
{
  "error": "Invalid API key."
}
```

```json
{
  "error": "since must be a valid ISO date."
}
```

---

## 8. Integration guidelines

1. **Authenticate** every call with your API key.
2. **Deduplicate** using `exportId` (recommended primary key on your side).
3. Prefer **incremental pulls** with `since` (store the latest successful `appliedAt`).
4. Keep polling modest (for example every few minutes). Stay under **60 requests/minute**.
5. Treat empty `city` / `locality` as valid.
6. Do not log or expose the API key.
7. Use HTTPS only.

### Suggested sync flow

1. Call with `limit=500` (or higher, up to 2000).
2. Upsert rows by `exportId`.
3. Save the newest `appliedAt` from the batch.
4. Next run: call again with `since=<saved appliedAt>`.

---

## 9. Support

For API host, credentials, or integration issues, contact the GigKaro team.

Please include:

- Timestamp of the request (UTC)
- HTTP status code
- Request path + query string (**without** the API key)
- Short description of the issue

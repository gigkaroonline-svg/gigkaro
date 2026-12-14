# GigKaro Client Candidates API

**Audience:** integration partners (vendors)  
**Version:** 2.0  
**Last updated:** 14 Dec 2026

Pull non-bike candidates from GigKaro, track what was shared **to your API key**, and report onboard status back.

---

## 1. Production access

| Item | Value |
|------|--------|
| Base URL | `https://api.gigkaro.in` |
| Pull candidates | `GET /api/client/output-candidates` |
| Update status | `PATCH /api/client/output-candidates/status` |
| Protocol | HTTPS |
| Format | JSON |

GigKaro creates your **API key** in Admin (Client API) and shares it privately.

Do not put the key in mobile apps, public repos, or frontend code.

---

## 2. Authentication

Send your key on every request.

**Preferred**

```http
X-Api-Key: YOUR_API_KEY
```

**Also accepted**

```http
Authorization: Bearer YOUR_API_KEY
```

---

## 3. Pull candidates

```http
GET https://api.gigkaro.in/api/client/output-candidates
```

### Who is in the pool

- GigKaro applications with **bike = No**, or  
- Partner sheet rows marked **No Bike**

### Query parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `since` | No | — | ISO-8601 datetime. Only candidates applied on/after this time. |
| `limit` | No | `500` | Max rows to return. Range **1–2000**. |
| `pendingOnly` | No | `false` | If `true` / `1`, return only candidates **not yet shared with your key**. Other vendors can still receive the same people. |

### Recommended: only new leads for your key

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://api.gigkaro.in/api/client/output-candidates?pendingOnly=true&limit=100"
```

### Full / refresh pull

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://api.gigkaro.in/api/client/output-candidates?limit=500"
```

### Incremental by date

```bash
curl -sS \
  -H "X-Api-Key: YOUR_API_KEY" \
  "https://api.gigkaro.in/api/client/output-candidates?since=2026-12-10T00:00:00.000Z&limit=200"
```

### What happens on each successful GET

1. GigKaro authenticates your key.  
2. Builds the candidate list (optionally filtered by `pendingOnly` **for your key only**).  
3. Marks returned rows as **shared** for your key (does not overwrite `onboarded` / `not_onboarded`).  
4. Returns JSON including `vendorStatus` for your key.  
5. Logs the request for GigKaro admin tracking.

Same candidate can be shared with **different keys** independently.

---

## 4. Pull response

**HTTP:** `200 OK`

```json
{
  "headers": [
    "Name",
    "Mobile",
    "Bike",
    "City",
    "Locality",
    "Applied at",
    "Record id",
    "Vendor status"
  ],
  "count": 1,
  "key": {
    "id": "674f1a2b3c4d5e6f78901234",
    "label": "Acme CRM"
  },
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
      "exportId": "gk:674f1a2b3c4d5e6f78901234",
      "vendorStatus": "shared"
    }
  ]
}
```

### Candidate fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | string | Candidate name |
| `mobile` | string | Mobile number |
| `bike` | string | Always `"No"` |
| `city` | string | City (may be empty) |
| `locality` | string | Locality (may be empty) |
| `appliedAt` | string | ISO-8601 UTC |
| `recordId` | string | Internal id |
| `source` | string | `"gigkaro"` or `"sheet"` |
| `exportId` | string | Stable unique id — **use this as your primary key** (`gk:…` or `sh:…`) |
| `vendorStatus` | string | Your key’s status: `shared`, `onboarded`, or `not_onboarded` |

---

## 5. Update onboard status

After you process a lead, report status for **your key**.

```http
PATCH https://api.gigkaro.in/api/client/output-candidates/status
Content-Type: application/json
X-Api-Key: YOUR_API_KEY
```

### Status values

| Status | Meaning |
|--------|---------|
| `shared` | Received / still in progress (default after GET) |
| `onboarded` | Candidate onboarded |
| `not_onboarded` | Not onboarded |

### Single update

```bash
curl -sS -X PATCH \
  -H "X-Api-Key: YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"exportId":"gk:674f1a2b3c4d5e6f78901234","status":"onboarded"}' \
  "https://api.gigkaro.in/api/client/output-candidates/status"
```

### Batch update (max 200)

```bash
curl -sS -X PATCH \
  -H "X-Api-Key: YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "updates": [
      {"exportId":"gk:674f1a2b3c4d5e6f78901234","status":"onboarded","note":"joined"},
      {"exportId":"gk:674f1a2b3c4d5e6f78901235","status":"not_onboarded"}
    ]
  }' \
  "https://api.gigkaro.in/api/client/output-candidates/status"
```

### Status response

```json
{
  "key": { "id": "…", "label": "Acme CRM" },
  "updated": 1,
  "results": [
    {
      "exportId": "gk:674f1a2b3c4d5e6f78901234",
      "status": "onboarded",
      "statusUpdatedAt": "2026-12-14T10:30:00.000Z"
    }
  ]
}
```

---

## 6. Rate limits

| Limit | Value |
|-------|--------|
| Per API key | **60 requests / rolling minute** |

Headers: `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `Retry-After` (on `429`).

```json
{
  "error": "Too many requests. Try again shortly.",
  "limit": 60,
  "windowSeconds": 60,
  "retryAfterSeconds": 12
}
```

---

## 7. Errors

| HTTP | When |
|------|------|
| `400` | Bad query or status body |
| `401` | Missing / invalid / disabled key |
| `429` | Rate limited |
| `503` | API not configured |
| `500` | Server error |

---

## 8. Suggested vendor flow

1. Poll every few minutes:  
   `GET .../output-candidates?pendingOnly=true&limit=100`
2. Upsert in your CRM by `exportId`.
3. When outcome is known,  
   `PATCH .../output-candidates/status` with `onboarded` or `not_onboarded`.
4. Stay under **60 req/min**.
5. Never log the API key.

---

## 9. Support

Contact GigKaro with:

- UTC timestamp  
- HTTP status  
- Path + query (**without** the API key)  
- Short description of the issue  

# Management API Documentation

REST API for managing corporate email accounts at tudiendongnghia.com.

## Base URL

```
https://mail.tudiendongnghia.com/api/v1
```

## Authentication

All endpoints (except `/auth/login` and `/health`) require authentication using JWT tokens.

### Getting a Token

**Method 1: User Login**

```bash
POST /api/v1/auth/login
Content-Type: application/json

{
  "email": "admin@tudiendongnghia.com",
  "password": "your_password"
}
```

Response:
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "type": "Bearer",
  "expiresIn": "24h",
  "user": {
    "email": "admin@tudiendongnghia.com"
  }
}
```

**Method 2: Service Token** (for scripts/automation)

```bash
POST /api/v1/auth/token
X-API-Secret: YOUR_API_SECRET

Response:
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "type": "Bearer",
  "expiresIn": "365d"
}
```

### Using the Token

Include the token in the Authorization header:

```bash
Authorization: Bearer YOUR_TOKEN
```

## Endpoints

### Health Check

Check API health status.

```bash
GET /api/v1/health
```

Response:
```json
{
  "status": "healthy",
  "timestamp": "2025-01-15T10:30:00Z",
  "uptime": 86400,
  "services": {
    "database": "healthy",
    "api": "healthy"
  }
}
```

---

## User Management

### List Users

Get a list of all users.

```bash
GET /api/v1/users?domain=tudiendongnghia.com&enabled=true&limit=100&offset=0
Authorization: Bearer YOUR_TOKEN
```

**Query Parameters:**
- `domain` (optional): Filter by domain
- `enabled` (optional): Filter by enabled status (true/false)
- `limit` (optional): Number of results (default: 100)
- `offset` (optional): Pagination offset (default: 0)

Response:
```json
{
  "users": [
    {
      "email": "tuananh.founder@tudiendongnghia.com",
      "displayName": "Tuan Anh",
      "quota": 5368709120,
      "enabled": true,
      "comment": "Founder",
      "createdAt": "2025-01-15T10:00:00Z",
      "updatedAt": "2025-01-15T10:00:00Z"
    }
  ],
  "total": 1,
  "limit": 100,
  "offset": 0
}
```

### Get User Details

Get details for a specific user.

```bash
GET /api/v1/users/tuananh.founder@tudiendongnghia.com
Authorization: Bearer YOUR_TOKEN
```

Response:
```json
{
  "email": "tuananh.founder@tudiendongnghia.com",
  "displayName": "Tuan Anh",
  "quota": {
    "total": 5368709120,
    "used": 1024000,
    "available": 5367685120
  },
  "enabled": true,
  "comment": "Founder",
  "createdAt": "2025-01-15T10:00:00Z",
  "updatedAt": "2025-01-15T10:00:00Z"
}
```

### Create User

Create a new email account.

```bash
POST /api/v1/users
Authorization: Bearer YOUR_TOKEN
Content-Type: application/json

{
  "email": "employee@tudiendongnghia.com",
  "password": "SecurePassword123!",
  "display_name": "Employee Name",
  "quota": 5368709120,
  "enabled": true,
  "comment": "Marketing Department"
}
```

**Request Body:**
- `email` (required): Full email address
- `password` (required): Password (minimum 8 characters)
- `display_name` (optional): Display name
- `quota` (optional): Storage quota in bytes (default: 5GB)
- `enabled` (optional): Enable/disable account (default: true)
- `comment` (optional): Notes about the user

Response:
```json
{
  "message": "User created successfully",
  "user": {
    "email": "employee@tudiendongnghia.com",
    "displayName": "Employee Name",
    "quota": 5368709120,
    "enabled": true,
    "comment": "Marketing Department",
    "createdAt": "2025-01-15T11:00:00Z"
  }
}
```

### Update User

Update an existing user.

```bash
PATCH /api/v1/users/employee@tudiendongnghia.com
Authorization: Bearer YOUR_TOKEN
Content-Type: application/json

{
  "password": "NewPassword123!",
  "display_name": "Updated Name",
  "quota": 10737418240,
  "enabled": true,
  "comment": "Sales Department"
}
```

**Request Body** (all fields optional):
- `password`: New password
- `display_name`: New display name
- `quota`: New quota in bytes
- `enabled`: Enable/disable account
- `comment`: Updated comment

Response:
```json
{
  "message": "User updated successfully",
  "user": {
    "email": "employee@tudiendongnghia.com",
    "displayName": "Updated Name",
    "quota": 10737418240,
    "enabled": true,
    "comment": "Sales Department",
    "updatedAt": "2025-01-15T12:00:00Z"
  }
}
```

### Delete User

Delete a user account.

```bash
DELETE /api/v1/users/employee@tudiendongnghia.com
Authorization: Bearer YOUR_TOKEN
```

Response:
```json
{
  "message": "User deleted successfully",
  "email": "employee@tudiendongnghia.com"
}
```

---

## Domain Management

### List Domains

Get all configured domains.

```bash
GET /api/v1/domains
Authorization: Bearer YOUR_TOKEN
```

Response:
```json
{
  "domains": [
    {
      "name": "tudiendongnghia.com",
      "maxUsers": -1,
      "maxAliases": -1,
      "maxQuota": -1,
      "comment": "Corporate domain",
      "createdAt": "2025-01-15T10:00:00Z",
      "updatedAt": "2025-01-15T10:00:00Z"
    }
  ]
}
```

**Note:** -1 means unlimited

### Get Domain Details

Get details and statistics for a domain.

```bash
GET /api/v1/domains/tudiendongnghia.com
Authorization: Bearer YOUR_TOKEN
```

Response:
```json
{
  "name": "tudiendongnghia.com",
  "maxUsers": -1,
  "maxAliases": -1,
  "maxQuota": -1,
  "comment": "Corporate domain",
  "currentUsers": 15,
  "currentAliases": 3,
  "createdAt": "2025-01-15T10:00:00Z",
  "updatedAt": "2025-01-15T10:00:00Z"
}
```

### Create Domain

Add a new domain.

```bash
POST /api/v1/domains
Authorization: Bearer YOUR_TOKEN
Content-Type: application/json

{
  "name": "example.com",
  "max_users": -1,
  "max_aliases": -1,
  "max_quota_bytes": -1,
  "comment": "Additional domain"
}
```

Response:
```json
{
  "message": "Domain created successfully",
  "domain": {
    "name": "example.com",
    "maxUsers": -1,
    "maxAliases": -1,
    "maxQuota": -1,
    "comment": "Additional domain",
    "createdAt": "2025-01-15T13:00:00Z"
  }
}
```

### Delete Domain

Delete a domain (only if no users exist).

```bash
DELETE /api/v1/domains/example.com
Authorization: Bearer YOUR_TOKEN
```

Response:
```json
{
  "message": "Domain deleted successfully",
  "domain": "example.com"
}
```

---

## Examples

### Shell Script: Create Multiple Users

```bash
#!/bin/bash

API_URL="https://mail.tudiendongnghia.com/api/v1"
TOKEN="YOUR_JWT_TOKEN"

# Array of employees
employees=(
  "john.doe@tudiendongnghia.com:SecurePass1!:John Doe"
  "jane.smith@tudiendongnghia.com:SecurePass2!:Jane Smith"
  "bob.wilson@tudiendongnghia.com:SecurePass3!:Bob Wilson"
)

for employee in "${employees[@]}"; do
  IFS=':' read -r email password name <<< "$employee"

  curl -X POST "${API_URL}/users" \
    -H "Authorization: Bearer ${TOKEN}" \
    -H "Content-Type: application/json" \
    -d "{
      \"email\": \"${email}\",
      \"password\": \"${password}\",
      \"display_name\": \"${name}\",
      \"quota\": 5368709120
    }"

  echo ""
done
```

### Python Script: Create User

```python
import requests

API_URL = "https://mail.tudiendongnghia.com/api/v1"
TOKEN = "YOUR_JWT_TOKEN"

headers = {
    "Authorization": f"Bearer {TOKEN}",
    "Content-Type": "application/json"
}

new_user = {
    "email": "employee@tudiendongnghia.com",
    "password": "SecurePassword123!",
    "display_name": "Employee Name",
    "quota": 5 * 1024 * 1024 * 1024,  # 5GB
    "enabled": True,
    "comment": "Engineering Department"
}

response = requests.post(
    f"{API_URL}/users",
    headers=headers,
    json=new_user
)

if response.status_code == 201:
    print("User created successfully!")
    print(response.json())
else:
    print(f"Error: {response.status_code}")
    print(response.json())
```

### Node.js Script: List Users

```javascript
const axios = require('axios');

const API_URL = 'https://mail.tudiendongnghia.com/api/v1';
const TOKEN = 'YOUR_JWT_TOKEN';

async function listUsers() {
  try {
    const response = await axios.get(`${API_URL}/users`, {
      headers: {
        'Authorization': `Bearer ${TOKEN}`
      },
      params: {
        domain: 'tudiendongnghia.com',
        limit: 50
      }
    });

    console.log('Users:', response.data.users);
  } catch (error) {
    console.error('Error:', error.response?.data || error.message);
  }
}

listUsers();
```

---

## Error Responses

### 400 Bad Request

```json
{
  "error": "Validation Error",
  "message": "email must be a valid email"
}
```

### 401 Unauthorized

```json
{
  "error": "Unauthorized",
  "message": "Invalid token"
}
```

### 404 Not Found

```json
{
  "error": "Not Found",
  "message": "User not found"
}
```

### 409 Conflict

```json
{
  "error": "Conflict",
  "message": "User already exists"
}
```

### 500 Internal Server Error

```json
{
  "error": "Internal Server Error",
  "message": "An unexpected error occurred"
}
```

---

## Rate Limiting

- **Limit:** 100 requests per 15 minutes per IP
- **Headers:** Check `X-RateLimit-*` headers in responses

---

## Storage Quotas

Common quota values:

| Size | Bytes |
|------|-------|
| 1 GB | 1073741824 |
| 5 GB | 5368709120 |
| 10 GB | 10737418240 |
| 25 GB | 26843545600 |
| 50 GB | 53687091200 |
| Unlimited | 0 |

---

## Best Practices

1. **Store tokens securely** - Never commit tokens to version control
2. **Use service tokens for automation** - Don't use user credentials in scripts
3. **Implement retry logic** - Handle rate limiting gracefully
4. **Validate email addresses** - Before creating users
5. **Set appropriate quotas** - Based on user roles
6. **Monitor API usage** - Check logs regularly
7. **Rotate tokens periodically** - For security

---

## Need Help?

- Check logs: `docker-compose logs management-api`
- View API status: `curl https://mail.tudiendongnghia.com/api/v1/health`
- See troubleshooting: [TROUBLESHOOTING.md](TROUBLESHOOTING.md)

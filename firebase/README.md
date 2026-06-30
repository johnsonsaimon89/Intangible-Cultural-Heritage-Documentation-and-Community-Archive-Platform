# Firebase Data Model

## Collections

### users

```json
{
  "id": "firebase-auth-uid",
  "uid": "firebase-auth-uid",
  "full_name": "Name",
  "email": "person@example.com",
  "role": "user | reviewer | admin",
  "created_at": "server timestamp"
}
```

Normal app signup can only create `role: "user"`. Reviewer/admin accounts are created by system admins through Cloud Functions.

### cultural_resources

```json
{
  "title": "Traditional Song",
  "description": "Story or metadata",
  "category": "Traditional Music",
  "region": "Arusha",
  "region_keywords": ["arusha"],
  "latitude": -3.3869,
  "longitude": 36.683,
  "media_url": "https://...",
  "media_type": "image | audio | video | document | mixed",
  "status": "pending | approved | rejected | published",
  "user_id": "contributor uid",
  "contributor_name": "Contributor",
  "created_at": "server timestamp",
  "updated_at": "server timestamp"
}
```

### reviews

```json
{
  "resource_id": "resource document id",
  "reviewer_id": "reviewer uid",
  "decision": "approved | rejected | published",
  "comments": "Reviewer notes",
  "reviewed_at": "server timestamp"
}
```

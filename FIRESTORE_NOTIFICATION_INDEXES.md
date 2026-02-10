# Firestore Index Configuration for Notifications Collection

## Required Composite Indexes

Based on the queries in `notification_service.dart`, the following composite indexes are required for the `Notifications` collection:

### 1. **Notifications by Recipient (Ordered by Date)**
**Query Location**: `notification_service.dart:212-217` (`getNotificationsStream`)

**Fields**:
- `recipientId` (Ascending)
- `createdAt` (Descending)

**Firebase Console Link**:
```
https://console.firebase.google.com/project/_/firestore/indexes?create_composite=Ck5wcm9qZWN0cy9jbG93ZHN0b3Jlcy9kYXRhYmFzZXMvKGRlZmF1bHQpL2NvbGxlY3Rpb25Hcm91cHMvTm90aWZpY2F0aW9ucy9pbmRleGVzL18QARoNCglyZWNpcGllbnRJZBABGg0KCWNyZWF0ZWRBdBAC
```

**Manual Creation Steps**:
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `clowdstores`
3. Navigate to: **Firestore Database** → **Indexes** → **Composite**
4. Click **Create Index**
5. Configure:
   - Collection ID: `Notifications`
   - Fields to index:
     - Field: `recipientId`, Order: `Ascending`
     - Field: `createdAt`, Order: `Descending`
   - Query scope: `Collection`
6. Click **Create**

---

### 2. **Unread Notifications by Recipient**
**Query Location**: `notification_service.dart:226-232` (`getUnreadCountStream`)

**Fields**:
- `recipientId` (Ascending)
- `isRead` (Ascending)

**Firebase Console Link**:
```
https://console.firebase.google.com/project/_/firestore/indexes?create_composite=Ck5wcm9qZWN0cy9jbG93ZHN0b3Jlcy9kYXRhYmFzZXMvKGRlZmF1bHQpL2NvbGxlY3Rpb25Hcm91cHMvTm90aWZpY2F0aW9ucy9pbmRleGVzL18QARoNCglyZWNpcGllbnRJZBABGgkKBWlzUmVhZBAB
```

**Manual Creation Steps**:
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `clowdstores`
3. Navigate to: **Firestore Database** → **Indexes** → **Composite**
4. Click **Create Index**
5. Configure:
   - Collection ID: `Notifications`
   - Fields to index:
     - Field: `recipientId`, Order: `Ascending`
     - Field: `isRead`, Order: `Ascending`
   - Query scope: `Collection`
6. Click **Create**

---

## Alternative: Create Indexes Automatically

When you run the app and execute these queries for the first time, Firestore will detect the missing indexes and provide direct links in the error message. You can click those links to automatically create the indexes.

### Example Error Message:
```
[cloud_firestore/failed-precondition] The query requires an index. 
You can create it here: https://console.firebase.google.com/...
```

---

## Verification

After creating the indexes, verify they're active:

1. Go to **Firestore Database** → **Indexes**
2. Check that both indexes show status: **Enabled** (green checkmark)
3. Index building typically takes 1-5 minutes depending on collection size

---

## Index Configuration Summary

| Collection | Fields | Order | Purpose |
|------------|--------|-------|---------|
| Notifications | recipientId, createdAt | ASC, DESC | Fetch user notifications ordered by date |
| Notifications | recipientId, isRead | ASC, ASC | Count unread notifications per user |

---

## Notes

- These indexes are **required** for the notification queries to work efficiently
- Without these indexes, queries will fail with a `failed-precondition` error
- Index creation is a one-time setup per Firebase project
- Indexes consume storage but dramatically improve query performance

---

## Quick Links

- [Firebase Console](https://console.firebase.google.com/)
- [Firestore Indexes Documentation](https://firebase.google.com/docs/firestore/query-data/indexing)
- [Index Best Practices](https://firebase.google.com/docs/firestore/query-data/index-overview)

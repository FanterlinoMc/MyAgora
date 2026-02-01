# 🔒 Firestore Security Rules - Documentation Index

## 📖 Quick Navigation

This directory contains comprehensive Firestore security rules and documentation for the Clowdstores application.

---

## 📁 Files Overview

### 🔧 Implementation Files

| File | Purpose | Use When |
|------|---------|----------|
| **`firestore.rules`** | The actual security rules file | Deploying to Firebase or reviewing rules |
| **`firebase.json`** | Firebase configuration | Already configured - no action needed |
| **`deploy-firestore-rules.ps1`** | Automated deployment script | You want to deploy rules easily |

### 📚 Documentation Files

| File | Purpose | Best For |
|------|---------|----------|
| **`FIRESTORE_RULES_SUMMARY.md`** | ⭐ **START HERE** - Overview and quick start | First-time setup and deployment |
| **`FIRESTORE_RULES_QUICK_REF.md`** | Quick reference card | Daily development and quick lookups |
| **`FIRESTORE_SECURITY_RULES_GUIDE.md`** | Complete detailed guide | Deep dive and troubleshooting |
| **`FIRESTORE_RULES_FIX.md`** | Legacy fix documentation | Historical reference (superseded) |

---

## 🚀 Quick Start (3 Steps)

### Step 1: Review the Rules
```powershell
# Open and review the rules file
code firestore.rules
```

### Step 2: Deploy the Rules
```powershell
# Option A: Use the deployment script (recommended)
.\deploy-firestore-rules.ps1

# Option B: Use Firebase CLI directly
firebase deploy --only firestore:rules
```

### Step 3: Test Your App
1. **Restart your Flutter app** (hot reload won't work)
2. Test role selection (customer/store owner)
3. Test creating stores and products
4. Check for any permission errors in the console

---

## 🎯 Common Tasks

### I want to...

**...understand what changed**
→ Read `FIRESTORE_RULES_SUMMARY.md`

**...deploy the rules**
→ Run `.\deploy-firestore-rules.ps1` or see deployment section in `FIRESTORE_RULES_SUMMARY.md`

**...check if a specific operation is allowed**
→ Check the access matrix in `FIRESTORE_RULES_QUICK_REF.md`

**...troubleshoot a permission error**
→ See "Common Issues" in `FIRESTORE_RULES_QUICK_REF.md` or `FIRESTORE_SECURITY_RULES_GUIDE.md`

**...modify the rules**
→ Edit `firestore.rules` and see "Rule Modification Guide" in `FIRESTORE_SECURITY_RULES_GUIDE.md`

**...understand a specific collection's rules**
→ See "Collection-by-Collection Breakdown" in `FIRESTORE_SECURITY_RULES_GUIDE.md`

---

## 📊 Security Architecture

### Visual Overview

![Firestore Security Architecture](firestore_security_diagram.png)

### Key Concepts

1. **Public Collections** 🌍
   - Anyone can read
   - Only owners can write
   - Examples: Stores, Products, Reviews

2. **Owner-Only Collections** 🔒
   - Only the owner can read/write
   - userId must match authenticated user
   - Examples: ChangeUser, Carts, Favorites

3. **Shared Access Collections** 👥
   - Multiple users can access
   - Based on participation or ownership
   - Examples: Orders (customer + store), Chat Rooms (participants)

---

## ⚠️ Important Notes

### Before Deployment

- ✅ Review the rules in `firestore.rules`
- ✅ Understand the breaking changes from "allow all" rules
- ✅ Have a backup plan (can revert in Firebase Console)

### After Deployment

- ⚠️ **MUST restart your Flutter app** (hot reload won't work)
- ✅ Test all major user flows
- ✅ Monitor Firebase Console for permission errors
- ✅ Check Flutter console for detailed error messages

### Security Best Practices

- 🔐 Never trust client data
- 🔐 Always validate on both client and server
- 🔐 Use the principle of least privilege
- 🔐 Monitor Firebase usage regularly
- 🔐 Update rules as your app evolves

---

## 🧪 Testing Checklist

After deploying, verify these flows work:

- [ ] User sign up and profile creation
- [ ] Role selection (customer/store owner)
- [ ] Store owner: Create store
- [ ] Store owner: Add products
- [ ] Customer: Browse stores and products
- [ ] Customer: Add to cart
- [ ] Customer: Create order
- [ ] Customer: Write review
- [ ] Both: Send chat messages

---

## 🆘 Troubleshooting

### "Missing or insufficient permissions" Error

1. Check user is authenticated: `FirebaseAuth.instance.currentUser != null`
2. Verify userId matches: `currentUser.uid == documentId`
3. Ensure required fields are present
4. Check `FIRESTORE_RULES_QUICK_REF.md` for specific collection rules

### Rules Not Taking Effect

1. Verify rules are published in Firebase Console
2. **Restart your app completely**
3. Clear app data/cache
4. Check Firebase Console → Rules tab for latest timestamp

### Deployment Fails

1. Check you're logged in: `firebase login`
2. Verify correct project: `firebase use <project-id>`
3. Check for syntax errors in `firestore.rules`
4. See deployment script output for details

---

## 📞 Getting Help

### Documentation Order (Read in This Order)

1. **`FIRESTORE_RULES_SUMMARY.md`** - Start here for overview
2. **`FIRESTORE_RULES_QUICK_REF.md`** - Quick reference during development
3. **`FIRESTORE_SECURITY_RULES_GUIDE.md`** - Deep dive when needed

### External Resources

- [Firebase Security Rules Docs](https://firebase.google.com/docs/firestore/security/get-started)
- [Security Rules Testing](https://firebase.google.com/docs/rules/unit-tests)
- [Common Patterns](https://firebase.google.com/docs/firestore/security/rules-conditions)

---

## 📈 Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-01-27 | Initial production-ready rules |

---

## 🎉 You're All Set!

Your Firestore security rules are now production-ready. Follow the Quick Start guide above to deploy them.

**Remember:** Security is an ongoing process. Review and update your rules as your app grows and evolves.

---

**Need help?** Check the troubleshooting sections in the documentation files above.

**Ready to deploy?** Run `.\deploy-firestore-rules.ps1` to get started!

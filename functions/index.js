// /**
//  * Import function triggers from their respective submodules:
//  *
//  * const {onCall} = require("firebase-functions/v2/https");
//  * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
//  *
//  * See a full list of supported triggers at https://firebase.google.com/docs/functions
//  */

// const { setGlobalOptions } = require("firebase-functions");
// const { onRequest } = require("firebase-functions/https");
// const logger = require("firebase-functions/logger");

// // For cost control, you can set the maximum number of containers that can be
// // running at the same time. This helps mitigate the impact of unexpected
// // traffic spikes by instead downgrading performance. This limit is a
// // per-function limit. You can override the limit for each function using the
// // `maxInstances` option in the function's options, e.g.
// // `onRequest({ maxInstances: 5 }, (req, res) => { ... })`.
// // NOTE: setGlobalOptions does not apply to functions using the v1 API. V1
// // functions should each use functions.runWith({ maxInstances: 10 }) instead.
// // In the v1 API, each function can only serve one request per container, so
// // this will be the maximum concurrent request count.
// setGlobalOptions({ maxInstances: 10 });

// // Create and deploy your first functions
// // https://firebase.google.com/docs/functions/get-started

// // exports.helloWorld = onRequest((request, response) => {
// //   logger.info("Hello logs!", {structuredData: true});
// //   response.send("Hello from Firebase!");
// // });
// const functions = require("firebase-functions");
// const admin = require("firebase-admin");
// const algoliasearch = require("algoliasearch").default;
// // Initialize Firebase Admin
// admin.initializeApp();

// // Algolia credentials - Replace with your actual credentials
// const ALGOLIA_APP_ID = "2O3UF93MUR";
// const ALGOLIA_ADMIN_KEY = "4bd7d2bbdc5af10557387c391ca5f04b";

// // Initialize Algolia client
// const client = algoliasearch(ALGOLIA_APP_ID, ALGOLIA_ADMIN_KEY);

// // Initialize Algolia indices
// const storesIndex = client.initIndex("stores");
// const productsIndex = client.initIndex("products");
// const usersIndex = client.initIndex("users");
// const reviewsIndex = client.initIndex("reviews");
// const postsIndex = client.initIndex("posts");

// // Helper function to prepare data for Algolia
// function prepareDataForAlgolia(data, documentId, collectionType) {
//   const preparedData = {
//     objectID: documentId,
//     _firestore_id: documentId,
//     _collection: collectionType,
//     ...data,
//   };

//   // Remove any undefined or null values
//   Object.keys(preparedData).forEach((key) => {
//     if (preparedData[key] === undefined || preparedData[key] === null) {
//       delete preparedData[key];
//     }
//   });

//   return preparedData;
// }

// // ==================== STORES SYNC ====================

// // Sync Stores on Create
// exports.onStoreCreated = functions.firestore
//   .document("Stores/{storeId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const storeId = context.params.storeId;

//     const preparedData = prepareDataForAlgolia(data, storeId, "stores");

//     logger.info(`Syncing store ${storeId} to Algolia`);
//     return storesIndex.saveObject(preparedData);
//   });

// // Sync Stores on Update
// exports.onStoreUpdated = functions.firestore
//   .document("Stores/{storeId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const storeId = context.params.storeId;

//     const preparedData = prepareDataForAlgolia(data, storeId, "stores");

//     logger.info(`Updating store ${storeId} in Algolia`);
//     return storesIndex.saveObject(preparedData);
//   });

// // Remove Store on Delete
// exports.onStoreDeleted = functions.firestore
//   .document("Stores/{storeId}")
//   .onDelete((snap, context) => {
//     const storeId = context.params.storeId;

//     logger.info(`Removing store ${storeId} from Algolia`);
//     return storesIndex.deleteObject(storeId);
//   });

// // ==================== PRODUCTS SYNC ====================

// // Sync Products on Create (both individual products and collection groups)
// exports.onProductCreated = functions.firestore
//   .document("product/{productId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const productId = context.params.productId;

//     const preparedData = prepareDataForAlgolia(data, productId, "products");

//     logger.info(`Syncing product ${productId} to Algolia`);
//     return productsIndex.saveObject(preparedData);
//   });

// // Sync Products on Update
// exports.onProductUpdated = functions.firestore
//   .document("product/{productId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const productId = context.params.productId;

//     const preparedData = prepareDataForAlgolia(data, productId, "products");

//     logger.info(`Updating product ${productId} in Algolia`);
//     return productsIndex.saveObject(preparedData);
//   });

// // Remove Product on Delete
// exports.onProductDeleted = functions.firestore
//   .document("product/{productId}")
//   .onDelete((snap, context) => {
//     const productId = context.params.productId;

//     logger.info(`Removing product ${productId} from Algolia`);
//     return productsIndex.deleteObject(productId);
//   });

// // Sync Sub-collection Products (for nested product structure)
// exports.onSubProductCreated = functions.firestore
//   .document("product/{storeId}/product/{productId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const storeId = context.params.storeId;
//     const productId = context.params.productId;
//     const fullProductId = `${storeId}_${productId}`;

//     const preparedData = prepareDataForAlgolia(data, fullProductId, "products");
//     preparedData.storeId = storeId;
//     preparedData.originalProductId = productId;

//     logger.info(`Syncing sub-product ${fullProductId} to Algolia`);
//     return productsIndex.saveObject(preparedData);
//   });

// exports.onSubProductUpdated = functions.firestore
//   .document("product/{storeId}/product/{productId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const storeId = context.params.storeId;
//     const productId = context.params.productId;
//     const fullProductId = `${storeId}_${productId}`;

//     const preparedData = prepareDataForAlgolia(data, fullProductId, "products");
//     preparedData.storeId = storeId;
//     preparedData.originalProductId = productId;

//     logger.info(`Updating sub-product ${fullProductId} in Algolia`);
//     return productsIndex.saveObject(preparedData);
//   });

// exports.onSubProductDeleted = functions.firestore
//   .document("product/{storeId}/product/{productId}")
//   .onDelete((snap, context) => {
//     const storeId = context.params.storeId;
//     const productId = context.params.productId;
//     const fullProductId = `${storeId}_${productId}`;

//     logger.info(`Removing sub-product ${fullProductId} from Algolia`);
//     return productsIndex.deleteObject(fullProductId);
//   });

// // ==================== USERS SYNC ====================

// // Sync Users on Create
// exports.onUserCreated = functions.firestore
//   .document("User/{userId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const userId = context.params.userId;

//     const preparedData = prepareDataForAlgolia(data, userId, "users");

//     logger.info(`Syncing user ${userId} to Algolia`);
//     return usersIndex.saveObject(preparedData);
//   });

// // Sync Users on Update
// exports.onUserUpdated = functions.firestore
//   .document("User/{userId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const userId = context.params.userId;

//     const preparedData = prepareDataForAlgolia(data, userId, "users");

//     logger.info(`Updating user ${userId} in Algolia`);
//     return usersIndex.saveObject(preparedData);
//   });

// // Remove User on Delete
// exports.onUserDeleted = functions.firestore
//   .document("User/{userId}")
//   .onDelete((snap, context) => {
//     const userId = context.params.userId;

//     logger.info(`Removing user ${userId} from Algolia`);
//     return usersIndex.deleteObject(userId);
//   });

// // ==================== REVIEWS SYNC ====================

// // Sync Reviews on Create
// exports.onReviewCreated = functions.firestore
//   .document("Reviews/{reviewId}/Reviews/{subReviewId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const reviewId = context.params.reviewId;
//     const subReviewId = context.params.subReviewId;
//     const fullReviewId = `${reviewId}_${subReviewId}`;

//     const preparedData = prepareDataForAlgolia(data, fullReviewId, "reviews");
//     preparedData.parentReviewId = reviewId;
//     preparedData.originalReviewId = subReviewId;

//     logger.info(`Syncing review ${fullReviewId} to Algolia`);
//     return reviewsIndex.saveObject(preparedData);
//   });

// // Sync Reviews on Update
// exports.onReviewUpdated = functions.firestore
//   .document("Reviews/{reviewId}/Reviews/{subReviewId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const reviewId = context.params.reviewId;
//     const subReviewId = context.params.subReviewId;
//     const fullReviewId = `${reviewId}_${subReviewId}`;

//     const preparedData = prepareDataForAlgolia(data, fullReviewId, "reviews");
//     preparedData.parentReviewId = reviewId;
//     preparedData.originalReviewId = subReviewId;

//     logger.info(`Updating review ${fullReviewId} in Algolia`);
//     return reviewsIndex.saveObject(preparedData);
//   });

// // Remove Review on Delete
// exports.onReviewDeleted = functions.firestore
//   .document("Reviews/{reviewId}/Reviews/{subReviewId}")
//   .onDelete((snap, context) => {
//     const reviewId = context.params.reviewId;
//     const subReviewId = context.params.subReviewId;
//     const fullReviewId = `${reviewId}_${subReviewId}`;

//     logger.info(`Removing review ${fullReviewId} from Algolia`);
//     return reviewsIndex.deleteObject(fullReviewId);
//   });

// // ==================== POSTS SYNC ====================

// // Sync Posts on Create (collection group)
// exports.onPostCreated = functions.firestore
//   .document("Post/{postId}")
//   .onCreate((snap, context) => {
//     const data = snap.data();
//     const postId = context.params.postId;

//     const preparedData = prepareDataForAlgolia(data, postId, "posts");

//     logger.info(`Syncing post ${postId} to Algolia`);
//     return postsIndex.saveObject(preparedData);
//   });

// // Sync Posts on Update
// exports.onPostUpdated = functions.firestore
//   .document("Post/{postId}")
//   .onUpdate((change, context) => {
//     const data = change.after.data();
//     const postId = context.params.postId;

//     const preparedData = prepareDataForAlgolia(data, postId, "posts");

//     logger.info(`Updating post ${postId} in Algolia`);
//     return postsIndex.saveObject(preparedData);
//   });

// // Remove Post on Delete
// exports.onPostDeleted = functions.firestore
//   .document("Post/{postId}")
//   .onDelete((snap, context) => {
//     const postId = context.params.postId;

//     logger.info(`Removing post ${postId} from Algolia`);
//     return postsIndex.deleteObject(postId);
//   });

// // ==================== BULK SYNC FUNCTIONS ====================

// // HTTP function to bulk sync all existing data
// exports.bulkSyncToAlgolia = functions.https.onRequest(async (req, res) => {
//   try {
//     const db = admin.firestore();

//     // Sync all stores
//     const storesSnapshot = await db.collection("Stores").get();
//     const storesData = storesSnapshot.docs.map((doc) =>
//       prepareDataForAlgolia(doc.data(), doc.id, "stores")
//     );
//     await storesIndex.saveObjects(storesData);
//     logger.info(`Bulk synced ${storesData.length} stores`);

//     // Sync all products (individual)
//     const productsSnapshot = await db.collection("product").get();
//     const productsData = productsSnapshot.docs.map((doc) =>
//       prepareDataForAlgolia(doc.data(), doc.id, "products")
//     );
//     await productsIndex.saveObjects(productsData);
//     logger.info(`Bulk synced ${productsData.length} products`);

//     // Sync all users
//     const usersSnapshot = await db.collection("User").get();
//     const usersData = usersSnapshot.docs.map((doc) =>
//       prepareDataForAlgolia(doc.data(), doc.id, "users")
//     );
//     await usersIndex.saveObjects(usersData);
//     logger.info(`Bulk synced ${usersData.length} users`);

//     res.json({
//       success: true,
//       message: "Bulk sync completed",
//       synced: {
//         stores: storesData.length,
//         products: productsData.length,
//         users: usersData.length,
//       },
//     });
//   } catch (error) {
//     logger.error("Bulk sync error:", error);
//     res.status(500).json({ error: error.message });
//   }
// });

// // HTTP function to sync sub-collections (products within stores)
// exports.bulkSyncSubProducts = functions.https.onRequest(async (req, res) => {
//   try {
//     const db = admin.firestore();

//     // Get all stores
//     const storesSnapshot = await db.collection("product").get();
//     const subProductsData = [];

//     for (const storeDoc of storesSnapshot.docs) {
//       const subProductsSnapshot = await storeDoc.ref
//         .collection("product")
//         .get();

//       for (const productDoc of subProductsSnapshot.docs) {
//         const data = productDoc.data();
//         const fullProductId = `${storeDoc.id}_${productDoc.id}`;

//         const preparedData = prepareDataForAlgolia(
//           data,
//           fullProductId,
//           "products"
//         );
//         preparedData.storeId = storeDoc.id;
//         preparedData.originalProductId = productDoc.id;

//         subProductsData.push(preparedData);
//       }
//     }

//     if (subProductsData.length > 0) {
//       await productsIndex.saveObjects(subProductsData);
//       logger.info(`Bulk synced ${subProductsData.length} sub-products`);
//     }

//     res.json({
//       success: true,
//       message: "Sub-products bulk sync completed",
//       synced: subProductsData.length,
//     });
//   } catch (error) {
//     logger.error("Sub-products bulk sync error:", error);
//     res.status(500).json({ error: error.message });
//   }
// });

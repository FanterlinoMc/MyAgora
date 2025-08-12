const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onCall } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

// Initialize Firebase Admin with explicit project ID to prevent timeout
admin.initializeApp({
  projectId: process.env.GCLOUD_PROJECT || 'cloudestores'
});

// Helper function to get FCM token
const getFCMToken = async (recipientId) => {
  try {
    const userDoc = await admin.firestore()
      .collection('User')
      .doc(recipientId)
      .get();

    return userDoc.exists ? userDoc.data()?.fcmToken : null;
  } catch (error) {
    console.error('Error getting FCM token:', error);
    return null;
  }
};

// Helper function to create notification message
const createNotificationMessage = (fcmToken, notification, isTest = false) => {
  const baseMessage = {
    token: fcmToken,
    notification: {
      title: notification.title || 'Notification',
      body: notification.body || 'You have a new notification',
    },
    data: {
      type: notification.type || 'general',
      orderId: notification.orderId || '',
      messageId: notification.messageId || '',
      customerName: notification.customerName || '',
      productSummary: notification.productSummary || '',
      clickAction: 'FLUTTER_NOTIFICATION_CLICK',
    },
    android: {
      notification: {
        channelId: 'high_importance_channel',
        priority: 'high',
        defaultSound: true,
        defaultVibrateTimings: true,
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
          badge: 1,
        },
      },
    },
  };

  // Add test-specific data if it's a test notification
  if (isTest && notification.data) {
    baseMessage.data = { ...baseMessage.data, ...notification.data };
  }

  return baseMessage;
};

exports.sendNotification = onDocumentCreated('Notifications/{notificationId}', async (event) => {
  try {
    const notification = event.data.data();

    if (!notification || !notification.recipientId) {
      console.log('Invalid notification data or missing recipientId');
      return null;
    }

    const fcmToken = await getFCMToken(notification.recipientId);

    if (!fcmToken) {
      console.log('No FCM token found for user:', notification.recipientId);
      return null;
    }

    const message = createNotificationMessage(fcmToken, notification);
    const response = await admin.messaging().send(message);

    console.log('Successfully sent notification:', response);
    return response;
  } catch (error) {
    console.error('Error sending notification:', error);
    // Don't throw error to prevent function failure
    return null;
  }
});

exports.sendTestNotification = onCall(async (request) => {
  try {
    // Check if user is authenticated
    if (!request.auth) {
      throw new Error('User must be authenticated');
    }

    const { recipientId, title, body, data: notificationData } = request.data;

    if (!recipientId) {
      throw new Error('recipientId is required');
    }

    const fcmToken = await getFCMToken(recipientId);

    if (!fcmToken) {
      throw new Error(`FCM token not found for user: ${recipientId}`);
    }

    const notification = {
      title: title || 'Test Notification',
      body: body || 'This is a test notification',
      type: 'test',
      data: notificationData
    };

    const message = createNotificationMessage(fcmToken, notification, true);
    const response = await admin.messaging().send(message);

    console.log('Successfully sent test notification to:', recipientId);
    return {
      success: true,
      messageId: response,
      recipientId: recipientId
    };
  } catch (error) {
    console.error('Error sending test notification:', error);
    throw new Error(error.message);
  }
});
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");

initializeApp();

exports.deleteMyAccount = onCall(
  { timeoutSeconds: 540 },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please sign in first."
      );
    }

    const authTime = request.auth.token.auth_time;
    const currentTime = Math.floor(Date.now() / 1000);

    if (!authTime || currentTime - authTime > 300) {
      throw new HttpsError(
        "failed-precondition",
        "Please reauthenticate before deleting your account."
      );
    }

    const uid = request.auth.uid;

    try {
      const db = getFirestore();
      const userRef = db.collection("users").doc(uid);

      // Delete user document and all nested collections.
      await db.recursiveDelete(userRef);

      // Delete Firebase Authentication account.
      await getAuth().deleteUser(uid);

      return {
        success: true,
        message: "Account and user data deleted successfully."
      };

    } catch (error) {
      console.error("Delete account error:", error);

      throw new HttpsError(
        "internal",
        "Unable to complete account deletion. Please try again."
      );
    }
  }
);

// OAuth 2.0 Web client ID from Firebase (client_type 3 in google-services.json).
// Required for GoogleSignIn.initialize(serverClientId: ...) so the plugin returns
// an idToken that FirebaseAuth can consume.
//
// Replace with values from your Firebase project after running flutterfire configure
// or downloading google-services.json / GoogleService-Info.plist.
const String kGoogleSignInServerClientId = 'YOUR_WEB_OAUTH_CLIENT_ID';

/// iOS OAuth client — must match `CLIENT_ID` in ios/Runner/GoogleService-Info.plist.
const String kGoogleSignInIOSClientId = 'YOUR_IOS_OAUTH_CLIENT_ID';

/// Android OAuth client (client_type 1) from google-services.json.
const String kGoogleSignInAndroidClientId = 'YOUR_ANDROID_OAUTH_CLIENT_ID';

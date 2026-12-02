import 'dart:async';

import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'config/posthog_config.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_in_app_messaging/firebase_in_app_messaging.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'features/auth/presentation/sign_in_screen.dart';
import 'features/onboarding/onboarding_service.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/onboarding/presentation/pages/consent_page.dart';
import 'features/onboarding/presentation/pages/star_registration_page.dart';
import 'features/subscription/presentation/subscription_screen.dart';
import 'services/auth_service.dart';
import 'widgets/star_info_sheet.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_screen.dart';
import 'services/analytics_service.dart';
import 'services/consent_service.dart';
import 'services/engagement_tracking_service.dart';
import 'services/firestore_sync_service.dart';
import 'services/klaviyo_service.dart';
import 'services/locale_service.dart';
import 'services/paywall_flow_service.dart';
import 'services/saved_stars_service.dart';
import 'services/star_link_service.dart';
import 'services/star_notification_service.dart';
import 'services/subscription_availability_service.dart';
import 'services/background_music_service.dart';
import 'web_utils.dart';

/// Background message handler for Firebase Messaging.
/// Must be a top-level function (not a class method).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Nothing to track here: a message arriving is not an open. Klaviyo opens
  // are tracked when the notification is tapped (natively on iOS, through
  // MainActivity on Android).
}

/// Global navigator key for handling deep links from notifications
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

bool _firebaseInitialized = false;
bool _returningUserServicesStarted = false;

/// Handle notification tap - extracts and opens links from notification data.
/// Supports both external URLs and in-app deep links.
///
/// Expected data format from push notification:
/// - "link": "https://www.star-registration.com" (external URL)
/// - "url": "https://..." (alternative key for external URL)
/// - "registration_number": "OSR-123456" (in-app: navigate to star)
/// - "screen": "subscription" (in-app: navigate to screen)
Future<void> _handleNotificationTap(RemoteMessage message) async {
  final data = message.data;
  debugPrint('Notification tapped with data: $data');

  final type = data['type'];
  final title = message.notification?.title;
  unawaited(AnalyticsService.instance.logPushOpened(
    source: 'firebase',
    properties: {
      if (type is String && type.isNotEmpty) 'message_type': type,
      if (title != null && title.isNotEmpty) 'title': title,
    },
  ));

  await _routeNotificationData(data);
}

/// A Klaviyo push was tapped (see [KlaviyoService.onPushOpened]).
Future<void> _handleKlaviyoPushOpened(Map<String, dynamic> data) async {
  unawaited(AnalyticsService.instance.logPushOpened(
    source: 'klaviyo',
    properties: KlaviyoService.pushOpenProperties(data),
  ));

  // On iOS the Klaviyo SDK opens the push's link itself; routing it here as
  // well would open it twice.
  if (defaultTargetPlatform == TargetPlatform.android) {
    await _routeNotificationData(data);
  }
}

/// Open whatever a tapped notification points at. Shared by Firebase
/// notifications and Klaviyo pushes.
Future<void> _routeNotificationData(Map<String, dynamic> data) async {
  // Check for external URL (supports multiple key names)
  final link = data['link'] ?? data['url'] ?? data['deep_link'];
  if (link != null && link.isNotEmpty) {
    try {
      final uri = Uri.parse(link);
      debugPrint('Opening URL from notification: $uri');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    } catch (e) {
      debugPrint('Error opening URL from notification: $e');
    }
  }

  // Check for in-app deep links
  final registrationNumber = data['registration_number'] ?? data['star'];
  if (registrationNumber != null && registrationNumber.isNotEmpty) {
    debugPrint('Deep link to star: $registrationNumber');
    // Store for HomeScreen to pick up and search
    await OnboardingService.saveFoundStarFromNotification(registrationNumber);
    return;
  }

  // Check for screen navigation
  final screen = data['screen'];
  if (screen != null && navigatorKey.currentState != null) {
    switch (screen) {
      case 'subscription':
        navigatorKey.currentState!.push(
          MaterialPageRoute(
            builder: (_) => SubscriptionScreen(
              onComplete: () => navigatorKey.currentState?.pop(),
            ),
          ),
        );
        break;
      // Add more screens as needed
    }
  }
}

/// Initialize star visibility notification services
/// Note: Firestore sync is deferred until after onboarding to avoid triggering
/// notification permission dialogs prematurely
Future<void> _initializeStarNotificationServices() async {
  try {
    // Initialize notification service (but don't request permissions - onboarding handles that)
    await StarNotificationService.instance.initialize();

    // Load saved stars
    await SavedStarsService.instance.load();

    // Check if user has completed onboarding before initializing Firestore sync
    // This prevents triggering notification permission dialogs for new users
    final onboardingComplete = await OnboardingService.isOnboardingComplete();
    if (onboardingComplete) {
      // Firestore sync must not block app startup (it can hang when offline).
      unawaited(() async {
        try {
          // Initialize Firestore sync for cloud-based notifications
          await FirestoreSyncService.instance
              .initialize()
              .timeout(const Duration(seconds: 8));

          // Sync all saved stars to Firestore (Firebase Functions handles notifications)
          await FirestoreSyncService.instance
              .syncSavedStars()
              .timeout(const Duration(seconds: 8));
        } catch (e) {
          debugPrint('Deferred Firestore sync failed: $e');
        }
      }());
    }

    debugPrint('Star notification services initialized successfully');
  } catch (e) {
    debugPrint('Error initializing star notification services: $e');
  }
}

/// Start returning-user services without blocking the first rendered screen.
///
/// On physical iOS devices these paths can wait on APNs/FCM or network-backed
/// SDK initialization, while simulators often fail or return faster. Keeping
/// them off the startup critical path prevents a blank/loading screen from
/// hiding the registration/login flow.
void _startReturningUserServices() {
  if (kIsWeb || !_firebaseInitialized || _returningUserServicesStarted) return;
  _returningUserServicesStarted = true;

  unawaited(() async {
    try {
      // Set up Firebase Messaging background handler
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      // Handle notification tap when app is in background
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Handle notification tap that launched the app from terminated state
      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        // Delay slightly to ensure app is ready
        Future.delayed(const Duration(milliseconds: 500), () {
          _handleNotificationTap(initialMessage);
        });
      }

      // Initialize Klaviyo for returning users
      final locale = LocaleService.instance.locale;
      final languageCode = locale?.languageCode ??
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      await KlaviyoService.instance
          .initialize(languageCode)
          .timeout(const Duration(seconds: 8));
      KlaviyoService.instance.setupTokenRefreshListener();
      // Re-send the push token on every launch (no-op without permission).
      unawaited(KlaviyoService.instance.registerPushTokenIfPermitted());

      // Initialize star visibility notification services
      await _initializeStarNotificationServices()
          .timeout(const Duration(seconds: 12));
    } catch (e) {
      debugPrint('Deferred returning-user services failed: $e');
    }
  }());
}

void main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Tapped Klaviyo pushes: record the open, and on Android follow its link.
    KlaviyoService.instance.onPushOpened = _handleKlaviyoPushOpened;

    // Links from the website that open the app on a star
    StarLinkService.instance.initialize();

    // Initialize PostHog
    final posthogConfig = PostHogConfig(posthogApiKey)
      ..host = posthogHost
      ..debug = kDebugMode;
    if (kIsWeb) {
      // Never block startup on analytics. Inside a cross-origin iframe (the
      // partner embed) storage is partitioned and this future can hang, which
      // stalls main() before runApp and leaves the page on its spinner.
      unawaited(
        Posthog()
            .setup(posthogConfig)
            .catchError((Object e) => debugPrint('PostHog setup failed: $e')),
      );
    } else {
      await Posthog().setup(posthogConfig);
    }

    if (kIsWeb) {
      registerStellariumViewFactory();
    }

    // Load locale preference
    await LocaleService.instance.load();

    // Initialize Firebase (only on mobile platforms)
    if (!kIsWeb) {
      try {
        await Firebase.initializeApp();
        _firebaseInitialized = true;
        debugPrint(
          '[FIREBASE] connected to '
          'projectId=${Firebase.app().options.projectId} '
          'iosBundleId=${Firebase.app().options.iosBundleId} '
          'appId=${Firebase.app().options.appId}',
        );
        AnalyticsService.instance.initialize();

        // Apply Google Consent Mode v2 state (EU User Consent Policy).
        // Manifest/plist defaults are "denied"; this grants automatically
        // outside the EEA/UK/CH and re-applies the stored user choice.
        await ConsentService.instance.initialize();

        // Initialize Crashlytics
        FlutterError.onError =
            FirebaseCrashlytics.instance.recordFlutterFatalError;

        // Disable Crashlytics in debug mode (optional - remove if you want debug crashes)
        await FirebaseCrashlytics.instance
            .setCrashlyticsCollectionEnabled(!kDebugMode);

        // Initialize Firebase In-App Messaging
        // Messages are configured in Firebase Console and shown automatically
        FirebaseInAppMessaging.instance.setMessagesSuppressed(false);
        FirebaseInAppMessaging.instance.setAutomaticDataCollectionEnabled(true);
      } catch (e) {
        debugPrint('Firebase initialization error: $e');
      }
    }

    // Initialize Adapty SDK (only on mobile platforms)
    if (!kIsWeb) {
      try {
        await Adapty().activate(
          configuration: AdaptyConfiguration(
            apiKey: 'public_live_IOi0yFDb.WFTHrIKk8DzeTfEPmBwQ',
          )
            ..withLogLevel(AdaptyLogLevel.error)
            // Advertising ID (Android) only with consent. Decided once per
            // launch, so a consent change applies from the next start.
            ..withGoogleAdvertisingIdCollectionDisabled(
                !ConsentService.instance.isGranted)
            ..withActivateUI(true),
        );

        // Check if subscription services are available (async, non-blocking)
        // This allows users in China (no Google Play) to use the app without paywalls
        unawaited(SubscriptionAvailabilityService.instance.checkAvailability());

        // Prefetch the A/B-tested paywall flow variant (async, non-blocking)
        unawaited(PaywallFlowService.instance.load());
      } catch (e) {
        debugPrint('Adapty initialization error: $e');
        // Mark subscription services as unavailable if Adapty fails to initialize
        // This bypasses paywalls for users who can't access the service
        SubscriptionAvailabilityService.instance.markUnavailable();
      }
    }

    // Set up Firebase Messaging and notification services (only on mobile platforms)
    // Only initialize these for returning users who completed onboarding
    // to avoid triggering notification permission dialogs for new users
    if (!kIsWeb) {
      final onboardingComplete = await OnboardingService.isOnboardingComplete();

      if (onboardingComplete) {
        _startReturningUserServices();
      } else {
        // For new users, just load saved stars (no Firebase Messaging setup)
        await SavedStarsService.instance.load();
      }
    }

    runApp(const StellariumApp());
  }, (error, stack) {
    // Catch errors outside of Flutter framework
    if (!kIsWeb && _firebaseInitialized) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    }
  });
}

class StellariumApp extends StatefulWidget {
  const StellariumApp({super.key});

  @override
  State<StellariumApp> createState() => _StellariumAppState();
}

class _StellariumAppState extends State<StellariumApp> {
  @override
  void initState() {
    super.initState();
    LocaleService.instance.addListener(_onLocaleChanged);
    // Start background music after app is loaded
    BackgroundMusicService.instance.initialize();
  }

  @override
  void dispose() {
    LocaleService.instance.removeListener(_onLocaleChanged);
    super.dispose();
  }

  void _onLocaleChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Stellarium',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [PosthogObserver()],
      // Localization support
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: LocaleService.supportedLocales,
      // Use custom locale if set, otherwise use system locale
      locale: LocaleService.instance.locale,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.transparent,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: const AppEntryPoint(),
    );
  }
}

/// Entry point that checks onboarding status and routes accordingly
class AppEntryPoint extends StatefulWidget {
  const AppEntryPoint({super.key});

  @override
  State<AppEntryPoint> createState() => _AppEntryPointState();
}

enum AppScreen {
  loading,
  consent,
  onboarding,
  signIn,
  starRegistration,
  subscription,
  home
}

class _AppEntryPointState extends State<AppEntryPoint> {
  AppScreen _currentScreen = AppScreen.loading;

  // Where to route after the standalone consent banner (existing users who
  // completed onboarding before the banner was introduced).
  AppScreen _screenAfterConsent = AppScreen.home;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    // Web has no Firebase configured (main() skips Firebase.initializeApp on
    // web), so the auth-gated routing below throws on FirebaseAuth.instance and
    // the app hangs on the loading spinner. For web, skip straight to the sky
    // view so the engine can be tested. Mobile is unaffected.
    if (kIsWeb) {
      setState(() => _currentScreen = AppScreen.home);
      return;
    }

    final onboardingComplete = await OnboardingService.isOnboardingComplete();
    final signInCompleted = await OnboardingService.isSignInCompleted();

    AuthService.instance.debugDumpState('startup');
    debugPrint(
      '[ROUTE] onboardingComplete=$onboardingComplete '
      'signInCompleted=$signInCompleted '
      'isSignedIn=${AuthService.instance.isSignedIn}',
    );

    // The iOS Keychain persists Firebase Auth's refresh token across app
    // uninstalls, so FirebaseAuth.currentUser can be non-null on a "fresh"
    // install. If the user hasn't actively signed in (or skipped) in this
    // install, drop the stale session so the app doesn't operate under an
    // identity the user didn't choose here.
    if (!signInCompleted && AuthService.instance.isSignedIn) {
      debugPrint('[ROUTE] clearing stale Keychain session');
      await AuthService.instance.signOut();
    }

    setState(() {
      if (!onboardingComplete) {
        _currentScreen = AppScreen.onboarding;
      } else if (!signInCompleted) {
        _currentScreen = AppScreen.signIn;
      } else {
        _currentScreen = AppScreen.starRegistration;
      }
      // Existing users never see onboarding again, so show the GDPR consent
      // banner once as an interstitial before their normal route.
      if (onboardingComplete && ConsentService.instance.needsPrompt) {
        _screenAfterConsent = _currentScreen;
        _currentScreen = AppScreen.consent;
      }
      debugPrint('[ROUTE] -> $_currentScreen');
    });
  }

  void _onOnboardingComplete() {
    // After onboarding, always show sign-in. The user just finished onboarding,
    // so by definition they haven't picked a provider in this install yet.
    debugPrint('[ROUTE] onboarding complete -> signIn');
    setState(() {
      _currentScreen = AppScreen.signIn;
    });
  }

  void _onSignInComplete() {
    debugPrint('[ROUTE] sign-in complete (or skipped)');
    AuthService.instance.debugDumpState('post-signin');
    unawaited(OnboardingService.markSignInCompleted());
    setState(() {
      _currentScreen = AppScreen.starRegistration;
    });
  }

  Future<void> _onStarRegistrationComplete({bool starFound = false}) async {
    // If a star was found, skip subscription and go directly to home
    if (starFound) {
      setState(() {
        _currentScreen = AppScreen.home;
      });
      return;
    }

    // Check if user has already subscribed
    final subscriptionShown = await OnboardingService.isSubscriptionShown();

    // Check if engagement paywall was already triggered (user exceeded 2-min free time)
    await EngagementTrackingService.instance.load();
    final engagementPaywallTriggered =
        EngagementTrackingService.instance.paywallTriggered;

    // A/B test (Adapty remote config on 'night_sky_view'): in the
    // explore-first flow the post-onboarding paywall is skipped - the user
    // explores the sky and the 2-min engagement gate / warning banner CTA
    // takes over as the paywall moment.
    await PaywallFlowService.instance.load();
    final exploreFirst = PaywallFlowService.instance.isExploreFirst;

    // PAYWALL COORDINATION:
    // We have two paywall entry points with different placement IDs:
    // 1. SubscriptionScreen ('night_sky_view') - skippable, shown to new users after onboarding
    // 2. SubscriptionRequiredScreen ('non_skippable_paywall') - forced, shown after 2-min free time
    //
    // Problem: Without coordination, returning users who exceeded free time would see BOTH:
    // - First 'night_sky_view' (from this flow)
    // - Then 'non_skippable_paywall' (from HomeScreen._checkAndShowPaywallIfNeeded)
    //
    // Solution: If engagementPaywallTriggered is true, skip SubscriptionScreen here.
    // HomeScreen will handle showing the forced paywall via _checkAndShowPaywallIfNeeded.
    setState(() {
      if (!kIsWeb && !subscriptionShown && !engagementPaywallTriggered && !exploreFirst) {
        _currentScreen = AppScreen.subscription;
      } else {
        _currentScreen = AppScreen.home;
      }
    });
  }

  void _onSubscriptionComplete() {
    // After subscription, go to home
    setState(() {
      _currentScreen = AppScreen.home;
    });
  }

  void _onStarFound(StarInfo starInfo) {
    // Save the found star info for later use
    OnboardingService.saveFoundStar(starInfo);
  }

  @override
  Widget build(BuildContext context) {
    switch (_currentScreen) {
      case AppScreen.loading:
        return const Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: CircularProgressIndicator(
              color: Color(0xFF33B4E8),
            ),
          ),
        );

      case AppScreen.consent:
        return ConsentPage(
          onContinue: () {
            setState(() {
              _currentScreen = _screenAfterConsent;
            });
          },
        );

      case AppScreen.onboarding:
        return OnboardingScreen(
          onComplete: _onOnboardingComplete,
        );

      case AppScreen.signIn:
        return SignInScreen(
          onSignedIn: _onSignInComplete,
          onSkip: _onSignInComplete,
        );

      case AppScreen.subscription:
        return SubscriptionScreen(
          onComplete: _onSubscriptionComplete,
        );

      case AppScreen.starRegistration:
        return Scaffold(
          backgroundColor: Colors.black,
          body: StarRegistrationPage(
            onContinue: _onStarRegistrationComplete,
            onSkip: () => _onStarRegistrationComplete(),
            onStarFound: _onStarFound,
          ),
        );

      case AppScreen.home:
        return const HomeScreen();
    }
  }
}

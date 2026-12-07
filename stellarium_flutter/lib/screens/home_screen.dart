import 'dart:async';
import 'dart:ui' as ui;

import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/onboarding/onboarding_service.dart';
import '../features/subscription/presentation/subscription_required_screen.dart';
import '../features/subscription/presentation/subscription_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/app_review_service.dart';
import '../services/engagement_tracking_service.dart';
import '../services/locale_service.dart';
import '../services/registry_sync_service.dart';
import '../services/reverse_geocoding.dart';
import '../services/subscription_availability_service.dart';
import '../services/saved_stars_service.dart';
import '../services/search_history_service.dart';
import '../services/shop_link_service.dart';
import '../services/sky_time_tracking_service.dart';
import '../services/star_link_service.dart';
import '../stellarium/stellarium.dart';
import '../utils/binary_pair.dart';
import '../utils/sun_times.dart';
import '../widgets/bottom_bar.dart';
import '../widgets/desktop_dock.dart';
import '../widgets/settings_panel.dart';
import '../widgets/sky_view.dart';
import '../widgets/star_info_sheet.dart';
import '../widgets/stellarium_webview.dart';
import '../widgets/time_slider.dart';
import 'certificate_scanner_factory.dart';
import 'star_viewer_screen.dart';

const String _googleApiKey = 'AIzaSyCc4LPIozIoEHVAMFz5uyQ_LrT1nAlbmfc';

/// The main screen displaying the sky view with controls.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  final GlobalKey<SkyViewState> _skyViewKey = GlobalKey<SkyViewState>();
  final TextEditingController _searchController = TextEditingController();

  // Default observer - will be updated with saved location
  Observer _observer = Observer.now(
    latitude: Observer.deg2rad(OnboardingService.defaultLatitude),
    longitude: Observer.deg2rad(OnboardingService.defaultLongitude),
  );

  @override
  void initState() {
    super.initState();
    // Register for app lifecycle events
    WidgetsBinding.instance.addObserver(this);
    // Track home screen view
    AnalyticsService.instance.logScreenView(screenName: 'home');
    // Load saved stars and search history
    SavedStarsService.instance.load();
    SearchHistoryService.instance.load();
    // Load saved location from onboarding
    _loadSavedLocation();
    // Initialize and start app review tracking
    _initAppReviewTracking();
    // Initialize engagement tracking for Firebase In-App Messaging
    _initEngagementTracking();
    // Keep analytics informed about who the user is (owner, subscriber, ...)
    SavedStarsService.instance.addListener(_syncAnalyticsProfile);
    _syncAnalyticsProfile(refreshSubscription: true);
    // A link can open the app on a star while the sky view is already showing
    StarLinkService.instance.pending.addListener(_openLinkedStar);
  }

  /// Search for the star a link opened the app on.
  ///
  /// Before the engine is ready the number stays waiting and
  /// [_checkOnboardingFoundStar] takes it. While another screen (paywall,
  /// settings) covers the sky view it is left for that screen, or for the
  /// return to this one.
  void _openLinkedStar() {
    if (!mounted || !_isEngineReady) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    final number = StarLinkService.instance.take();
    if (number != null) _searchRegistrationNumber(number);
  }

  final DateTime _homeOpenedAt = DateTime.now();
  bool _skyReadyLogged = false;
  bool? _isSubscriberForAnalytics;

  /// Tell analytics whether this is a star owner, a subscriber, how many
  /// stars are saved and the app language. The subscription status is only
  /// re-read on launch and when the app returns to the foreground.
  Future<void> _syncAnalyticsProfile({bool refreshSubscription = false}) async {
    await SavedStarsService.instance.load();

    if (refreshSubscription &&
        !kIsWeb &&
        SubscriptionAvailabilityService.instance.isAvailable) {
      try {
        final profile = await Adapty().getProfile();
        _isSubscriberForAnalytics =
            profile.accessLevels.values.any((level) => level.isActive);
      } catch (e) {
        debugPrint('Analytics profile: subscription status unavailable: $e');
      }
    }

    final locale =
        LocaleService.instance.locale ?? ui.PlatformDispatcher.instance.locale;
    await AnalyticsService.instance.setUserProfile(
      isStarOwner: SavedStarsService.instance.hasValidRegistration(),
      savedStarCount: SavedStarsService.instance.savedStars.length,
      isSubscriber: _isSubscriberForAnalytics,
      language: locale.languageCode,
    );
  }

  Future<void> _initAppReviewTracking() async {
    await AppReviewService.instance.load();
    AppReviewService.instance.startTracking();
  }

  Future<void> _initEngagementTracking() async {
    await EngagementTrackingService.instance.load();
    // Set up paywall callback
    EngagementTrackingService.instance.onPaywallTrigger = _showEngagementPaywall;
    // Warn shortly before the free-time gate so the paywall isn't a surprise
    EngagementTrackingService.instance.onPaywallWarning = _showEngagementWarning;
    // Tracking starts when engine is ready (in _onEngineReady)

    // If paywall was previously triggered, check if user still needs to see it
    // (they may have closed the app without subscribing)
    if (EngagementTrackingService.instance.paywallTriggered) {
      _checkAndShowPaywallIfNeeded();
    }
  }

  /// Check if unsubscribed user needs to see the paywall on app restart
  Future<void> _checkAndShowPaywallIfNeeded() async {
    if (kIsWeb) return;

    // Wait for SavedStarsService to load
    await SavedStarsService.instance.load();

    // Check 1: User has valid registration → FREE forever
    if (SavedStarsService.instance.hasValidRegistration()) {
      debugPrint('EngagementPaywall: User has valid registration, no paywall needed');
      return;
    }

    // Check 2: User is already subscribed
    final isSubscribed = await _isUserSubscribed();
    if (isSubscribed) {
      debugPrint('EngagementPaywall: User is subscribed, no paywall needed');
      return;
    }

    // User has exceeded free time and is not subscribed - show paywall
    debugPrint('EngagementPaywall: User exceeded free time, showing paywall on restart');

    // Small delay to ensure UI is ready
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SubscriptionRequiredScreen(
          onComplete: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    ).then((_) {
      // Check if a star was found during the paywall flow
      if (mounted) _checkOnboardingFoundStar();
    });
  }

  /// Check if user has an active Adapty subscription.
  /// Returns true if subscribed OR if subscription services are unavailable
  /// (e.g., in China where Google Play is blocked).
  Future<bool> _isUserSubscribed() async {
    // If subscription services are unavailable, treat user as "subscribed"
    // so they can use the app without being blocked by paywalls
    if (!SubscriptionAvailabilityService.instance.isAvailable) {
      debugPrint('Subscription services unavailable - bypassing paywall');
      return true;
    }

    try {
      final profile = await Adapty().getProfile();
      return profile.accessLevels.values.any((level) => level.isActive);
    } catch (e) {
      debugPrint('Error checking subscription: $e');
      return false;
    }
  }

  /// Show a warning banner shortly before the free-time paywall triggers
  Future<void> _showEngagementWarning() async {
    if (kIsWeb) return;
    if (!mounted) return;

    // Same bypass checks as the paywall itself, but without marking the
    // trigger as handled - that stays owned by _showEngagementPaywall.
    if (SavedStarsService.instance.hasValidRegistration()) return;
    final isSubscribed = await _isUserSubscribed();
    if (isSubscribed) return;
    if (!mounted) return;

    AnalyticsService.instance.logEngagementGateWarningShown();

    setState(() {
      _showGateWarning = true;
      _gateWarningSecondsLeft = EngagementTrackingService.instance.secondsUntilPaywall;
    });

    // Tick the countdown every second; the service is the source of truth so
    // the display stays correct across pause/resume. The banner stays until
    // dismissed or the paywall takes over.
    _gateWarningTimer?.cancel();
    _gateWarningTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final secondsLeft = EngagementTrackingService.instance.secondsUntilPaywall;
      setState(() {
        _gateWarningSecondsLeft = secondsLeft;
      });
      if (secondsLeft <= 0) timer.cancel();
    });
  }

  void _dismissGateWarning() {
    _gateWarningTimer?.cancel();
    setState(() {
      _showGateWarning = false;
    });
  }

  void _onGateWarningCtaTap() {
    AnalyticsService.instance.logEngagementGateWarningCta();
    _dismissGateWarning();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SubscriptionScreen(
          onComplete: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  /// Show engagement paywall after 2 minutes of cumulative sky viewing
  Future<void> _showEngagementPaywall() async {
    if (kIsWeb) return;
    if (!mounted) return;

    debugPrint('EngagementPaywall: Checking if paywall should show...');

    // Check 1: User has valid registration → FREE forever
    if (SavedStarsService.instance.hasValidRegistration()) {
      debugPrint('EngagementPaywall: User has valid registration, skipping paywall');
      EngagementTrackingService.instance.markPaywallHandled();
      return;
    }

    // Check 2: User is already subscribed
    final isSubscribed = await _isUserSubscribed();
    if (isSubscribed) {
      debugPrint('EngagementPaywall: User is already subscribed, skipping paywall');
      EngagementTrackingService.instance.markPaywallHandled();
      return;
    }

    debugPrint('EngagementPaywall: Navigating to subscription required screen...');

    // Navigate to SubscriptionRequiredScreen
    if (!mounted) return;
    if (_showGateWarning) _dismissGateWarning();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SubscriptionRequiredScreen(
          onComplete: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    ).then((_) {
      // Check if a star was found during the paywall flow
      if (mounted) _checkOnboardingFoundStar();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Handle app lifecycle for review and engagement tracking
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        AppReviewService.instance.pauseTracking();
        EngagementTrackingService.instance.pauseTracking();
        SkyTimeTrackingService.instance.pause();
        break;
      case AppLifecycleState.resumed:
        AppReviewService.instance.resumeTracking();
        EngagementTrackingService.instance.resumeTracking();
        SkyTimeTrackingService.instance.resume();
        _syncAnalyticsProfile(refreshSubscription: true);
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _loadSavedLocation() async {
    final location = await OnboardingService.getUserLocationOrDefault();
    setState(() {
      _observer = Observer.now(
        latitude: Observer.deg2rad(location.latitude),
        longitude: Observer.deg2rad(location.longitude),
      );
    });
    // Also update the engine/webview location
    _skyViewKey.currentState?.webView?.setLocation(
      location.latitude,
      location.longitude,
    );
    _skyViewKey.currentState?.engine?.setLocation(
      latitude: Observer.deg2rad(location.latitude),
      longitude: Observer.deg2rad(location.longitude),
    );
    // Reverse geocode to get location name
    _reverseGeocodeCurrentLocation();
  }

  Future<void> _reverseGeocodeCurrentLocation() async {
    final lat = Observer.rad2deg(_observer.latitude);
    final lng = Observer.rad2deg(_observer.longitude);

    // Get current language for localized results
    final locale = LocaleService.instance.locale ?? ui.PlatformDispatcher.instance.locale;
    final language = locale.languageCode;

    // Native OS geocoder first (free), Google as fallback.
    final result = await reverseGeocode(
      latitude: lat,
      longitude: lng,
      language: language,
      googleApiKey: _googleApiKey,
    );

    final name = result?.formatted;
    if (name != null && mounted) {
      setState(() {
        _locationName = name;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppReviewService.instance.stopTracking();
    EngagementTrackingService.instance.stopTracking();
    SkyTimeTrackingService.instance.stop();
    SavedStarsService.instance.removeListener(_syncAnalyticsProfile);
    StarLinkService.instance.pending.removeListener(_openLinkedStar);
    _timeUpdateTimer?.cancel();
    _gateWarningTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _startTimeUpdateTimer() {
    _timeUpdateTimer?.cancel();
    // Update every 500ms to keep time display in sync (fallback for web)
    _timeUpdateTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      // Convert UTC to local for display
      final currentTime = _currentTime.toLocal();
      final timeStr = '${currentTime.hour.toString().padLeft(2, '0')}:${currentTime.minute.toString().padLeft(2, '0')}';
      // Only rebuild if displayed time has changed
      if (timeStr != _lastDisplayedTime) {
        setState(() {
          _lastDisplayedTime = timeStr;
        });
      }
    });
  }

  /// Called when the engine's time changes (from WebView listener)
  void _onEngineTimeChanged(double utc) {
    if (!mounted) return;
    // Convert UTC to local for display
    final currentTimeUtc = Observer.mjdToDateTime(utc);
    final currentTimeLocal = currentTimeUtc.toLocal();
    final timeStr = '${currentTimeLocal.hour.toString().padLeft(2, '0')}:${currentTimeLocal.minute.toString().padLeft(2, '0')}';
    final newDate = DateTime(currentTimeLocal.year, currentTimeLocal.month, currentTimeLocal.day);

    // Check if we need to rebuild
    final needsRebuild = timeStr != _lastDisplayedTime ||
        _sliderDate?.year != newDate.year ||
        _sliderDate?.month != newDate.month ||
        _sliderDate?.day != newDate.day;

    if (needsRebuild) {
      setState(() {
        _lastDisplayedTime = timeStr;
        _sliderDate = newDate;
        // Also update observer UTC to stay in sync
        _observer = Observer(
          latitude: _observer.latitude,
          longitude: _observer.longitude,
          altitude: _observer.altitude,
          utc: utc,
          azimuth: _observer.azimuth,
          elevation: _observer.elevation,
          fov: _observer.fov,
        );
      });
    }
  }

  final StellariumSettings _settings = StellariumSettings();
  bool _gyroscopeEnabled = false; // Start disabled, enable when gyroscope is confirmed available
  bool _gyroscopeAvailable = false;
  bool _subMenuOpening = false; // Track if sub-menu is about to open
  StarInfo? _selectedStarInfo; // Currently selected star info (shown inline, not modal)
  Future<StarInfo?>? _registryFuture; // Future for loading registry data
  SelectedObjectInfo? _selectedObjectInfo; // Selection info for callbacks
  List<SearchSuggestion> _searchSuggestions = []; // Search history suggestions
  String? _locationName; // Display name for current location
  bool _showTimeSlider = false; // Track if time slider is visible
  bool _isTimePaused = false; // Track if time is paused
  DateTime? _sliderDate; // The date (year, month, day) shown on slider - only changes with day arrows
  Timer? _timeUpdateTimer; // Timer to refresh time display
  String _lastDisplayedTime = ''; // Track last displayed time to avoid unnecessary rebuilds
  bool _starTrackEnabled = false; // Track if star 24h path is visible
  bool _isEngineReady = false; // Track if Stellarium engine has loaded
  bool _showGateWarning = false; // Free-preview-ending warning banner visibility
  int _gateWarningSecondsLeft = 0; // Countdown shown in the gate warning banner
  Timer? _gateWarningTimer; // 1s ticker updating the banner countdown


  /// Get current time from engine, falling back to observer or system time
  DateTime get _currentTime {
    // Try to get from engine first
    final engine = _skyViewKey.currentState?.engine;
    if (engine != null && engine.isInitialized) {
      return Observer.mjdToDateTime(engine.observer.utc);
    }
    // Fall back to observer
    return Observer.mjdToDateTime(_observer.utc);
  }

  @override
  Widget build(BuildContext context) {
    final hasStarInfo = _selectedStarInfo != null;
    // In a wide browser window the search and the star info sit in a centred
    // dock instead of spanning the whole window.
    final wideLayout =
        kIsWeb && MediaQuery.sizeOf(context).width >= kDesktopDockBreakpoint;

    // Simple Stack layout - Flutter's hit-testing naturally blocks touches on UI elements.
    // SkyView has its own Listener that forwards non-blocked touches to the WebView.
    return Scaffold(
      backgroundColor: Colors.transparent,
      // GestureDetector to unfocus search field, hide suggestions, and close time slider when tapping elsewhere
      body: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
          if (_searchSuggestions.isNotEmpty || _showTimeSlider) {
            setState(() {
              _searchSuggestions = [];
              _showTimeSlider = false;
            });
          }
        },
        behavior: HitTestBehavior.translucent,
        child: Stack(
        children: [
          // Sky view with night mode filter (full screen, at bottom of stack)
          ColorFiltered(
            colorFilter: _settings.nightMode
                ? const ColorFilter.matrix(<double>[
                    0.8, 0, 0, 0, 0, // Red
                    0, 0.2, 0, 0, 0, // Green (reduced)
                    0, 0, 0.2, 0, 0, // Blue (reduced)
                    0, 0, 0, 1, 0, // Alpha
                  ])
                : const ColorFilter.mode(
                    Colors.transparent,
                    BlendMode.dst,
                  ),
            child: SkyView(
              key: _skyViewKey,
              initialObserver: _observer,
              showFps: false,
              showCoordinates: false,
              gyroscopeEnabled: _gyroscopeEnabled,
              onObserverChanged: (observer) {
                setState(() {
                  _observer = observer;
                });
              },
              onGyroscopeAvailabilityChanged: (available) {
                setState(() {
                  _gyroscopeAvailable = available;
                  // Auto-enable gyroscope when it becomes available (mobile only)
                  // On web, require explicit user tap to trigger permission request
                  if (!kIsWeb && available && !_gyroscopeEnabled) {
                    _gyroscopeEnabled = true;
                  }
                });
              },
              onObjectSelected: _onObjectSelected,
              onEngineReady: _onEngineReady,
              onTimeChanged: _onEngineTimeChanged,
              onTap: () {
                // Close time slider when tapping on sky view
                if (_showTimeSlider) {
                  setState(() {
                    _showTimeSlider = false;
                  });
                }
              },
            ),
          ),

          // Top bar with location and time (only when engine is ready)
          if (_isEngineReady)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: _buildTopBar(context),
            ),

          // Free-preview-ending warning banner (below top bar)
          if (_isEngineReady && _showGateWarning)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.of(context).padding.top + 60,
              child: _buildGateWarningBanner(context),
            ),

          // Time slider (appears below top bar when time is tapped)
          if (_isEngineReady && _showTimeSlider)
            Positioned(
              left: 0,
              right: 0,
              top: MediaQuery.of(context).padding.top + 52,
              child: _buildTimeSlider(context),
            ),

          // Bottom bar with buttons and search (only when star info not shown and engine is ready)
          if (_isEngineReady && !hasStarInfo && !wideLayout)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomBar(
                atmosphereEnabled: _settings.atmosphere,
                gyroscopeEnabled: _gyroscopeEnabled,
                gyroscopeAvailable: _gyroscopeAvailable,
                searchController: _searchController,
                onAtmosphereTap: _toggleAtmosphere,
                onGyroscopeTap: _toggleGyroscope,
                onSearchTap: _onSearchFieldTap,
                onSearchSubmitted: _searchAndPoint,
                onSearchChanged: _onSearchChanged,
                onHamburgerTap: _openMenu,
                onScanTap: _openScanner,
                searchSuggestions: _searchSuggestions,
                onSuggestionTap: _onSuggestionTap,
              ),
            ),

          // Star info panel overlay with toggle buttons (only when engine is ready)
          if (_isEngineReady && hasStarInfo && !wideLayout)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildStarInfoPanelWithToggles(),
            ),

          // Wide browser window: the search stays visible and the star info is
          // a card above it, both centred. Empty space beside the dock still
          // lets clicks through to the sky.
          if (_isEngineReady && wideLayout)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kDesktopDockMaxWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Search suggestions take the card's place while open
                      if (hasStarInfo && _searchSuggestions.isEmpty) ...[
                        _buildStarInfoPanelWithToggles(compact: true),
                        const SizedBox(height: 10),
                      ],
                      DesktopDockBar(
                        atmosphereEnabled: _settings.atmosphere,
                        gyroscopeEnabled: _gyroscopeEnabled,
                        gyroscopeAvailable: _gyroscopeAvailable,
                        searchController: _searchController,
                        onAtmosphereTap: _toggleAtmosphere,
                        onGyroscopeTap: _toggleGyroscope,
                        onSearchTap: _onSearchFieldTap,
                        onSearchSubmitted: _searchAndPoint,
                        onSearchChanged: _onSearchChanged,
                        onHamburgerTap: _openMenu,
                        onScanTap: _openScanner,
                        searchSuggestions: _searchSuggestions,
                        onSuggestionTap: _onSuggestionTap,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        ),
      ),
    );
  }

  Widget _buildGateWarningBanner(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, -12 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF33B4E8).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_bottom,
              color: Color(0xFF33B4E8),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n?.gateWarningMessage(_gateWarningSecondsLeft) ??
                    'Your free sky preview ends in ${_gateWarningSecondsLeft}s',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  fontFeatures: [ui.FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _onGateWarningCtaTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF33B4E8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n?.gateWarningCta ?? 'See plans',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: _dismissGateWarning,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close,
                  color: Colors.white.withValues(alpha: 0.6),
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleAtmosphere() {
    final newValue = !_settings.atmosphere;
    AnalyticsService.instance.logAtmosphereToggle(enabled: newValue);
    _onSettingChanged('atmosphere', newValue);
  }

  Future<void> _toggleGyroscope() async {
    // On web iOS, must request permission directly from user tap
    if (kIsWeb && !_gyroscopeEnabled) {
      final granted =
          await _skyViewKey.currentState?.requestMotionPermission() ?? false;
      if (!granted) {
        debugPrint('Motion permission denied');
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _gyroscopeEnabled = !_gyroscopeEnabled;
      AnalyticsService.instance.logGyroscopeToggle(enabled: _gyroscopeEnabled);
    });
  }

  void _onSearchFieldTap() {
    AnalyticsService.instance.logSearchFocused();
    _showSearchHistory();
  }

  void _openMenu() {
    AnalyticsService.instance.logMenuOpened();
    _showSettingsBottomSheet();
  }

  /// The star info for the selected star. On phones it is a full-width sheet
  /// with the atmosphere and movement toggles above it; [compact] gives the
  /// card used in the wide dock, where those toggles live in the dock bar.
  Widget _buildStarInfoPanelWithToggles({bool compact = false}) {
    final maxHeight =
        MediaQuery.of(context).size.height * (compact ? 0.62 : 0.4);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toggle buttons row (atmosphere & movement)
        if (!compact)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.0),
                  Colors.black.withValues(alpha: 0.5),
                ],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: MainButtonsRow(
              atmosphereEnabled: _settings.atmosphere,
              gyroscopeEnabled: _gyroscopeEnabled,
              gyroscopeAvailable: _gyroscopeAvailable,
              onAtmosphereTap: _toggleAtmosphere,
              onGyroscopeTap: _toggleGyroscope,
            ),
          ),
        // Star info panel
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: StarInfoBottomSheet(
            key: ValueKey(_selectedStarInfo!.shortName),
            compact: compact,
            starInfo: _selectedStarInfo!,
            registryFuture: _registryFuture,
            onClose: _closeStarInfo,
            onPointAt: () {
              AnalyticsService.instance.logStarPointAt(starName: _selectedStarInfo!.shortName);
              final query = _selectedStarInfo!.searchQuery;
              if (query.isNotEmpty) {
                // Disable gyroscope and point directly to the star
                if (_gyroscopeEnabled) {
                  setState(() {
                    _gyroscopeEnabled = false;
                  });
                  _skyViewKey.currentState?.webView?.setGyroscopeEnabled(false);
                }
                _pointToStar(query);
              }
            },
            onNameStar: () async {
              final languageCode = ShopLinkService.currentLanguageCode();

              String? hipNumber;
              final modelData = _selectedStarInfo?.modelData;

              if (modelData != null && modelData.identifier.isNotEmpty) {
                final hipMatch = RegExp(r'HIP\s*(\d+)', caseSensitive: false).firstMatch(modelData.identifier);
                if (hipMatch != null) {
                  hipNumber = hipMatch.group(1);
                }
              }

              if (hipNumber == null && _selectedObjectInfo != null) {
                for (final name in _selectedObjectInfo!.names) {
                  final hipMatch = RegExp(r'HIP\s*(\d+)', caseSensitive: false).firstMatch(name);
                  if (hipMatch != null) {
                    hipNumber = hipMatch.group(1);
                    break;
                  }
                }
              }

              if (hipNumber == null && _selectedObjectInfo != null) {
                final hipMatch = RegExp(r'HIP\s*(\d+)', caseSensitive: false).firstMatch(_selectedObjectInfo!.name);
                if (hipMatch != null) {
                  hipNumber = hipMatch.group(1);
                }
              }

              final uri = ShopLinkService.nameStarUri(
                languageCode: languageCode,
                placement: ShopLinkPlacement.starSheet,
                hipNumber: hipNumber,
                analyticsId: await ShopLinkService.analyticsId(),
              );
              AnalyticsService.instance.logNameStarClicked(
                placement: ShopLinkPlacement.starSheet,
                languageCode: languageCode,
                destination: uri,
                hipNumber: hipNumber,
              );

              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (e) {
                debugPrint('onNameStar: Failed to launch URL: $e');
              }

              _closeStarInfo();
            },
            onViewIn3D: (effectiveName) {
              AnalyticsService.instance.logStarView3D(starName: effectiveName);
              final starInfo = _selectedStarInfo!;
              final selectionInfo = _selectedObjectInfo;
              // The panel comes back after the 3D view, so the star has to
              // stay selected for the arrow and the 24h path to still work.
              _closeStarInfo(keepWebSelection: true);

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => StarViewerScreen(
                    starName: effectiveName,
                    spectralType: starInfo.modelData?.spectralType,
                    vMagnitude: starInfo.modelData?.vMagnitude,
                    bMagnitude: starInfo.modelData?.bMagnitude,
                    isDoubleOrMultiple: starInfo.modelData?.isDoubleOrMultiple ?? false,
                    distanceLightYears: starInfo.modelData?.distanceLightYears,
                  ),
                ),
              ).then((_) {
                if (selectionInfo != null) {
                  setState(() {
                    _selectedStarInfo = starInfo;
                    _registryFuture = _fetchRegistryInfo(selectionInfo);
                    _selectedObjectInfo = selectionInfo;
                  });
                }
              });
            },
            starTrackEnabled: _starTrackEnabled,
            onToggleStarTrack: (enabled) {
              AnalyticsService.instance.logStarPathToggle(
                starName: _selectedStarInfo!.shortName,
                enabled: enabled,
              );
              setState(() {
                _starTrackEnabled = enabled;
              });
              _setStarTrackVisible(enabled);
            },
          ),
        ),
      ],
    );
  }

  /// Closes the star panel. [keepWebSelection] leaves the star selected in
  /// the web engine, for when the panel is about to be shown again.
  void _closeStarInfo({bool keepWebSelection = false}) {
    setState(() {
      _selectedStarInfo = null;
      _registryFuture = null;
      _selectedObjectInfo = null;
      _starTrackEnabled = false;
    });
    // Clear custom label, stop guidance, and disable star tracking
    _clearCustomLabel();
    _skyViewKey.currentState?.webView?.stopGuidance();
    if (!keepWebSelection) {
      _webEngine?.stopGuidance();
    }
    _setStarTrackVisible(false);
  }

  /// The engine's JS bridge on web, where there is no WebView
  /// ([SkyView.webView] is always null there). Null on mobile.
  dynamic get _webEngine => kIsWeb ? _skyViewKey.currentState?.engine : null;

  void _setCustomLabel(String label) {
    _skyViewKey.currentState?.webView?.setCustomLabel(label);
    _webEngine?.setCustomLabel(label);
  }

  void _clearCustomLabel() {
    _skyViewKey.currentState?.webView?.clearCustomLabel();
    _webEngine?.clearCustomLabel();
  }

  void _setStarTrackVisible(bool visible) {
    _skyViewKey.currentState?.webView?.setStarTrackVisible(visible);
    _webEngine?.setStarTrackVisible(visible);
  }

  /// Point the camera directly at a star (no gyroscope guidance).
  void _pointToStar(String searchId) {
    _skyViewKey.currentState?.webView?.pointAt(searchId);
    if (kIsWeb) {
      final engine = _skyViewKey.currentState?.engine;
      if (engine != null) {
        (engine as dynamic).pointAtByName(searchId);
      }
    } else {
      _skyViewKey.currentState?.engine?.search(searchId).then((obj) {
        if (obj != null) {
          _skyViewKey.currentState?.engine?.pointAt(obj);
        }
      });
    }
  }

  /// Helper to point at or select a star based on gyroscope mode.
  void _pointAtOrSelect(String searchId) {
    // If this is a registration the app has just looked up, give the sky
    // view that answer. Otherwise it would look the number up again on its
    // own, and when that second request failed the info sheet showed one
    // star while the view stayed on another.
    final registryAnswer = StarRegistryService.lastAnswerFor(searchId);
    if (registryAnswer != null) {
      _skyViewKey.currentState?.webView
          ?.primeRegistryResult(searchId, registryAnswer);
      _webEngine?.primeRegistryResult(searchId, registryAnswer);
    }
    if (_gyroscopeEnabled) {
      // Gyroscope mode: start guidance (finds object, notifies Flutter, shows arrow)
      _skyViewKey.currentState?.webView?.setGyroscopeEnabled(true);
      _skyViewKey.currentState?.webView?.startGuidance(searchId);
      // On web, select through the JS API so the engine draws the arrow
      _webEngine?.setGyroscopeEnabled(true);
      _webEngine?.startGuidance(searchId);
    } else {
      // Normal mode: animate camera to the star
      _skyViewKey.currentState?.webView?.pointAt(searchId);
      // On web, use pointAtByName which calls JS API with registry lookup
      if (kIsWeb) {
        final engine = _skyViewKey.currentState?.engine;
        if (engine != null) {
          (engine as dynamic).pointAtByName(searchId);
        }
      } else {
        _skyViewKey.currentState?.engine?.search(searchId).then((obj) {
          if (obj != null) {
            _skyViewKey.currentState?.engine?.pointAt(obj);
          }
        });
      }
    }
  }

  void _showTimeLocationSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TimeLocationBottomSheet(
        observer: _observer,
        onLocationChanged: _onLocationChanged,
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    // Use location name if available, otherwise show coordinates
    final locationText = (_locationName != null && _locationName!.isNotEmpty)
        ? _locationName!
        : _formatCoordinates();

    // Convert UTC to local for display
    final currentTime = _currentTime.toLocal();
    final timeText = '${currentTime.hour.toString().padLeft(2, '0')}:${currentTime.minute.toString().padLeft(2, '0')}';

    // No Listener wrapper needed - event blocking is handled at HomeScreen level
    // via _isPositionOnUI() check before forwarding to SkyView.
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Location bar (left)
            GestureDetector(
              onTap: _showTimeLocationSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.4,
                      ),
                      child: Text(
                        locationText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            // Time bar (right)
            GestureDetector(
              onTap: () {
                setState(() {
                  _showTimeSlider = !_showTimeSlider;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _showTimeSlider ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlider(BuildContext context) {
    // Get time from the engine (UTC) and convert to local for display
    final engineTimeUtc = _currentTime;
    final engineTimeLocal = engineTimeUtc.toLocal();

    // Initialize slider date if not set (use local date)
    _sliderDate ??= DateTime(engineTimeLocal.year, engineTimeLocal.month, engineTimeLocal.day);

    // Use stable date for display
    final displayDateTime = _sliderDate!;

    // Slider value: minutes since midnight in local time (0 = 00:00, 1439 = 23:59)
    final sliderValue = (engineTimeLocal.hour * 60 + engineTimeLocal.minute).clamp(0, 1439);

    // Display time in local timezone
    final timeStr = '${engineTimeLocal.hour.toString().padLeft(2, '0')}:${engineTimeLocal.minute.toString().padLeft(2, '0')}';

    // Sun times for gradient (based on observer location)
    final sunTimes = SunTimes(
      latitude: Observer.rad2deg(_observer.latitude),
      longitude: Observer.rad2deg(_observer.longitude),
      date: displayDateTime,
    );

    // Format date
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dateStr = '${weekdays[displayDateTime.weekday - 1]}, ${displayDateTime.day} ${months[displayDateTime.month - 1]} ${displayDateTime.year}';

    // Wrap in GestureDetector to absorb taps and prevent closing when interacting with the slider
    return GestureDetector(
      onTap: () {}, // Absorb taps to prevent the parent GestureDetector from closing the slider
      child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Date selector row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Previous day button
              IconButton(
                onPressed: () => _changeSliderDate(-1),
                icon: const Icon(Icons.chevron_left, color: Colors.white70),
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                visualDensity: VisualDensity.compact,
              ),
              // Date display
              Text(
                dateStr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              // Next day button
              IconButton(
                onPressed: () => _changeSliderDate(1),
                icon: const Icon(Icons.chevron_right, color: Colors.white70),
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Time labels (midnight-to-midnight: 00:00 - noon - 24:00)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '00:00',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11,
                ),
              ),
              Text(
                timeStr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '24:00',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Midnight-to-midnight time slider (0 = 00:00, 720 = 12:00, 1439 = 23:59)
          TimeSlider(
            value: sliderValue,
            sunTimes: sunTimes,
            onChanged: (value) {
              // Create new local DateTime with the slider value
              final localDateTime = DateTime(
                displayDateTime.year,
                displayDateTime.month,
                displayDateTime.day,
                value ~/ 60,  // hours (local)
                value % 60,   // minutes
              );
              // Convert to UTC for the engine
              final newMjd = Observer.dateTimeToMjd(localDateTime.toUtc());
              _onTimeChanged(newMjd);
            },
            onChangeStart: (_) {
              // Pause time while dragging to prevent fighting
              _setTimeSpeed(0.0);
            },
            onChangeEnd: (_) {
              AnalyticsService.instance.logTimeChanged();
              // Resume time if it wasn't paused before, or keep it paused
              if (!_isTimePaused) {
                _setTimeSpeed(1.0);
              }
            },
          ),
          const SizedBox(height: 4),
          // Sunrise/sunset times and Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Sunrise time
              if (sunTimes.sunrise != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wb_sunny_outlined,
                      size: 12,
                      color: Colors.orange.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${sunTimes.sunrise!.hour.toString().padLeft(2, '0')}:${sunTimes.sunrise!.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10,
                      ),
                    ),
                  ],
                )
              else
                const SizedBox(width: 50),

              // Time Controls (Center)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Real Time Button
                  IconButton(
                    onPressed: () {
                      AnalyticsService.instance.logTimeReset();
                      final now = DateTime.now();
                      // Convert local to UTC for the engine
                      final nowMjd = Observer.dateTimeToMjd(now.toUtc());
                      _onTimeChanged(nowMjd);
                      setState(() {
                        // Keep slider date in local time
                        _sliderDate = DateTime(now.year, now.month, now.day);
                        _isTimePaused = false;
                      });
                      _setTimeSpeed(1.0);
                    },
                    icon: const Icon(Icons.history, color: Colors.white70),
                    tooltip: 'Back to real time',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  const SizedBox(width: 8),
                  // Play/Pause Button
                  IconButton(
                    onPressed: () {
                      final newPausedState = !_isTimePaused;
                      AnalyticsService.instance
                          .logTimeAnimationToggle(playing: !newPausedState);
                      setState(() {
                        _isTimePaused = newPausedState;
                      });
                      _setTimeSpeed(newPausedState ? 0.0 : 1.0);
                    },
                    icon: Icon(
                      _isTimePaused ? Icons.play_arrow : Icons.pause,
                      color: Colors.white,
                    ),
                    tooltip: _isTimePaused ? 'Resume time' : 'Pause time',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),

              // Sunset time
              if (sunTimes.sunset != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${sunTimes.sunset!.hour.toString().padLeft(2, '0')}:${sunTimes.sunset!.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.nights_stay_outlined,
                      size: 12,
                      color: Colors.blue.withValues(alpha: 0.8),
                    ),
                  ],
                )
              else
                const SizedBox(width: 50),
            ],
          ),
        ],
      ),
      ),
    );
  }

  void _changeSliderDate(int days) {
    final currentDate = _sliderDate ?? DateTime.now();
    // Get engine time (UTC) and convert to local
    final engineTimeLocal = _currentTime.toLocal();

    // Update the slider date (local)
    final newDate = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day + days,
    );

    setState(() {
      _sliderDate = newDate;
    });

    // Create new local time with new date but same local hour/minute
    final newLocalDateTime = DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      engineTimeLocal.hour,
      engineTimeLocal.minute,
    );

    // Convert to UTC for the engine
    final newMjd = Observer.dateTimeToMjd(newLocalDateTime.toUtc());
    _onTimeChanged(newMjd);
    AnalyticsService.instance.logDateChanged();
  }

  String _formatCoordinates() {
    final latDeg = Observer.rad2deg(_observer.latitude);
    final lonDeg = Observer.rad2deg(_observer.longitude);
    final latStr = '${latDeg.abs().toStringAsFixed(1)}°${latDeg >= 0 ? 'N' : 'S'}';
    final lonStr = '${lonDeg.abs().toStringAsFixed(1)}°${lonDeg >= 0 ? 'E' : 'W'}';
    return '$latStr $lonStr';
  }

  void _onEngineReady(bool ready) {
    if (!ready) return;

    // Partner embeds deep-link a star with /?rn=<registration number>. Route it
    // through the same path as the search box instead of pointing the engine
    // from JS, so the star is genuinely selected — registry lookup, selection
    // marker, custom label and the star info panel all follow from here.
    if (kIsWeb) {
      final rn = Uri.base.queryParameters['rn']?.trim();
      if (rn != null && rn.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) _searchRegistrationNumber(rn);
        });
      }
    }

    // Update engine ready state
    setState(() {
      _isEngineReady = true;
    });

    // Start engagement tracking now that engine is ready
    EngagementTrackingService.instance.startTracking();
    SkyTimeTrackingService.instance.start();
    if (!_skyReadyLogged) {
      _skyReadyLogged = true;
      AnalyticsService.instance.logSkyReady(
        loadMs: DateTime.now().difference(_homeOpenedAt).inMilliseconds,
      );
    }

    // Start timer to keep time display in sync with engine
    _startTimeUpdateTimer();

    // Set the correct current time (the engine may initialize with local time as UTC)
    _setCurrentTimeToEngine();

    // Apply saved location to the engine
    _applySavedLocation();

    // Apply all current settings to the engine when it's ready
    final settingsMap = _settings.toMap();
    for (final entry in settingsMap.entries) {
      if (entry.key != 'nightMode') {
        // nightMode is handled via ColorFilter, not the engine
        _skyViewKey.currentState?.webView?.setSetting(entry.key, entry.value);
        _skyViewKey.currentState?.engine?.setSetting(entry.key, entry.value);
      }
    }

    // Load all saved star custom labels as persistent labels
    _loadPersistentLabels();

    // Check if there's a star found during onboarding to show
    _checkOnboardingFoundStar();

    // Pick up registry renames/removals made since the stars were saved
    unawaited(_refreshRegisteredStars());
  }

  /// Re-check saved registered stars against the registry, update their sky
  /// labels and warn about stars that were removed from the registry.
  Future<void> _refreshRegisteredStars() async {
    final result = await RegistrySyncService.instance.refreshSavedStars();
    if (!mounted || !result.hasChanges) return;

    for (final star in [...result.renamed, ...result.reinstated]) {
      _setPersistentLabel(star);
    }
    for (final star in result.newlyRemoved) {
      _removePersistentLabel(star);
    }
    if (result.newlyRemoved.isNotEmpty) {
      _showRemovedFromRegistryWarning(result.newlyRemoved);
    }
  }

  /// Engine label key for a saved star - HIP when available (engine looks up by HIP)
  String? _persistentLabelIdFor(SavedStar star) {
    final hipRe = RegExp(r'^HIP\s*(\d+)', caseSensitive: false);
    final hipMatch = hipRe.firstMatch(star.id) ??
        (star.scientificName != null
            ? hipRe.firstMatch(star.scientificName!)
            : null);
    if (hipMatch != null) return 'HIP ${hipMatch.group(1)}';
    return star.scientificName;
  }

  void _setPersistentLabel(SavedStar star) {
    final labelId = _persistentLabelIdFor(star);
    if (labelId == null || star.displayName == star.scientificName) return;
    _addStarLabel(labelId, star);
  }

  /// Label a saved star in the sky under [labelId]. When a binary pair with
  /// two names has a known companion position, each star gets its own name;
  /// otherwise the star carries its one label, which for a pair is the
  /// combined name the registry sent ("Anna & Ben").
  void _addStarLabel(String labelId, SavedStar star) {
    final webView = _skyViewKey.currentState?.webView;
    final webEngine = _webEngine;
    webView?.addPersistentLabel(labelId, star.displayName);
    webEngine?.addPersistentLabel(labelId, star.displayName);

    if (star.hasSecondStarPosition) {
      final nameA = star.firstStarName!;
      webView?.setPairLabel(labelId, nameA, star.secondName!, star.secondRa!,
          star.secondDec!, star.secondSeparation!, star.displayName);
      webEngine?.setPairLabel(labelId, nameA, star.secondName!,
          star.secondRa!, star.secondDec!, star.secondSeparation!,
          star.displayName);
    } else {
      webView?.removePairLabel(labelId);
      webEngine?.removePairLabel(labelId);
    }
  }

  void _removePersistentLabel(SavedStar star) {
    final labelId = _persistentLabelIdFor(star);
    if (labelId == null) return;
    _skyViewKey.currentState?.webView?.removePairLabel(labelId);
    _skyViewKey.currentState?.webView?.removePersistentLabel(labelId);
    _webEngine?.removePairLabel(labelId);
    _webEngine?.removePersistentLabel(labelId);
  }

  /// Warn that saved stars are no longer in the registry
  void _showRemovedFromRegistryWarning(List<SavedStar> stars) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        icon: const Icon(Icons.report_problem_outlined,
            color: Colors.orangeAccent, size: 36),
        title: Text(
          l10n.starRemovedFromRegistryTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final star in stars) ...[
              Text(
                l10n.starRemovedFromRegistryMessage(star.displayName),
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              if (star.removalReason != null && star.removalReason!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.starRemovalReason(star.removalReason!),
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 12),
            ],
            Text(
              l10n.starRemovedFromRegistryHint,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.ok, style: const TextStyle(color: Colors.amber)),
          ),
        ],
      ),
    );
  }

  /// Flag a saved star as removed after a lookup by its registration number
  /// came back empty, and warn the first time it happens.
  Future<void> _handleSavedStarRemoved(SavedStar saved, StarInfo result) async {
    final flagged = await SavedStarsService.instance
        .markRemovedFromRegistry(saved.id, reason: result.removalReason);
    if (!flagged || !mounted) return;
    _removePersistentLabel(saved);
    final updated = SavedStarsService.instance.findById(saved.id) ?? saved;
    _showRemovedFromRegistryWarning([updated]);
  }

  /// Set the correct current time to the engine
  /// The engine may initialize with local time stored as UTC, so we correct it here
  void _setCurrentTimeToEngine() {
    final now = DateTime.now();
    // For WebView: calculate MJD from UTC time
    final nowUtcMjd = Observer.dateTimeToMjd(now.toUtc());
    _skyViewKey.currentState?.webView?.setTime(nowUtcMjd);
    // For web engine: setTime internally converts to UTC
    _skyViewKey.currentState?.engine?.setTime(now);
  }

  Future<void> _applySavedLocation() async {
    final location = await OnboardingService.getUserLocation();
    if (location.latitude != null && location.longitude != null) {
      _skyViewKey.currentState?.webView?.setLocation(
        location.latitude!,
        location.longitude!,
      );
      _skyViewKey.currentState?.engine?.setLocation(
        latitude: Observer.deg2rad(location.latitude!),
        longitude: Observer.deg2rad(location.longitude!),
      );
    }
  }

  /// Check if a star was found during onboarding, or opened by a link before
  /// the sky view could show it, and show it
  Future<void> _checkOnboardingFoundStar() async {
    final foundStar = await OnboardingService.getFoundStar();
    final registrationNumber =
        foundStar.registrationNumber ?? StarLinkService.instance.take();
    if (registrationNumber != null) {
      // Clear the saved star so we don't show it again next time
      await OnboardingService.clearFoundStar();

      // Wait for gyroscope state to be determined (up to 2 seconds)
      // This ensures _gyroscopeEnabled is correctly set before _pointAtOrSelect
      int waitMs = 0;
      while (!_gyroscopeAvailable && waitMs < 2000 && mounted) {
        await Future.delayed(const Duration(milliseconds: 100));
        waitMs += 100;
      }

      // Additional small delay to ensure everything is ready
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        _searchRegistrationNumber(registrationNumber);
      }
    }
  }

  /// Load all saved stars with custom names as persistent labels
  void _loadPersistentLabels() {
    for (final star in SavedStarsService.instance.savedStars) {
      // Removed stars no longer carry their registered name in the sky
      if (star.removedFromRegistry) continue;
      _setPersistentLabel(star);
    }
  }

  void _showSettingsBottomSheet() {
    // Disable WebView touch handling while modal is open
    _skyViewKey.currentState?.webView?.setTouchEnabled(false);
    _subMenuOpening = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SettingsBottomSheet(
        settings: _settings,
        onSettingChanged: (key, value) {
          _onSettingChanged(key, value);
          // Force rebuild of the bottom sheet to reflect changes
          (context as Element).markNeedsBuild();
        },
        observer: _observer,
        onLocationChanged: _onLocationChanged,
        currentTime: _currentTime, // Pass engine time for visibility calculations
        onSubMenuOpening: () {
          // Sub-menu is about to open, keep touch disabled
          _subMenuOpening = true;
        },
        onSubMenuClosed: () {
          // Sub-menu closed, re-enable touch
          _skyViewKey.currentState?.webView?.setTouchEnabled(true);
        },
        onSelectStar: (star) {
          _pointAtOrSelect(star.searchQuery);
          // Create SelectedObjectInfo to use the same flow as clicking on a star
          // This ensures the registry API is called and coordinates are fetched
          final names = <String>[star.id];
          if (star.scientificName != null && star.scientificName != star.id) {
            names.add(star.scientificName!);
          }
          final selectionInfo = SelectedObjectInfo(
            name: star.scientificName ?? star.id,
            displayName: star.displayName,
            names: names,
            type: 'Star',
            magnitude: star.magnitude,
            ra: star.ra,
            dec: star.dec,
          );
          // Use the same flow as _onObjectSelected to get registry info
          _onObjectSelected(selectionInfo);
        },
      ),
    ).whenComplete(() {
      // Only re-enable touch if no sub-menu is opening
      if (!_subMenuOpening) {
        _skyViewKey.currentState?.webView?.setTouchEnabled(true);
      }
    });
  }

  void _onLocationChanged(double latitude, double longitude, {String? locationName}) {
    // Track location change
    AnalyticsService.instance.logLocationChange();

    final hasLocationName = locationName != null && locationName.isNotEmpty;

    setState(() {
      _locationName = hasLocationName ? locationName : null;
      _observer = Observer(
        latitude: Observer.deg2rad(latitude),
        longitude: Observer.deg2rad(longitude),
        altitude: _observer.altitude,
        utc: _observer.utc,
        azimuth: _observer.azimuth,
        elevation: _observer.elevation,
        fov: _observer.fov,
      );
    });

    // If no location name provided, reverse geocode to get it
    if (!hasLocationName) {
      _reverseGeocodeCurrentLocation();
    }

    // Apply to engine (web)
    _skyViewKey.currentState?.engine?.setLocation(
      longitude: Observer.deg2rad(longitude),
      latitude: Observer.deg2rad(latitude),
      altitude: _observer.altitude,
    );

    // Apply to WebView (mobile)
    _skyViewKey.currentState?.webView?.setLocation(latitude, longitude);

    // Save location for next app launch
    OnboardingService.saveUserLocation(latitude, longitude);
  }

  void _onTimeChanged(double mjd) {
    final dateTimeUtc = Observer.mjdToDateTime(mjd);
    // Convert to local for slider date
    final dateTimeLocal = dateTimeUtc.toLocal();

    setState(() {
      _observer = Observer(
        latitude: _observer.latitude,
        longitude: _observer.longitude,
        altitude: _observer.altitude,
        utc: mjd,
        azimuth: _observer.azimuth,
        elevation: _observer.elevation,
        fov: _observer.fov,
      );
      // Also update slider date to reflect the new date (in local time)
      _sliderDate = DateTime(dateTimeLocal.year, dateTimeLocal.month, dateTimeLocal.day);
    });

    // Apply to WebView (mobile)
    _skyViewKey.currentState?.webView?.setTime(mjd);

    // Apply to engine (web) - pass UTC DateTime
    _skyViewKey.currentState?.engine?.setTime(dateTimeUtc);
  }

  void _setTimeSpeed(double speed) {
    final skyView = _skyViewKey.currentState;
    // Web engine (web builds)
    skyView?.engine?.setTimeSpeed(speed);
    // WebView JS engine (mobile builds)
    skyView?.webView?.setTimeSpeed(speed);
  }

  void _onSettingChanged(String key, bool value) {
    // Update local settings state
    setState(() {
      switch (key) {
        case 'constellationsLines':
          _settings.constellationsLines = value;
          break;
        case 'constellationsLabels':
          _settings.constellationsLabels = value;
          break;
        case 'constellationsArt':
          _settings.constellationsArt = value;
          break;
        case 'atmosphere':
          _settings.atmosphere = value;
          break;
        case 'landscape':
          _settings.landscape = value;
          break;
        case 'landscapeFog':
          _settings.landscapeFog = value;
          break;
        case 'milkyWay':
          _settings.milkyWay = value;
          break;
        case 'dss':
          _settings.dss = value;
          break;
        case 'stars':
          _settings.stars = value;
          break;
        case 'planets':
          _settings.planets = value;
          break;
        case 'dsos':
          _settings.dsos = value;
          break;
        case 'satellites':
          _settings.satellites = value;
          break;
        case 'gridAzimuthal':
          _settings.gridAzimuthal = value;
          break;
        case 'gridEquatorial':
          _settings.gridEquatorial = value;
          break;
        case 'gridEquatorialJ2000':
          _settings.gridEquatorialJ2000 = value;
          break;
        case 'lineMeridian':
          _settings.lineMeridian = value;
          break;
        case 'lineEcliptic':
          _settings.lineEcliptic = value;
          break;
        case 'nightMode':
          _settings.nightMode = value;
          break;
      }
    });

    // Apply to engine (if nightMode, it's handled via the ColorFilter)
    if (key != 'nightMode') {
      // Try web engine first (for Flutter web)
      _skyViewKey.currentState?.engine?.setSetting(key, value);
      // Also try WebView (for iOS/Android)
      _skyViewKey.currentState?.webView?.setSetting(key, value);
    }
  }

  void _showSearchHistory() {
    // Show search history when search field is tapped (and empty)
    if (_searchController.text.isEmpty) {
      final history = SearchHistoryService.instance.history;
      final recentSearchText = AppLocalizations.of(context)?.recentSearch ?? 'Recent search';
      setState(() {
        _searchSuggestions = history
            .map((entry) => SearchSuggestion(
                  title: entry.query,
                  icon: Icons.history,
                  iconColor: Colors.white54,
                  value: entry.query,
                  subtitle: recentSearchText,
                ))
            .toList();
      });
    }
  }

  void _onSearchChanged(String value) {
    // Hide history when user starts typing
    if (value.isNotEmpty && _searchSuggestions.isNotEmpty) {
      setState(() {
        _searchSuggestions = [];
      });
    } else if (value.isEmpty) {
      // Show history again when text is cleared
      _showSearchHistory();
    }
  }

  void _onSuggestionTap(SearchSuggestion suggestion) {
    // Track suggestion selection
    AnalyticsService.instance.logSearchSuggestionSelected(suggestion: suggestion.value);
    // Execute the search from history
    setState(() {
      _searchSuggestions = [];
    });
    _searchAndPoint(suggestion.value);
  }

  /// Opens the certificate scanner and searches for the detected registration number
  Future<void> _openScanner() async {
    // Track scanner opened
    AnalyticsService.instance.logScannerOpened();

    // CertificateScannerScreen is conditionally exported - uses native camera on mobile, web scanner on web
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => const CertificateScannerScreen(),
      ),
    );

    // If a registration number was detected and returned, search for it
    if (result != null && result.isNotEmpty && mounted) {
      _searchAndPoint(result);
    }
  }

  void _searchAndPoint(String query) async {
    if (query.trim().isEmpty) return;

    final trimmedQuery = query.trim();

    // Track star search
    AnalyticsService.instance.logStarSearch(query: trimmedQuery);

    // Save to search history
    SearchHistoryService.instance.addSearch(trimmedQuery);

    // Hide suggestions
    setState(() {
      _searchSuggestions = [];
    });

    // Clear the search field and hide keyboard first
    _searchController.clear();
    if (mounted) {
      FocusScope.of(context).unfocus();
    }

    // Check if it's a registration number
    if (StarRegistryService.isRegistrationNumber(trimmedQuery)) {
      await _searchRegistrationNumber(trimmedQuery);
      return;
    }

    // Clear selection custom label - persistent labels handle saved star names
    _clearCustomLabel();

    _pointAtOrSelect(trimmedQuery);
  }

  Future<void> _searchRegistrationNumber(String registrationNumber) async {
    // Show loading indicator
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: Colors.amber),
      ),
    );

    try {
      final starInfo = await StarRegistryService.searchByRegistrationNumber(registrationNumber);

      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }

      if (starInfo != null && starInfo.found && mounted) {
        // Use searchQuery which returns registration number for registered stars
        final query = starInfo.searchQuery;
        final modelData = starInfo.modelData;
        if (query.isNotEmpty) {
          _pointAtOrSelect(query);

          // Show registered name as custom label if available and auto-save
          if (starInfo.isRegistered && starInfo.registryInfo != null && modelData != null) {
            // "Anna & Ben" for a binary pair with two names
            final registeredName = starInfo.registryInfo!.displayName;
            // Set temporary selection label (will be cleared when panel closes)
            _setCustomLabel(registeredName);

            // Auto-save the star with its registered name for persistence
            final savedStar = SavedStar(
              id: modelData.identifier,
              displayName: registeredName,
              scientificName: modelData.identifier,
              registrationNumber: registrationNumber,
              ra: modelData.rightAscension,
              dec: modelData.declination,
              magnitude: modelData.vMagnitude,
              firstName: starInfo.registryInfo!.nameA,
              secondName: starInfo.registryInfo!.nameB,
              secondRa: starInfo.secondStar?.rightAscension,
              secondDec: starInfo.secondStar?.declination,
              secondSeparation: starInfo.secondStar?.separation,
            );
            SavedStarsService.instance.saveStar(savedStar);

            // Also add as persistent label so it shows without selection
            // Use HIP identifier if available, as engine looks up by HIP
            final labelId = starInfo.hipIdentifier ?? modelData.identifier;
            debugPrint('Adding persistent label with ID: $labelId for $registeredName');
            _addStarLabel(labelId, savedStar);
          }
        }

        // Show star info panel
        _showStarInfo(starInfo);
      } else if (mounted) {
        final saved = starInfo != null
            ? SavedStarsService.instance.findByRegistrationNumber(registrationNumber)
            : null;
        if (saved != null) {
          // One of the user's saved stars was removed from the registry
          await _handleSavedStarRemoved(saved, starInfo!);
          return;
        }
        // Show not found message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration number "$registrationNumber" not found'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error searching: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  void _showStarInfo(StarInfo starInfo) {
    debugPrint('HomeScreen: _showStarInfo called for: ${starInfo.shortName}');

    setState(() {
      _selectedStarInfo = starInfo;
      _registryFuture = null;
      _selectedObjectInfo = null;
    });
  }

  void _onObjectSelected(SelectedObjectInfo info) {
    debugPrint('HomeScreen: _onObjectSelected called with name: ${info.name}, type: ${info.type}');
    debugPrint('HomeScreen: HIP: ${info.hip}, GAIA: ${info.gaia}');
    debugPrint('HomeScreen: hasFullRegistryInfo: ${info.hasFullRegistryInfo}');

    // Always clear the selection custom label - persistent labels handle saved star names
    _clearCustomLabel();

    // Only show info sheet if we have meaningful data about the star
    if (info.name.isEmpty || info.name == 'Unknown') {
      debugPrint('HomeScreen: skipping - name is empty or Unknown');
      return;
    }

    // Track star selection
    AnalyticsService.instance.logStarSelect(starName: info.displayName);

    // If we already have full registry info from skySource (from registration number lookup),
    // use it directly instead of making another API call
    if (info.hasFullRegistryInfo && info.skySource != null) {
      debugPrint('HomeScreen: Using skySource data directly, skipping API lookup');
      final starInfo = StarInfo.fromApiResponse(info.skySource!);
      _showStarInfo(starInfo);
      return;
    }

    // Create basic star info immediately from selection data
    final basicStarInfo = StarInfo.fromBasicData(
      name: info.displayName,
      ra: info.ra,
      dec: info.dec,
      magnitude: info.magnitude,
      names: info.names,
      hip: info.hip, // Direct HIP from engine (most reliable)
      model: info.model,
      types: info.types,
      distanceAu: info.distance,
      illumination: info.phase,
    );

    // Planets and other non-star objects aren't in the star registry, so
    // show what the engine knows about them right away
    if (!basicStarInfo.isStar) {
      _showStarInfo(basicStarInfo);
      return;
    }

    // Create a future for the registry lookup (runs in background)
    final registryFuture = _fetchRegistryInfo(info);

    // Show the sheet immediately with basic info, registry data will load async
    _showStarInfoWithRegistry(basicStarInfo, registryFuture, info);
  }

  /// Fetch registry info trying multiple identifiers
  Future<StarInfo?> _fetchRegistryInfo(SelectedObjectInfo info) async {
    // Helper to normalize identifiers for comparison
    String normalize(String s) => s.toLowerCase().replaceAll(' ', '');

    // Helper to extract HIP number from string like "HIP90156" or "HIP 90156"
    int? extractHip(String s) {
      final match = RegExp(r'HIP\s*(\d+)', caseSensitive: false).firstMatch(s);
      return match != null ? int.tryParse(match.group(1)!) : null;
    }

    // 1. Check if we have a saved registration number for this star
    final savedStars = SavedStarsService.instance.savedStars;
    for (final saved in savedStars) {
      if (saved.registrationNumber == null || saved.registrationNumber!.isEmpty) continue;

      final savedIdNorm = normalize(saved.id);
      final savedScientificNorm = normalize(saved.scientificName ?? '');
      final infoNameNorm = normalize(info.name);

      // Check by HIP number if available (most reliable)
      final savedHip = extractHip(saved.id) ?? extractHip(saved.scientificName ?? '');
      final hipMatches = info.hip != null && savedHip != null && info.hip == savedHip;

      final nameMatches = savedIdNorm == infoNameNorm ||
          savedScientificNorm == infoNameNorm ||
          info.names.any((n) => normalize(n) == savedIdNorm || normalize(n) == savedScientificNorm);

      if (hipMatches || nameMatches) {
        final result = await StarRegistryService.searchByRegistrationNumber(saved.registrationNumber!);
        if (result != null && result.found) {
          _handleRegisteredStar(result);
          return result;
        }
        if (result != null && !result.found) {
          // Registration no longer valid - flag it, then fall through to a
          // plain catalog lookup so the sheet still shows the star's data
          await _handleSavedStarRemoved(saved, result);
          break;
        }
      }
    }

    // 2. Build ordered list of identifiers to try: HIP first, then HD, then others
    final validIdentifiers = info.names.isNotEmpty ? info.names : [info.name];
    final identifiersToTry = <String>[];

    // Direct HIP from engine has highest priority
    if (info.hip != null) {
      identifiersToTry.add('HIP ${info.hip}');
    }

    // Add HIP and HD from names first, then everything else
    for (final name in validIdentifiers) {
      if (name.startsWith('HIP ') || name.startsWith('HD ')) {
        if (!identifiersToTry.contains(name)) identifiersToTry.add(name);
      }
    }
    for (final name in validIdentifiers) {
      if (!identifiersToTry.contains(name)) identifiersToTry.add(name);
    }

    // 3. Try each identifier until we find a match
    for (final identifier in identifiersToTry) {
      final result = await StarRegistryService.searchByName(identifier, validIdentifiers: validIdentifiers);
      if (result != null && result.found) {
        if (result.isRegistered) {
          _handleRegisteredStar(result);
        }
        return result;
      }
    }

    return null;
  }

  /// Handle a registered star - set label and save
  void _handleRegisteredStar(StarInfo registryInfo) {
    if (registryInfo.registryInfo == null) return;

    // "Anna & Ben" for a binary pair with two names
    final registeredName = registryInfo.registryInfo!.displayName;
    _setCustomLabel(registeredName);

    final modelData = registryInfo.modelData;
    if (modelData != null) {
      final savedStar = SavedStar(
        id: modelData.identifier,
        displayName: registeredName,
        scientificName: modelData.identifier,
        registrationNumber: registryInfo.registryInfo!.registrationNumber,
        ra: modelData.rightAscension,
        dec: modelData.declination,
        magnitude: modelData.vMagnitude,
        firstName: registryInfo.registryInfo!.nameA,
        secondName: registryInfo.registryInfo!.nameB,
        secondRa: registryInfo.secondStar?.rightAscension,
        secondDec: registryInfo.secondStar?.declination,
        secondSeparation: registryInfo.secondStar?.separation,
      );
      SavedStarsService.instance.saveStar(savedStar);
      // Use HIP identifier if available, as engine looks up by HIP
      final labelId = registryInfo.hipIdentifier ?? modelData.identifier;
      debugPrint('_handleRegisteredStar: Adding persistent label with ID: $labelId for $registeredName');
      _addStarLabel(labelId, savedStar);
    }
  }

  void _showStarInfoWithRegistry(StarInfo basicInfo, Future<StarInfo?> registryFuture, SelectedObjectInfo selectionInfo) {
    debugPrint('HomeScreen: _showStarInfoWithRegistry called for: ${basicInfo.shortName}');

    setState(() {
      _selectedStarInfo = basicInfo;
      _registryFuture = registryFuture;
      _selectedObjectInfo = selectionInfo;
    });
  }
}

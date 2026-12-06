// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Star Registration Planetarium';

  @override
  String get menu => 'Menu';

  @override
  String get myStars => 'My Stars';

  @override
  String get myStarsSubtitle => 'Saved locations and favorites';

  @override
  String get timeLocation => 'Time & Location';

  @override
  String get timeLocationSubtitle => 'Set observation time and place';

  @override
  String get visualEffects => 'Visual Effects';

  @override
  String get visualEffectsSubtitle => 'Sky display, objects, and grids';

  @override
  String get settings => 'Settings';

  @override
  String get settingsSubtitle => 'App preferences';

  @override
  String get location => 'LOCATION';

  @override
  String get time => 'TIME';

  @override
  String get searchCityAddress => 'Search city, address...';

  @override
  String get useMyLocation => 'Use My Location';

  @override
  String get detecting => 'Detecting...';

  @override
  String get unknownLocation => 'Unknown location';

  @override
  String get setToNow => 'Set to Now';

  @override
  String get applyChanges => 'Apply Changes';

  @override
  String get setTime => 'Set Time';

  @override
  String get now => 'Now';

  @override
  String get cancel => 'Cancel';

  @override
  String get apply => 'Apply';

  @override
  String get back => 'Back';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get savedToMyStars => 'Saved to My Stars';

  @override
  String get removedFromMyStars => 'Removed from My Stars';

  @override
  String get pointAtStar => 'Point at Star';

  @override
  String get pointAtPlanet => 'Point at Planet';

  @override
  String get pointAtMoon => 'Point at Moon';

  @override
  String get pointAtSun => 'Point at Sun';

  @override
  String get pointAtObject => 'Point at Object';

  @override
  String get illumination => 'Illumination';

  @override
  String get removeFromMyStars => 'Remove from My Stars';

  @override
  String get saveToMyStars => 'Save to My Stars';

  @override
  String get noSavedStarsYet => 'No saved stars yet';

  @override
  String get tapStarIconHint =>
      'Tap the star icon on any star\'s info sheet to save it here';

  @override
  String starRemoved(String name) {
    return '$name removed';
  }

  @override
  String get registration => 'REGISTRATION';

  @override
  String get registeredTo => 'Registered to';

  @override
  String get registrationDate => 'Date';

  @override
  String get registrationNumber => 'Registration #';

  @override
  String get registry => 'Registry';

  @override
  String get properties => 'PROPERTIES';

  @override
  String get coordinates => 'COORDINATES';

  @override
  String get scientificName => 'Scientific Name';

  @override
  String get magnitude => 'Magnitude';

  @override
  String get spectralType => 'Spectral Type';

  @override
  String get distance => 'Distance';

  @override
  String get parallax => 'Parallax';

  @override
  String get objectType => 'Object Type';

  @override
  String get doubleMultipleStar => 'Double/Multiple Star';

  @override
  String get rightAscension => 'Right Ascension';

  @override
  String get declination => 'Declination';

  @override
  String get skyDisplay => 'Sky Display';

  @override
  String get celestialObjects => 'Celestial Objects';

  @override
  String get gridLines => 'Grids & Lines';

  @override
  String get displayOptions => 'Display Options';

  @override
  String get constellationLines => 'Constellation Lines';

  @override
  String get constellationLinesDesc =>
      'Show lines connecting stars in constellations';

  @override
  String get constellationNames => 'Constellation Names';

  @override
  String get constellationNamesDesc => 'Show constellation name labels';

  @override
  String get constellationArt => 'Constellation Art';

  @override
  String get constellationArtDesc =>
      'Show artistic constellation illustrations';

  @override
  String get atmosphere => 'Atmosphere';

  @override
  String get atmosphereDesc => 'Show atmospheric effects and sky glow';

  @override
  String get landscape => 'Landscape';

  @override
  String get landscapeDesc => 'Show ground/horizon landscape';

  @override
  String get landscapeFog => 'Landscape Fog';

  @override
  String get landscapeFogDesc => 'Show fog effect on landscape';

  @override
  String get milkyWay => 'Milky Way';

  @override
  String get milkyWayDesc => 'Show the Milky Way galaxy';

  @override
  String get dssBackground => 'DSS Background';

  @override
  String get dssBackgroundDesc => 'Show Digital Sky Survey background images';

  @override
  String get stars => 'Stars';

  @override
  String get starsDesc => 'Show stars in the sky';

  @override
  String get planets => 'Planets';

  @override
  String get planetsDesc => 'Show planets and solar system bodies';

  @override
  String get deepSkyObjects => 'Deep Sky Objects';

  @override
  String get deepSkyObjectsDesc => 'Show nebulae, galaxies, and star clusters';

  @override
  String get satellites => 'Satellites';

  @override
  String get satellitesDesc => 'Show artificial satellites';

  @override
  String get azimuthalGrid => 'Azimuthal Grid';

  @override
  String get azimuthalGridDesc => 'Show altitude/azimuth coordinate grid';

  @override
  String get equatorialGrid => 'Equatorial Grid';

  @override
  String get equatorialGridDesc => 'Show right ascension/declination grid';

  @override
  String get equatorialJ2000Grid => 'Equatorial J2000 Grid';

  @override
  String get equatorialJ2000GridDesc =>
      'Show J2000 epoch equatorial coordinates';

  @override
  String get meridianLine => 'Meridian Line';

  @override
  String get meridianLineDesc =>
      'Show the meridian (north-south through zenith)';

  @override
  String get eclipticLine => 'Ecliptic Line';

  @override
  String get eclipticLineDesc => 'Show the ecliptic (sun\'s apparent path)';

  @override
  String get nightMode => 'Night Mode';

  @override
  String get nightModeDesc => 'Red-shift display to preserve night vision';

  @override
  String get loadingSkyView => 'Loading sky view...';

  @override
  String get failedToLoadSkyView => 'Failed to load sky view';

  @override
  String get locationPermissionDenied => 'Location permission denied';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Location permission permanently denied. Please enable in Settings.';

  @override
  String errorGettingLocation(String error) {
    return 'Error getting location: $error';
  }

  @override
  String registrationNotFound(String number) {
    return 'Registration number \"$number\" not found';
  }

  @override
  String errorSearching(String error) {
    return 'Error searching: $error';
  }

  @override
  String get recentSearch => 'Recent search';

  @override
  String get search => 'Search';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Choose app language';

  @override
  String get english => 'English';

  @override
  String get german => 'German';

  @override
  String get chinese => 'Chinese (Simplified)';

  @override
  String get systemDefault => 'System Default';

  @override
  String get subscription => 'Subscription';

  @override
  String get subscriptionSubtitle => 'Manage your subscription';

  @override
  String get currentPlan => 'Current Plan';

  @override
  String get freePlan => 'Free';

  @override
  String get premiumPlan => 'Premium';

  @override
  String get proPlan => 'Pro';

  @override
  String get subscriptionActive => 'Active';

  @override
  String get subscriptionExpired => 'Expired';

  @override
  String expiresOn(String date) {
    return 'Expires on $date';
  }

  @override
  String get restorePurchases => 'Restore Purchases';

  @override
  String get restoringPurchases => 'Restoring...';

  @override
  String get purchasesRestored => 'Purchases restored successfully';

  @override
  String get noPurchasesToRestore => 'No purchases to restore';

  @override
  String restoreError(String error) {
    return 'Error restoring purchases: $error';
  }

  @override
  String get subscriptionLoading => 'Loading subscription options...';

  @override
  String get subscriptionRequiredMessage =>
      'A subscription or valid star registration is required to continue using the app.';

  @override
  String get subscriptionSubscribeButton => 'Subscribe Now';

  @override
  String gateWarningMessage(int seconds) {
    return 'Your free sky preview ends in ${seconds}s';
  }

  @override
  String get gateWarningCta => 'See plans';

  @override
  String get manageSubscription => 'Manage Subscription';

  @override
  String get upgradeToPremium => 'Upgrade to Premium';

  @override
  String get tapToChangeLocation => 'Tap to change location';

  @override
  String get currentLocation => 'Current Location';

  @override
  String get checkingStarRegistry => 'Checking star registry...';

  @override
  String get starNotYetNamed => 'This star is not yet named';

  @override
  String get giveUniqueNameHint =>
      'Give it a unique name that will be visible in the sky';

  @override
  String get nameThisStar => 'Name this Star';

  @override
  String get viewStarIn3D => '3D View';

  @override
  String get allDetails => 'All details';

  @override
  String get fewerDetails => 'Fewer details';

  @override
  String get visibilityLabel => 'Visibility';

  @override
  String get catalogId => 'Catalog ID';

  @override
  String get atmosphereButton => 'Atmosphere';

  @override
  String get movementButton => 'Movement';

  @override
  String get musicTurnOff => 'Turn music off';

  @override
  String get musicTurnOn => 'Turn music on';

  @override
  String get searchPlaceholder => 'Search for a star or object...';

  @override
  String get welcomeTitle => 'Discover the Cosmos';

  @override
  String get onboardingExploreUniverse =>
      'Explore the night sky, track celestial events, and find your named star among millions of others.';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingSkipForNow => 'Skip for now';

  @override
  String get onboardingMaybeLater => 'Maybe Later';

  @override
  String get onboardingRequesting => 'Requesting...';

  @override
  String get locationAccessTitle => 'Allow Location?';

  @override
  String get locationAccessSubtitle =>
      'See the night sky exactly as it appears from your location. We use your position for accurate star positions.';

  @override
  String get locationAllowAccess => 'Continue';

  @override
  String get locationAccuratePositions => 'Accurate Star Positions';

  @override
  String get locationAccuratePositionsDesc =>
      'See stars as they appear from your exact location';

  @override
  String get locationCompassNav => 'Compass Navigation';

  @override
  String get locationCompassNavDesc =>
      'Point your phone to find stars in the sky';

  @override
  String get locationRiseSetTimes => 'Rise & Set Times';

  @override
  String get locationRiseSetTimesDesc =>
      'Know when celestial objects are visible at your location';

  @override
  String get locationPrivacyNotice =>
      'Your location is only used locally and never shared.';

  @override
  String get locationConfirmedTitle => 'Location Confirmed';

  @override
  String get locationConfirmedSubtitle =>
      'Your sky view will be customized for your location';

  @override
  String get locationOpenSettings => 'Open Settings';

  @override
  String get locationGettingLocation => 'Getting Location...';

  @override
  String get locationServicesDisabled =>
      'Location services are disabled. Please enable them in settings.';

  @override
  String get locationFailedBrowser =>
      'Failed to get location. Please allow location access in your browser.';

  @override
  String get notificationTitle => 'Enable Notifications?';

  @override
  String get notificationSubtitle =>
      'Never miss meteor showers and the best nights for stargazing. We\'ll send you timely alerts before they happen.';

  @override
  String get notificationAllowNotifications => 'Continue';

  @override
  String get notificationMoonPhase => 'Moon Phase Alerts';

  @override
  String get notificationMoonPhaseDesc => 'Know the best nights for stargazing';

  @override
  String get notificationCelestialEvents => 'Celestial Events';

  @override
  String get notificationCelestialEventsDesc =>
      'Never miss meteor showers and eclipses';

  @override
  String get notificationVisibility => 'Visibility Alerts';

  @override
  String get notificationVisibilityDesc =>
      'Get notified when planets are best visible';

  @override
  String get notificationPrivacyNotice =>
      'You can change notification settings anytime in the app.';

  @override
  String get consentTitle => 'Privacy & Data';

  @override
  String get consentMessage =>
      'To improve the app and measure our advertising, we and our partners (e.g. Google) would like to collect usage data and store identifiers on your device for analytics, ad measurement, and personalized ads. You can change your choice anytime in the app settings.';

  @override
  String get consentAccept => 'Accept All';

  @override
  String get consentDecline => 'Continue Without Accepting';

  @override
  String get consentSettingsTitle => 'Analytics & Personalized Ads';

  @override
  String get consentSettingsSubtitle =>
      'Allow usage data collection for analytics and ad measurement';

  @override
  String get attTitle => 'Allow Tracking?';

  @override
  String get attSubtitle =>
      'Help us improve your cosmic journey. We use data to personalize insights and suggest relevant events.';

  @override
  String get attAllowTracking => 'Continue';

  @override
  String get attDontTrack => 'Ask App Not to Track';

  @override
  String get attImproveApp => 'Improve the App';

  @override
  String get attImproveAppDesc =>
      'Help us understand how you use the app to make it better';

  @override
  String get attRelevantContent => 'Relevant Content';

  @override
  String get attRelevantContentDesc =>
      'See recommendations tailored to your interests';

  @override
  String get attPrivacyMatters => 'Your Privacy Matters';

  @override
  String get attPrivacyMattersDesc =>
      'We never sell your personal data to third parties';

  @override
  String get attPrivacyNotice =>
      'You can change this setting anytime in iOS Settings > Privacy > Tracking.';

  @override
  String get starRegTitle => 'Find Your Star';

  @override
  String get starRegSubtitle =>
      'Enter your star registration number to locate your named star in the sky';

  @override
  String get starRegFindButton => 'Find My Star';

  @override
  String get starRegNoStarYet => 'I didn\'t name a star yet';

  @override
  String get starRegNameAStar => 'Name a Star';

  @override
  String get starRegQuestionTitle => 'Your Personal Planetarium';

  @override
  String get starRegQuestionSubtitle => 'How would you like to begin?';

  @override
  String get starRegExploreCardTitle => 'Explore the Night Sky';

  @override
  String get starRegExploreCardBody =>
      'Discover stars, planets, and constellations above you — live, wherever you are.';

  @override
  String get starRegHaveStarCardTitle => 'Find Your Named Star';

  @override
  String get starRegHaveStarCardBody =>
      'Received a star registration — for example as a gift? Locate your personal star in the sky.';

  @override
  String get starRegStartExploring => 'Start Exploring';

  @override
  String get starRegHaveStar => 'I have a named star';

  @override
  String get starRegEnterNumber => 'Please enter a registration number';

  @override
  String get starRegInvalidFormat => 'Invalid format. Use: XXXX-XXXXX-XXXXXXXX';

  @override
  String get starRegNotFound =>
      'Star not found. Please check your registration number.';

  @override
  String get starRegSearchFailed => 'Failed to search. Please try again.';

  @override
  String starRegRemoved(String reason) {
    return '$reason';
  }

  @override
  String get scanCertificate => 'Scan Certificate';

  @override
  String get scanningCertificate => 'Scanning certificate...';

  @override
  String get pointCameraAtCertificate => 'Point camera at your certificate';

  @override
  String get registrationNumberWillBeDetected =>
      'The registration number will be detected automatically';

  @override
  String get registrationNumberFound => 'Number Found';

  @override
  String get searchForThisNumber => 'Search for this registration number?';

  @override
  String get scanAgain => 'Scan Again';

  @override
  String get searchStar => 'Search Star';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get enterRegistrationNumber => 'Enter Registration Number';

  @override
  String get registrationNumberHint => 'e.g. 1234-56789-1234567';

  @override
  String get noRegistrationNumberFound =>
      'No registration number found. Try again or enter manually.';

  @override
  String get couldNotCaptureImage =>
      'Could not capture image. Please try again.';

  @override
  String get showStarPath => 'Show 24h Path';

  @override
  String get hideStarPath => 'Hide 24h Path';

  @override
  String get loaderQuote1 => 'Your personal window to the cosmos';

  @override
  String get loaderQuote2 => 'Every star holds a name waiting to be given';

  @override
  String get loaderQuote3 => 'The sky above you, charted and waiting';

  @override
  String get loaderQuote4 => 'A name etched in light, forever yours';

  @override
  String get loaderQuote5 => 'Millions of stars — one belongs to you';

  @override
  String get loaderQuote6 => 'Where the ancient light meets your gaze';

  @override
  String get loaderQuote7 => 'The universe remembers every name';

  @override
  String get loaderQuote8 => 'Look up. Find your place among the stars.';

  @override
  String get loaderStatus1 => 'Locating your coordinates';

  @override
  String get loaderStatus2 => 'Mapping the celestial sphere';

  @override
  String get loaderStatus3 => 'Charting visible constellations';

  @override
  String get loaderStatus4 => 'Calculating star positions';

  @override
  String get loaderStatus5 => 'Preparing your night sky';

  @override
  String get visibilityCalculating => 'Calculating visibility...';

  @override
  String get visibilityVisibleNow => 'Visible Now';

  @override
  String get visibilityTonight => 'Tonight';

  @override
  String get visibilityVisible => 'visible';

  @override
  String get visibilitySince => 'SINCE';

  @override
  String get visibilityFrom => 'FROM';

  @override
  String get visibilityUntil => 'UNTIL';

  @override
  String get notificationAlertTitle => 'Visibility Alert';

  @override
  String get notificationAlertSubtitle => 'Get notified when star rises';

  @override
  String get notificationAlertSubtitlePlanet =>
      'Get notified when the planet rises';

  @override
  String get notificationAlertSubtitleObject => 'Get notified when it rises';

  @override
  String get visibilityStatusNeverVisible => 'Never visible';

  @override
  String get visibilityStatusVisibleNow => 'Visible now';

  @override
  String get visibilityStatusWaitForDark => 'Wait for dark';

  @override
  String get visibilityStatusBelowHorizon => 'Below horizon';

  @override
  String get visibilityNow => 'Now';

  @override
  String visibilityStatusTonight(String time) {
    return 'Tonight $time';
  }

  @override
  String visibilityStatusTomorrow(String time) {
    return 'Tomorrow $time';
  }

  @override
  String visibilityStatusInDays(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String get legal => 'Legal';

  @override
  String get legalSubtitle => 'Terms of Use & Privacy Policy';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get ok => 'OK';

  @override
  String get scannerNotAvailable => 'Scanner Not Available';

  @override
  String get scannerNotAvailableOnWeb =>
      'The certificate scanner requires a camera and is only available on the mobile app. Please enter your registration number manually.';

  @override
  String get skyPreviewTitle => 'The Night Sky above You';

  @override
  String skyPreviewTitleWithLocation(String locationName) {
    return 'The Night Sky above $locationName';
  }

  @override
  String get calculateNightSky => 'Calculate Night Sky';

  @override
  String get skyPreviewCalculating => 'Calculating your Night Sky';

  @override
  String skyPreviewCalculatingWithLocation(String locationName) {
    return 'Calculating the Night Sky above $locationName';
  }

  @override
  String get skyPreviewHint => 'Tap on a star to discover it';

  @override
  String get skyPreviewContinue => 'Continue';

  @override
  String get signInTitle => 'Sign In';

  @override
  String get signInSubtitle => 'Save your stars across devices';

  @override
  String get signInCreateAccount => 'Create Account';

  @override
  String get signInWelcomeBack => 'Welcome Back';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get signInWithApple => 'Continue with Apple';

  @override
  String get signInWithEmail => 'Continue with Email';

  @override
  String get signInOr => 'or';

  @override
  String get signInEmail => 'Email';

  @override
  String get signInPassword => 'Password';

  @override
  String get signInForgotPassword => 'Forgot password?';

  @override
  String get signInSignIn => 'Sign In';

  @override
  String get signInAlreadyHaveAccount => 'Already have an account?';

  @override
  String get signInNoAccount => 'Don\'t have an account?';

  @override
  String get signInBackToOptions => 'All sign-in options';

  @override
  String get signInEmailOptIn =>
      'Keep me updated with stargazing tips, new features, and special offers';

  @override
  String get signInSkip => 'Continue without account';

  @override
  String get starRemovedFromRegistryTitle => 'Star removed from registry';

  @override
  String starRemovedFromRegistryMessage(String name) {
    return '\"$name\" is no longer listed in the star registry, so its registered name is no longer shown in the sky.';
  }

  @override
  String get starRemovedFromRegistryHint =>
      'You can keep the star in My Stars or swipe it away to delete it.';

  @override
  String get starRemovedFromRegistryBadge => 'Removed from registry';

  @override
  String starRemovalReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get binaryPairTitle => 'Binary star pair';

  @override
  String get binaryPairStarA => 'Star A';

  @override
  String get binaryPairStarB => 'Star B';

  @override
  String get binaryPairSeparation => 'Distance apart';

  @override
  String get binaryPairTwoNames => 'Two stars, two names';
}

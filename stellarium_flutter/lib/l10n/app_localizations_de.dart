// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Star Registration Planetarium';

  @override
  String get menu => 'Menü';

  @override
  String get myStars => 'Meine Sterne';

  @override
  String get myStarsSubtitle => 'Gespeicherte Orte und Favoriten';

  @override
  String get timeLocation => 'Zeit & Ort';

  @override
  String get timeLocationSubtitle => 'Beobachtungszeit und -ort einstellen';

  @override
  String get visualEffects => 'Visuelle Effekte';

  @override
  String get visualEffectsSubtitle => 'Himmelsanzeige, Objekte und Gitter';

  @override
  String get settings => 'Einstellungen';

  @override
  String get settingsSubtitle => 'App-Einstellungen';

  @override
  String get location => 'ORT';

  @override
  String get time => 'ZEIT';

  @override
  String get searchCityAddress => 'Stadt, Adresse suchen...';

  @override
  String get useMyLocation => 'Meinen Standort verwenden';

  @override
  String get detecting => 'Wird ermittelt...';

  @override
  String get unknownLocation => 'Unbekannter Ort';

  @override
  String get setToNow => 'Auf Jetzt setzen';

  @override
  String get applyChanges => 'Änderungen übernehmen';

  @override
  String get setTime => 'Zeit einstellen';

  @override
  String get now => 'Jetzt';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get apply => 'Anwenden';

  @override
  String get back => 'Zurück';

  @override
  String get save => 'Speichern';

  @override
  String get saved => 'Gespeichert';

  @override
  String get savedToMyStars => 'Zu Meine Sterne hinzugefügt';

  @override
  String get removedFromMyStars => 'Aus Meine Sterne entfernt';

  @override
  String get pointAtStar => 'Lokalisieren';

  @override
  String get pointAtPlanet => 'Lokalisieren';

  @override
  String get pointAtMoon => 'Lokalisieren';

  @override
  String get pointAtSun => 'Lokalisieren';

  @override
  String get pointAtObject => 'Lokalisieren';

  @override
  String get illumination => 'Beleuchtung';

  @override
  String get removeFromMyStars => 'Aus Meine Sterne entfernen';

  @override
  String get saveToMyStars => 'Zu Meine Sterne hinzufügen';

  @override
  String get noSavedStarsYet => 'Noch keine Sterne gespeichert';

  @override
  String get tapStarIconHint =>
      'Tippe auf das Stern-Symbol in der Stern-Info, um ihn hier zu speichern';

  @override
  String starRemoved(String name) {
    return '$name entfernt';
  }

  @override
  String get registration => 'REGISTRIERUNG';

  @override
  String get registeredTo => 'Registriert auf';

  @override
  String get registrationDate => 'Datum';

  @override
  String get registrationNumber => 'Registrierungsnr.';

  @override
  String get registry => 'Register';

  @override
  String get properties => 'EIGENSCHAFTEN';

  @override
  String get coordinates => 'KOORDINATEN';

  @override
  String get scientificName => 'Wissenschaftlicher Name';

  @override
  String get magnitude => 'Helligkeit';

  @override
  String get spectralType => 'Spektraltyp';

  @override
  String get distance => 'Entfernung';

  @override
  String get parallax => 'Parallaxe';

  @override
  String get objectType => 'Objekttyp';

  @override
  String get doubleMultipleStar => 'Doppel-/Mehrfachstern';

  @override
  String get rightAscension => 'Rektaszension';

  @override
  String get declination => 'Deklination';

  @override
  String get skyDisplay => 'Himmelsanzeige';

  @override
  String get celestialObjects => 'Himmelsobjekte';

  @override
  String get gridLines => 'Gitter & Linien';

  @override
  String get displayOptions => 'Anzeigeoptionen';

  @override
  String get constellationLines => 'Sternbildlinien';

  @override
  String get constellationLinesDesc =>
      'Linien zwischen Sternen in Sternbildern anzeigen';

  @override
  String get constellationNames => 'Sternbildnamen';

  @override
  String get constellationNamesDesc =>
      'Beschriftungen der Sternbilder anzeigen';

  @override
  String get constellationArt => 'Sternbildkunst';

  @override
  String get constellationArtDesc =>
      'Künstlerische Sternbilddarstellungen anzeigen';

  @override
  String get atmosphere => 'Atmosphäre';

  @override
  String get atmosphereDesc =>
      'Atmosphärische Effekte und Himmelslicht anzeigen';

  @override
  String get landscape => 'Landschaft';

  @override
  String get landscapeDesc => 'Boden/Horizont-Landschaft anzeigen';

  @override
  String get landscapeFog => 'Landschaftsnebel';

  @override
  String get landscapeFogDesc => 'Nebeleffekt auf der Landschaft anzeigen';

  @override
  String get milkyWay => 'Milchstraße';

  @override
  String get milkyWayDesc => 'Die Milchstraße anzeigen';

  @override
  String get dssBackground => 'DSS-Hintergrund';

  @override
  String get dssBackgroundDesc =>
      'Digital Sky Survey Hintergrundbilder anzeigen';

  @override
  String get stars => 'Sterne';

  @override
  String get starsDesc => 'Sterne am Himmel anzeigen';

  @override
  String get planets => 'Planeten';

  @override
  String get planetsDesc => 'Planeten und Sonnensystemkörper anzeigen';

  @override
  String get deepSkyObjects => 'Deep-Sky-Objekte';

  @override
  String get deepSkyObjectsDesc => 'Nebel, Galaxien und Sternhaufen anzeigen';

  @override
  String get satellites => 'Satelliten';

  @override
  String get satellitesDesc => 'Künstliche Satelliten anzeigen';

  @override
  String get azimuthalGrid => 'Azimutales Gitter';

  @override
  String get azimuthalGridDesc => 'Höhen-/Azimut-Koordinatengitter anzeigen';

  @override
  String get equatorialGrid => 'Äquatoriales Gitter';

  @override
  String get equatorialGridDesc =>
      'Rektaszensions-/Deklinationsgitter anzeigen';

  @override
  String get equatorialJ2000Grid => 'Äquatoriales J2000 Gitter';

  @override
  String get equatorialJ2000GridDesc =>
      'J2000-Epoche Äquatorialkoordinaten anzeigen';

  @override
  String get meridianLine => 'Meridianlinie';

  @override
  String get meridianLineDesc => 'Meridian anzeigen (Nord-Süd durch Zenit)';

  @override
  String get eclipticLine => 'Ekliptiklinie';

  @override
  String get eclipticLineDesc => 'Ekliptik anzeigen (scheinbare Sonnenbahn)';

  @override
  String get nightMode => 'Nachtmodus';

  @override
  String get nightModeDesc => 'Rotverschiebung zur Erhaltung der Nachtsicht';

  @override
  String get loadingSkyView => 'Himmelsansicht wird geladen...';

  @override
  String get failedToLoadSkyView =>
      'Himmelsansicht konnte nicht geladen werden';

  @override
  String get locationPermissionDenied => 'Standortberechtigung verweigert';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Standortberechtigung dauerhaft verweigert. Bitte in den Einstellungen aktivieren.';

  @override
  String errorGettingLocation(String error) {
    return 'Fehler beim Abrufen des Standorts: $error';
  }

  @override
  String registrationNotFound(String number) {
    return 'Registrierungsnummer \"$number\" nicht gefunden';
  }

  @override
  String errorSearching(String error) {
    return 'Fehler bei der Suche: $error';
  }

  @override
  String get recentSearch => 'Letzte Suche';

  @override
  String get search => 'Suchen';

  @override
  String get language => 'Sprache';

  @override
  String get languageSubtitle => 'App-Sprache wählen';

  @override
  String get english => 'Englisch';

  @override
  String get german => 'Deutsch';

  @override
  String get chinese => 'Chinesisch (Vereinfacht)';

  @override
  String get systemDefault => 'Systemstandard';

  @override
  String get subscription => 'Abonnement';

  @override
  String get subscriptionSubtitle => 'Abonnement verwalten';

  @override
  String get currentPlan => 'Aktueller Plan';

  @override
  String get freePlan => 'Kostenlos';

  @override
  String get premiumPlan => 'Premium';

  @override
  String get proPlan => 'Pro';

  @override
  String get subscriptionActive => 'Aktiv';

  @override
  String get subscriptionExpired => 'Abgelaufen';

  @override
  String expiresOn(String date) {
    return 'Läuft ab am $date';
  }

  @override
  String get restorePurchases => 'Käufe wiederherstellen';

  @override
  String get restoringPurchases => 'Wird wiederhergestellt...';

  @override
  String get purchasesRestored => 'Käufe erfolgreich wiederhergestellt';

  @override
  String get noPurchasesToRestore => 'Keine Käufe zum Wiederherstellen';

  @override
  String restoreError(String error) {
    return 'Fehler beim Wiederherstellen: $error';
  }

  @override
  String get subscriptionLoading => 'Lade Abonnement-Optionen...';

  @override
  String get subscriptionRequiredMessage =>
      'Ein Abonnement oder eine gültige Sternregistrierung ist erforderlich, um die App weiter zu nutzen.';

  @override
  String get subscriptionSubscribeButton => 'Jetzt abonnieren';

  @override
  String gateWarningMessage(int seconds) {
    return 'Deine kostenlose Himmelsvorschau endet in ${seconds}s';
  }

  @override
  String get gateWarningCta => 'Angebote ansehen';

  @override
  String get manageSubscription => 'Abonnement verwalten';

  @override
  String get upgradeToPremium => 'Auf Premium upgraden';

  @override
  String get tapToChangeLocation => 'Tippen zum Ändern';

  @override
  String get currentLocation => 'Aktueller Standort';

  @override
  String get checkingStarRegistry => 'Sternregister wird überprüft...';

  @override
  String get starNotYetNamed => 'Dieser Stern hat noch keinen Namen';

  @override
  String get giveUniqueNameHint =>
      'Gib ihm einen einzigartigen Namen, der am Himmel sichtbar sein wird';

  @override
  String get nameThisStar => 'Stern benennen';

  @override
  String get viewStarIn3D => '3D Ansicht';

  @override
  String get allDetails => 'Alle Details';

  @override
  String get fewerDetails => 'Weniger Details';

  @override
  String get visibilityLabel => 'Sichtbarkeit';

  @override
  String get catalogId => 'Katalog-ID';

  @override
  String get atmosphereButton => 'Atmosphäre';

  @override
  String get movementButton => 'Bewegung';

  @override
  String get musicTurnOff => 'Musik ausschalten';

  @override
  String get musicTurnOn => 'Musik einschalten';

  @override
  String get searchPlaceholder => 'Stern oder Objekt suchen...';

  @override
  String get welcomeTitle => 'Entdecke den Kosmos';

  @override
  String get onboardingExploreUniverse =>
      'Erkunde den Nachthimmel, verfolge Himmelsereignisse und finde deinen benannten Stern unter Millionen anderen.';

  @override
  String get onboardingGetStarted => 'Los geht\'s';

  @override
  String get onboardingContinue => 'Weiter';

  @override
  String get onboardingSkip => 'Überspringen';

  @override
  String get onboardingSkipForNow => 'Vorerst überspringen';

  @override
  String get onboardingMaybeLater => 'Vielleicht später';

  @override
  String get onboardingRequesting => 'Anfrage läuft...';

  @override
  String get locationAccessTitle => 'Standort erlauben?';

  @override
  String get locationAccessSubtitle =>
      'Sieh den Nachthimmel genau so, wie er von deinem Standort aus erscheint. Wir nutzen deine Position für genaue Sternpositionen.';

  @override
  String get locationAllowAccess => 'Standortzugriff erlauben';

  @override
  String get locationAccuratePositions => 'Genaue Sternpositionen';

  @override
  String get locationAccuratePositionsDesc =>
      'Sieh Sterne so, wie sie von deinem genauen Standort aus erscheinen';

  @override
  String get locationCompassNav => 'Kompass-Navigation';

  @override
  String get locationCompassNavDesc =>
      'Richte dein Handy aus, um Sterne am Himmel zu finden';

  @override
  String get locationRiseSetTimes => 'Auf- & Untergangszeiten';

  @override
  String get locationRiseSetTimesDesc =>
      'Erfahre, wann Himmelsobjekte an deinem Standort sichtbar sind';

  @override
  String get locationPrivacyNotice =>
      'Dein Standort wird nur lokal verwendet und niemals weitergegeben.';

  @override
  String get locationConfirmedTitle => 'Standort bestätigt';

  @override
  String get locationConfirmedSubtitle =>
      'Deine Himmelsansicht wird für deinen Standort angepasst';

  @override
  String get locationOpenSettings => 'Einstellungen öffnen';

  @override
  String get locationGettingLocation => 'Standort wird ermittelt...';

  @override
  String get locationServicesDisabled =>
      'Standortdienste sind deaktiviert. Bitte aktiviere sie in den Einstellungen.';

  @override
  String get locationFailedBrowser =>
      'Standortermittlung fehlgeschlagen. Bitte erlaube den Standortzugriff in deinem Browser.';

  @override
  String get notificationTitle => 'Benachrichtigungen aktivieren?';

  @override
  String get notificationSubtitle =>
      'Verpasse nie Sternschnuppen und die besten Nächte für die Sternenbeobachtung. Wir senden dir rechtzeitig Hinweise, bevor sie stattfinden.';

  @override
  String get notificationAllowNotifications => 'Benachrichtigungen erlauben';

  @override
  String get notificationMoonPhase => 'Mondphasen-Hinweise';

  @override
  String get notificationMoonPhaseDesc =>
      'Erfahre die besten Nächte für Sternenbeobachtung';

  @override
  String get notificationCelestialEvents => 'Himmelsereignisse';

  @override
  String get notificationCelestialEventsDesc =>
      'Verpasse keine Sternschnuppen und Finsternisse';

  @override
  String get notificationVisibility => 'Sichtbarkeitshinweise';

  @override
  String get notificationVisibilityDesc =>
      'Werde benachrichtigt, wenn Planeten am besten sichtbar sind';

  @override
  String get notificationPrivacyNotice =>
      'Du kannst die Benachrichtigungseinstellungen jederzeit in der App ändern.';

  @override
  String get consentTitle => 'Datenschutz & Daten';

  @override
  String get consentMessage =>
      'Um die App zu verbessern und unsere Werbung zu messen, möchten wir und unsere Partner (z. B. Google) Nutzungsdaten erfassen und Kennungen auf deinem Gerät speichern – für Analysen, Werbemessung und personalisierte Werbung. Du kannst deine Auswahl jederzeit in den App-Einstellungen ändern.';

  @override
  String get consentAccept => 'Alle akzeptieren';

  @override
  String get consentDecline => 'Ohne Zustimmung fortfahren';

  @override
  String get consentSettingsTitle => 'Analyse & personalisierte Werbung';

  @override
  String get consentSettingsSubtitle =>
      'Erfassung von Nutzungsdaten für Analysen und Werbemessung erlauben';

  @override
  String get attTitle => 'Tracking erlauben?';

  @override
  String get attSubtitle =>
      'Hilf uns, deine kosmische Reise zu verbessern. Wir nutzen Daten, um Einblicke zu personalisieren und relevante Ereignisse vorzuschlagen.';

  @override
  String get attAllowTracking => 'Tracking erlauben';

  @override
  String get attDontTrack => 'App auffordern, nicht zu tracken';

  @override
  String get attImproveApp => 'App verbessern';

  @override
  String get attImproveAppDesc =>
      'Hilf uns zu verstehen, wie du die App nutzt, um sie zu verbessern';

  @override
  String get attRelevantContent => 'Relevante Inhalte';

  @override
  String get attRelevantContentDesc =>
      'Sieh Empfehlungen, die auf deine Interessen zugeschnitten sind';

  @override
  String get attPrivacyMatters => 'Deine Privatsphäre ist wichtig';

  @override
  String get attPrivacyMattersDesc =>
      'Wir verkaufen deine persönlichen Daten niemals an Dritte';

  @override
  String get attPrivacyNotice =>
      'Du kannst diese Einstellung jederzeit unter iOS-Einstellungen > Datenschutz > Tracking ändern.';

  @override
  String get starRegTitle => 'Finde deinen Stern';

  @override
  String get starRegSubtitle =>
      'Gib deine Stern-Registrierungsnummer ein, um deinen benannten Stern am Himmel zu finden';

  @override
  String get starRegFindButton => 'Meinen Stern finden';

  @override
  String get starRegNoStarYet => 'Ich habe noch keinen Stern benannt';

  @override
  String get starRegNameAStar => 'Stern benennen';

  @override
  String get starRegQuestionTitle => 'Dein persönliches Planetarium';

  @override
  String get starRegQuestionSubtitle => 'Womit möchtest du beginnen?';

  @override
  String get starRegExploreCardTitle => 'Erkunde den Nachthimmel';

  @override
  String get starRegExploreCardBody =>
      'Entdecke Sterne, Planeten und Sternbilder über dir – live, wo immer du bist.';

  @override
  String get starRegHaveStarCardTitle => 'Finde deinen benannten Stern';

  @override
  String get starRegHaveStarCardBody =>
      'Du hast eine Sterntaufe erhalten – zum Beispiel als Geschenk? Finde deinen persönlichen Stern am Himmel.';

  @override
  String get starRegStartExploring => 'Jetzt entdecken';

  @override
  String get starRegHaveStar => 'Ich habe einen benannten Stern';

  @override
  String get starRegEnterNumber => 'Bitte gib eine Registrierungsnummer ein';

  @override
  String get starRegInvalidFormat =>
      'Ungültiges Format. Verwende: XXXX-XXXXX-XXXXXXXX';

  @override
  String get starRegNotFound =>
      'Stern nicht gefunden. Bitte überprüfe deine Registrierungsnummer.';

  @override
  String get starRegSearchFailed =>
      'Suche fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String starRegRemoved(String reason) {
    return '$reason';
  }

  @override
  String get scanCertificate => 'Zertifikat scannen';

  @override
  String get scanningCertificate => 'Zertifikat wird gescannt...';

  @override
  String get pointCameraAtCertificate => 'Kamera auf dein Zertifikat richten';

  @override
  String get registrationNumberWillBeDetected =>
      'Die Registrierungsnummer wird automatisch erkannt';

  @override
  String get registrationNumberFound => 'Nummer gefunden';

  @override
  String get searchForThisNumber => 'Nach dieser Registrierungsnummer suchen?';

  @override
  String get scanAgain => 'Erneut scannen';

  @override
  String get searchStar => 'Stern suchen';

  @override
  String get enterManually => 'Manuell eingeben';

  @override
  String get enterRegistrationNumber => 'Registrierungsnummer eingeben';

  @override
  String get registrationNumberHint => 'z.B. 1234-56789-1234567';

  @override
  String get noRegistrationNumberFound =>
      'Keine Registrierungsnummer gefunden. Versuche es erneut oder gib sie manuell ein.';

  @override
  String get couldNotCaptureImage =>
      'Bild konnte nicht aufgenommen werden. Bitte versuche es erneut.';

  @override
  String get showStarPath => '24h-Pfad anzeigen';

  @override
  String get hideStarPath => '24h-Pfad ausblenden';

  @override
  String get loaderQuote1 => 'Dein persönliches Fenster zum Kosmos';

  @override
  String get loaderQuote2 =>
      'Jeder Stern trägt einen Namen, der darauf wartet, vergeben zu werden';

  @override
  String get loaderQuote3 => 'Der Himmel über dir, kartiert und bereit';

  @override
  String get loaderQuote4 => 'Ein Name, in Licht gemeißelt, für immer deiner';

  @override
  String get loaderQuote5 => 'Millionen von Sternen — einer gehört dir';

  @override
  String get loaderQuote6 => 'Wo das uralte Licht auf deinen Blick trifft';

  @override
  String get loaderQuote7 => 'Das Universum erinnert sich an jeden Namen';

  @override
  String get loaderQuote8 =>
      'Schau nach oben. Finde deinen Platz unter den Sternen.';

  @override
  String get loaderStatus1 => 'Ermittle deine Koordinaten';

  @override
  String get loaderStatus2 => 'Kartiere die Himmelskugel';

  @override
  String get loaderStatus3 => 'Erfasse sichtbare Sternbilder';

  @override
  String get loaderStatus4 => 'Berechne Sternpositionen';

  @override
  String get loaderStatus5 => 'Bereite deinen Nachthimmel vor';

  @override
  String get visibilityCalculating => 'Sichtbarkeit wird berechnet...';

  @override
  String get visibilityVisibleNow => 'Jetzt sichtbar';

  @override
  String get visibilityTonight => 'Heute Nacht';

  @override
  String get visibilityVisible => 'sichtbar';

  @override
  String get visibilitySince => 'SEIT';

  @override
  String get visibilityFrom => 'VON';

  @override
  String get visibilityUntil => 'BIS';

  @override
  String get notificationAlertTitle => 'Sichtbarkeits-Alarm';

  @override
  String get notificationAlertSubtitle =>
      'Benachrichtigung wenn der Stern aufgeht';

  @override
  String get notificationAlertSubtitlePlanet =>
      'Benachrichtigung wenn der Planet aufgeht';

  @override
  String get notificationAlertSubtitleObject =>
      'Benachrichtigung wenn das Objekt aufgeht';

  @override
  String get visibilityStatusNeverVisible => 'Nie sichtbar';

  @override
  String get visibilityStatusVisibleNow => 'Jetzt sichtbar';

  @override
  String get visibilityStatusWaitForDark => 'Warte auf Dunkelheit';

  @override
  String get visibilityStatusBelowHorizon => 'Unter dem Horizont';

  @override
  String get visibilityNow => 'Jetzt';

  @override
  String visibilityStatusTonight(String time) {
    return 'Heute $time';
  }

  @override
  String visibilityStatusTomorrow(String time) {
    return 'Morgen $time';
  }

  @override
  String visibilityStatusInDays(int days, int hours) {
    return '${days}T ${hours}Std';
  }

  @override
  String get legal => 'Rechtliches';

  @override
  String get legalSubtitle => 'Nutzungsbedingungen & Datenschutz';

  @override
  String get termsOfUse => 'Nutzungsbedingungen';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get ok => 'OK';

  @override
  String get scannerNotAvailable => 'Scanner nicht verfügbar';

  @override
  String get scannerNotAvailableOnWeb =>
      'Der Zertifikat-Scanner benötigt eine Kamera und ist nur in der mobilen App verfügbar. Bitte geben Sie Ihre Registrierungsnummer manuell ein.';

  @override
  String get skyPreviewTitle => 'Der Nachthimmel über dir';

  @override
  String skyPreviewTitleWithLocation(String locationName) {
    return 'Der Nachthimmel über $locationName';
  }

  @override
  String get calculateNightSky => 'Nachthimmel berechnen';

  @override
  String get skyPreviewCalculating => 'Berechne deinen Nachthimmel';

  @override
  String skyPreviewCalculatingWithLocation(String locationName) {
    return 'Berechne den Nachthimmel über $locationName';
  }

  @override
  String get skyPreviewHint => 'Tippe auf einen Stern, um ihn zu entdecken';

  @override
  String get skyPreviewContinue => 'Weiter';

  @override
  String get signInTitle => 'Anmelden';

  @override
  String get signInSubtitle => 'Speichere deine Sterne auf allen Geräten';

  @override
  String get signInCreateAccount => 'Konto erstellen';

  @override
  String get signInWelcomeBack => 'Willkommen zurück';

  @override
  String get signInWithGoogle => 'Weiter mit Google';

  @override
  String get signInWithApple => 'Weiter mit Apple';

  @override
  String get signInWithEmail => 'Weiter mit E-Mail';

  @override
  String get signInOr => 'oder';

  @override
  String get signInEmail => 'E-Mail';

  @override
  String get signInPassword => 'Passwort';

  @override
  String get signInForgotPassword => 'Passwort vergessen?';

  @override
  String get signInSignIn => 'Anmelden';

  @override
  String get signInAlreadyHaveAccount => 'Bereits ein Konto?';

  @override
  String get signInNoAccount => 'Noch kein Konto?';

  @override
  String get signInBackToOptions => 'Alle Anmeldeoptionen';

  @override
  String get signInEmailOptIn =>
      'Halte mich auf dem Laufenden mit Sternenbeobachtungstipps, neuen Funktionen und Angeboten';

  @override
  String get signInSkip => 'Ohne Konto fortfahren';

  @override
  String get starRemovedFromRegistryTitle => 'Stern aus dem Register entfernt';

  @override
  String starRemovedFromRegistryMessage(String name) {
    return '„$name“ ist nicht mehr im Sternregister eingetragen, daher wird der registrierte Name nicht mehr am Himmel angezeigt.';
  }

  @override
  String get starRemovedFromRegistryHint =>
      'Du kannst den Stern in „Meine Sterne“ behalten oder ihn zum Löschen zur Seite wischen.';

  @override
  String get starRemovedFromRegistryBadge => 'Aus dem Register entfernt';

  @override
  String starRemovalReason(String reason) {
    return 'Grund: $reason';
  }

  @override
  String get binaryPairTitle => 'Doppelstern-Paar';

  @override
  String get binaryPairStarA => 'Stern A';

  @override
  String get binaryPairStarB => 'Stern B';

  @override
  String get binaryPairSeparation => 'Abstand';

  @override
  String get binaryPairTwoNames => 'Zwei Sterne, zwei Namen';
}

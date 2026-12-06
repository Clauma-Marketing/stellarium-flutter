// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get appTitle => 'Star Registration Planetarium';

  @override
  String get menu => 'Meniu';

  @override
  String get myStars => 'Stelele mele';

  @override
  String get myStarsSubtitle => 'Locații salvate și favorite';

  @override
  String get timeLocation => 'Timp și locație';

  @override
  String get timeLocationSubtitle => 'Setează ora și locul observației';

  @override
  String get visualEffects => 'Efecte vizuale';

  @override
  String get visualEffectsSubtitle => 'Afișarea cerului, obiecte și grile';

  @override
  String get settings => 'Setări';

  @override
  String get settingsSubtitle => 'Preferințele aplicației';

  @override
  String get location => 'LOCAȚIE';

  @override
  String get time => 'ORĂ';

  @override
  String get searchCityAddress => 'Caută oraș, adresă...';

  @override
  String get useMyLocation => 'Folosește locația mea';

  @override
  String get detecting => 'Se detectează...';

  @override
  String get unknownLocation => 'Locație necunoscută';

  @override
  String get setToNow => 'Setează la acum';

  @override
  String get applyChanges => 'Aplică modificările';

  @override
  String get setTime => 'Setează ora';

  @override
  String get now => 'Acum';

  @override
  String get cancel => 'Anulează';

  @override
  String get apply => 'Aplică';

  @override
  String get back => 'Înapoi';

  @override
  String get save => 'Salvează';

  @override
  String get saved => 'Salvat';

  @override
  String get savedToMyStars => 'Salvată în Stelele mele';

  @override
  String get removedFromMyStars => 'Eliminată din Stelele mele';

  @override
  String get pointAtStar => 'Localizează steaua';

  @override
  String get pointAtPlanet => 'Localizează planeta';

  @override
  String get pointAtMoon => 'Localizează luna';

  @override
  String get pointAtSun => 'Localizează Soarele';

  @override
  String get pointAtObject => 'Localizează obiectul';

  @override
  String get illumination => 'Iluminare';

  @override
  String get removeFromMyStars => 'Elimină din Stelele mele';

  @override
  String get saveToMyStars => 'Salvează în Stelele mele';

  @override
  String get noSavedStarsYet => 'Nicio stea salvată încă';

  @override
  String get tapStarIconHint =>
      'Atinge pictograma stea din fișa de informații a oricărei stele pentru a o salva aici';

  @override
  String starRemoved(String name) {
    return '$name a fost eliminată';
  }

  @override
  String get registration => 'ÎNREGISTRARE';

  @override
  String get registeredTo => 'Înregistrată pe numele';

  @override
  String get registrationDate => 'Data';

  @override
  String get registrationNumber => 'Nr. înregistrare';

  @override
  String get registry => 'Registru';

  @override
  String get properties => 'PROPRIETĂȚI';

  @override
  String get coordinates => 'COORDONATE';

  @override
  String get scientificName => 'Nume științific';

  @override
  String get magnitude => 'Magnitudine';

  @override
  String get spectralType => 'Tip spectral';

  @override
  String get distance => 'Distanță';

  @override
  String get parallax => 'Paralaxă';

  @override
  String get objectType => 'Tip de obiect';

  @override
  String get doubleMultipleStar => 'Stea dublă/multiplă';

  @override
  String get rightAscension => 'Ascensie dreaptă';

  @override
  String get declination => 'Declinație';

  @override
  String get skyDisplay => 'Afișarea cerului';

  @override
  String get celestialObjects => 'Obiecte cerești';

  @override
  String get gridLines => 'Grile și linii';

  @override
  String get displayOptions => 'Opțiuni de afișare';

  @override
  String get constellationLines => 'Liniile constelațiilor';

  @override
  String get constellationLinesDesc =>
      'Afișează liniile care unesc stelele din constelații';

  @override
  String get constellationNames => 'Numele constelațiilor';

  @override
  String get constellationNamesDesc =>
      'Afișează etichetele cu numele constelațiilor';

  @override
  String get constellationArt => 'Ilustrații de constelații';

  @override
  String get constellationArtDesc =>
      'Afișează ilustrațiile artistice ale constelațiilor';

  @override
  String get atmosphere => 'Atmosferă';

  @override
  String get atmosphereDesc =>
      'Afișează efectele atmosferice și strălucirea cerului';

  @override
  String get landscape => 'Peisaj';

  @override
  String get landscapeDesc => 'Afișează peisajul cu sol și orizont';

  @override
  String get landscapeFog => 'Ceață pe peisaj';

  @override
  String get landscapeFogDesc => 'Afișează efectul de ceață pe peisaj';

  @override
  String get milkyWay => 'Calea Lactee';

  @override
  String get milkyWayDesc => 'Afișează galaxia Calea Lactee';

  @override
  String get dssBackground => 'Fundal DSS';

  @override
  String get dssBackgroundDesc =>
      'Afișează imaginile de fundal din Digital Sky Survey';

  @override
  String get stars => 'Stele';

  @override
  String get starsDesc => 'Afișează stelele pe cer';

  @override
  String get planets => 'Planete';

  @override
  String get planetsDesc => 'Afișează planetele și corpurile sistemului solar';

  @override
  String get deepSkyObjects => 'Obiecte de cer profund';

  @override
  String get deepSkyObjectsDesc =>
      'Afișează nebuloase, galaxii și roiuri de stele';

  @override
  String get satellites => 'Sateliți';

  @override
  String get satellitesDesc => 'Afișează sateliții artificiali';

  @override
  String get azimuthalGrid => 'Grilă azimutală';

  @override
  String get azimuthalGridDesc =>
      'Afișează grila de coordonate altitudine/azimut';

  @override
  String get equatorialGrid => 'Grilă ecuatorială';

  @override
  String get equatorialGridDesc =>
      'Afișează grila de ascensie dreaptă/declinație';

  @override
  String get equatorialJ2000Grid => 'Grilă ecuatorială J2000';

  @override
  String get equatorialJ2000GridDesc =>
      'Afișează coordonatele ecuatoriale pentru epoca J2000';

  @override
  String get meridianLine => 'Linia meridianului';

  @override
  String get meridianLineDesc => 'Afișează meridianul (nord–sud prin zenit)';

  @override
  String get eclipticLine => 'Linia eclipticii';

  @override
  String get eclipticLineDesc =>
      'Afișează ecliptica (traiectoria aparentă a Soarelui)';

  @override
  String get nightMode => 'Mod nocturn';

  @override
  String get nightModeDesc =>
      'Afișaj în tonuri de roșu pentru a-ți proteja vederea nocturnă';

  @override
  String get loadingSkyView => 'Se încarcă vederea cerului...';

  @override
  String get failedToLoadSkyView => 'Vederea cerului nu a putut fi încărcată';

  @override
  String get locationPermissionDenied =>
      'Permisiunea de localizare a fost refuzată';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Permisiunea de localizare a fost refuzată permanent. Te rugăm să o activezi în Setări.';

  @override
  String errorGettingLocation(String error) {
    return 'Eroare la obținerea locației: $error';
  }

  @override
  String registrationNotFound(String number) {
    return 'Numărul de înregistrare \"$number\" nu a fost găsit';
  }

  @override
  String errorSearching(String error) {
    return 'Eroare la căutare: $error';
  }

  @override
  String get recentSearch => 'Căutare recentă';

  @override
  String get search => 'Caută';

  @override
  String get language => 'Limbă';

  @override
  String get languageSubtitle => 'Alege limba aplicației';

  @override
  String get english => 'Engleză';

  @override
  String get german => 'Germană';

  @override
  String get chinese => 'Chineză (simplificată)';

  @override
  String get systemDefault => 'Limba sistemului';

  @override
  String get subscription => 'Abonament';

  @override
  String get subscriptionSubtitle => 'Gestionează-ți abonamentul';

  @override
  String get currentPlan => 'Planul actual';

  @override
  String get freePlan => 'Gratuit';

  @override
  String get premiumPlan => 'Premium';

  @override
  String get proPlan => 'Pro';

  @override
  String get subscriptionActive => 'Activ';

  @override
  String get subscriptionExpired => 'Expirat';

  @override
  String expiresOn(String date) {
    return 'Expiră pe $date';
  }

  @override
  String get restorePurchases => 'Restaurează achizițiile';

  @override
  String get restoringPurchases => 'Se restaurează...';

  @override
  String get purchasesRestored => 'Achizițiile au fost restaurate cu succes';

  @override
  String get noPurchasesToRestore => 'Nu există achiziții de restaurat';

  @override
  String restoreError(String error) {
    return 'Eroare la restaurarea achizițiilor: $error';
  }

  @override
  String get subscriptionLoading => 'Se încarcă opțiunile de abonament...';

  @override
  String get subscriptionRequiredMessage =>
      'Pentru a continua să folosești aplicația, ai nevoie de un abonament sau de o înregistrare de stea validă.';

  @override
  String get subscriptionSubscribeButton => 'Abonează-te acum';

  @override
  String gateWarningMessage(int seconds) {
    return 'Previzualizarea gratuită a cerului se termină în ${seconds}s';
  }

  @override
  String get gateWarningCta => 'Vezi planurile';

  @override
  String get manageSubscription => 'Gestionează abonamentul';

  @override
  String get upgradeToPremium => 'Treci la Premium';

  @override
  String get tapToChangeLocation => 'Atinge pentru a schimba locația';

  @override
  String get currentLocation => 'Locația curentă';

  @override
  String get checkingStarRegistry => 'Se verifică registrul stelelor...';

  @override
  String get starNotYetNamed => 'Această stea nu are încă un nume';

  @override
  String get giveUniqueNameHint =>
      'Dă-i un nume unic, care va fi vizibil pe cer';

  @override
  String get nameThisStar => 'Dă un nume acestei stele';

  @override
  String get viewStarIn3D => 'Vedere 3D';

  @override
  String get allDetails => 'Toate detaliile';

  @override
  String get fewerDetails => 'Mai puține detalii';

  @override
  String get visibilityLabel => 'Vizibilitate';

  @override
  String get catalogId => 'ID catalog';

  @override
  String get atmosphereButton => 'Atmosferă';

  @override
  String get movementButton => 'Mișcare';

  @override
  String get musicTurnOff => 'Oprește muzica';

  @override
  String get musicTurnOn => 'Pornește muzica';

  @override
  String get searchPlaceholder => 'Caută o stea sau un obiect...';

  @override
  String get welcomeTitle => 'Descoperă cosmosul';

  @override
  String get onboardingExploreUniverse =>
      'Explorează cerul nopții, urmărește evenimentele cerești și găsește-ți steaua cu nume printre milioane de altele.';

  @override
  String get onboardingGetStarted => 'Începe';

  @override
  String get onboardingContinue => 'Continuă';

  @override
  String get onboardingSkip => 'Sari peste';

  @override
  String get onboardingSkipForNow => 'Sari peste deocamdată';

  @override
  String get onboardingMaybeLater => 'Poate mai târziu';

  @override
  String get onboardingRequesting => 'Se solicită...';

  @override
  String get locationAccessTitle => 'Permiți accesul la locație?';

  @override
  String get locationAccessSubtitle =>
      'Vezi cerul nopții exact așa cum apare din locul în care te afli. Folosim poziția ta pentru poziții precise ale stelelor.';

  @override
  String get locationAllowAccess => 'Continuă';

  @override
  String get locationAccuratePositions => 'Poziții precise ale stelelor';

  @override
  String get locationAccuratePositionsDesc =>
      'Vezi stelele exact așa cum apar din locația ta';

  @override
  String get locationCompassNav => 'Navigare cu busolă';

  @override
  String get locationCompassNavDesc =>
      'Îndreaptă telefonul spre cer pentru a găsi stelele';

  @override
  String get locationRiseSetTimes => 'Ore de răsărit și apus';

  @override
  String get locationRiseSetTimesDesc =>
      'Află când sunt vizibile obiectele cerești din locația ta';

  @override
  String get locationPrivacyNotice =>
      'Locația ta este folosită doar local și nu este niciodată partajată.';

  @override
  String get locationConfirmedTitle => 'Locație confirmată';

  @override
  String get locationConfirmedSubtitle =>
      'Vederea cerului va fi personalizată pentru locația ta';

  @override
  String get locationOpenSettings => 'Deschide Setările';

  @override
  String get locationGettingLocation => 'Se obține locația...';

  @override
  String get locationServicesDisabled =>
      'Serviciile de localizare sunt dezactivate. Te rugăm să le activezi în setări.';

  @override
  String get locationFailedBrowser =>
      'Locația nu a putut fi obținută. Permite accesul la locație în browser.';

  @override
  String get notificationTitle => 'Activezi notificările?';

  @override
  String get notificationSubtitle =>
      'Nu rata ploile de meteori și cele mai bune nopți pentru observarea stelelor. Îți trimitem alerte din timp, înainte să aibă loc.';

  @override
  String get notificationAllowNotifications => 'Continuă';

  @override
  String get notificationMoonPhase => 'Alerte pentru fazele Lunii';

  @override
  String get notificationMoonPhaseDesc =>
      'Află care sunt cele mai bune nopți pentru observarea stelelor';

  @override
  String get notificationCelestialEvents => 'Evenimente cerești';

  @override
  String get notificationCelestialEventsDesc =>
      'Nu rata ploile de meteori și eclipsele';

  @override
  String get notificationVisibility => 'Alerte de vizibilitate';

  @override
  String get notificationVisibilityDesc =>
      'Primești o notificare când planetele sunt cel mai bine vizibile';

  @override
  String get notificationPrivacyNotice =>
      'Poți schimba oricând setările notificărilor în aplicație.';

  @override
  String get consentTitle => 'Confidențialitate și date';

  @override
  String get consentMessage =>
      'Pentru a îmbunătăți aplicația și a ne măsura publicitatea, noi și partenerii noștri (de ex. Google) am dori să colectăm date de utilizare și să stocăm identificatori pe dispozitivul tău în scopuri de analiză, măsurare a reclamelor și reclame personalizate. Îți poți schimba alegerea oricând în setările aplicației.';

  @override
  String get consentAccept => 'Acceptă tot';

  @override
  String get consentDecline => 'Continuă fără a accepta';

  @override
  String get consentSettingsTitle => 'Analiză și reclame personalizate';

  @override
  String get consentSettingsSubtitle =>
      'Permite colectarea datelor de utilizare pentru analiză și măsurarea reclamelor';

  @override
  String get attTitle => 'Permiți urmărirea?';

  @override
  String get attSubtitle =>
      'Ajută-ne să-ți îmbunătățim călătoria cosmică. Folosim datele pentru a personaliza informațiile și a-ți sugera evenimente relevante.';

  @override
  String get attAllowTracking => 'Continuă';

  @override
  String get attDontTrack => 'Cere aplicației să nu urmărească';

  @override
  String get attImproveApp => 'Îmbunătățește aplicația';

  @override
  String get attImproveAppDesc =>
      'Ajută-ne să înțelegem cum folosești aplicația, ca s-o facem mai bună';

  @override
  String get attRelevantContent => 'Conținut relevant';

  @override
  String get attRelevantContentDesc =>
      'Vezi recomandări adaptate intereselor tale';

  @override
  String get attPrivacyMatters => 'Confidențialitatea ta contează';

  @override
  String get attPrivacyMattersDesc =>
      'Nu vindem niciodată datele tale personale către terți';

  @override
  String get attPrivacyNotice =>
      'Poți schimba oricând această setare în Setări iOS > Confidențialitate > Urmărire.';

  @override
  String get starRegTitle => 'Găsește-ți steaua';

  @override
  String get starRegSubtitle =>
      'Introdu numărul de înregistrare al stelei pentru a-ți localiza steaua cu nume pe cer';

  @override
  String get starRegFindButton => 'Găsește steaua mea';

  @override
  String get starRegNoStarYet => 'Nu am numit încă o stea';

  @override
  String get starRegNameAStar => 'Numește o stea';

  @override
  String get starRegQuestionTitle => 'Planetariul tău personal';

  @override
  String get starRegQuestionSubtitle => 'Cum vrei să începi?';

  @override
  String get starRegExploreCardTitle => 'Explorează cerul nopții';

  @override
  String get starRegExploreCardBody =>
      'Descoperă stelele, planetele și constelațiile de deasupra ta — live, oriunde te-ai afla.';

  @override
  String get starRegHaveStarCardTitle => 'Găsește-ți steaua cu nume';

  @override
  String get starRegHaveStarCardBody =>
      'Ai primit o înregistrare de stea — de exemplu cadou? Localizează-ți steaua personală pe cer.';

  @override
  String get starRegStartExploring => 'Începe explorarea';

  @override
  String get starRegHaveStar => 'Am o stea cu nume';

  @override
  String get starRegEnterNumber =>
      'Te rugăm să introduci un număr de înregistrare';

  @override
  String get starRegInvalidFormat =>
      'Format invalid. Folosește: XXXX-XXXXX-XXXXXXXX';

  @override
  String get starRegNotFound =>
      'Steaua nu a fost găsită. Verifică numărul de înregistrare.';

  @override
  String get starRegSearchFailed => 'Căutarea a eșuat. Încearcă din nou.';

  @override
  String starRegRemoved(String reason) {
    return '$reason';
  }

  @override
  String get scanCertificate => 'Scanează certificatul';

  @override
  String get scanningCertificate => 'Se scanează certificatul...';

  @override
  String get pointCameraAtCertificate => 'Îndreaptă camera spre certificat';

  @override
  String get registrationNumberWillBeDetected =>
      'Numărul de înregistrare va fi detectat automat';

  @override
  String get registrationNumberFound => 'Număr găsit';

  @override
  String get searchForThisNumber => 'Cauți acest număr de înregistrare?';

  @override
  String get scanAgain => 'Scanează din nou';

  @override
  String get searchStar => 'Caută steaua';

  @override
  String get enterManually => 'Introdu manual';

  @override
  String get enterRegistrationNumber => 'Introdu numărul de înregistrare';

  @override
  String get registrationNumberHint => 'de ex. 1234-56789-1234567';

  @override
  String get noRegistrationNumberFound =>
      'Nu a fost găsit niciun număr de înregistrare. Încearcă din nou sau introdu-l manual.';

  @override
  String get couldNotCaptureImage =>
      'Imaginea nu a putut fi capturată. Te rugăm să încerci din nou.';

  @override
  String get showStarPath => 'Arată traseul de 24h';

  @override
  String get hideStarPath => 'Ascunde traseul de 24h';

  @override
  String get loaderQuote1 => 'Fereastra ta personală către cosmos';

  @override
  String get loaderQuote2 =>
      'Fiecare stea poartă un nume care așteaptă să fie dăruit';

  @override
  String get loaderQuote3 =>
      'Cerul de deasupra ta, cartografiat și în așteptare';

  @override
  String get loaderQuote4 =>
      'Un nume gravat în lumină, al tău pentru totdeauna';

  @override
  String get loaderQuote5 => 'Milioane de stele — una îți aparține';

  @override
  String get loaderQuote6 =>
      'Acolo unde lumina străveche îți întâlnește privirea';

  @override
  String get loaderQuote7 => 'Universul își amintește fiecare nume';

  @override
  String get loaderQuote8 => 'Privește în sus. Găsește-ți locul printre stele.';

  @override
  String get loaderStatus1 => 'Îți localizăm coordonatele';

  @override
  String get loaderStatus2 => 'Cartografiem sfera cerească';

  @override
  String get loaderStatus3 => 'Trasăm constelațiile vizibile';

  @override
  String get loaderStatus4 => 'Calculăm pozițiile stelelor';

  @override
  String get loaderStatus5 => 'Îți pregătim cerul nopții';

  @override
  String get visibilityCalculating => 'Se calculează vizibilitatea...';

  @override
  String get visibilityVisibleNow => 'Vizibilă acum';

  @override
  String get visibilityTonight => 'Diseară';

  @override
  String get visibilityVisible => 'vizibilă';

  @override
  String get visibilitySince => 'DIN';

  @override
  String get visibilityFrom => 'DE LA';

  @override
  String get visibilityUntil => 'PÂNĂ LA';

  @override
  String get notificationAlertTitle => 'Alertă de vizibilitate';

  @override
  String get notificationAlertSubtitle =>
      'Primește o notificare când steaua răsare';

  @override
  String get notificationAlertSubtitlePlanet =>
      'Primește o notificare când planeta răsare';

  @override
  String get notificationAlertSubtitleObject =>
      'Primește o notificare când obiectul răsare';

  @override
  String get visibilityStatusNeverVisible => 'Niciodată vizibilă';

  @override
  String get visibilityStatusVisibleNow => 'Vizibilă acum';

  @override
  String get visibilityStatusWaitForDark => 'Așteaptă întunericul';

  @override
  String get visibilityStatusBelowHorizon => 'Sub orizont';

  @override
  String get visibilityNow => 'Acum';

  @override
  String visibilityStatusTonight(String time) {
    return 'Diseară $time';
  }

  @override
  String visibilityStatusTomorrow(String time) {
    return 'Mâine $time';
  }

  @override
  String visibilityStatusInDays(int days, int hours) {
    return '${days}z ${hours}h';
  }

  @override
  String get legal => 'Informații legale';

  @override
  String get legalSubtitle =>
      'Condiții de utilizare și Politica de confidențialitate';

  @override
  String get termsOfUse => 'Condiții de utilizare';

  @override
  String get privacyPolicy => 'Politica de confidențialitate';

  @override
  String get ok => 'OK';

  @override
  String get scannerNotAvailable => 'Scanerul nu este disponibil';

  @override
  String get scannerNotAvailableOnWeb =>
      'Scanerul de certificate necesită o cameră și este disponibil doar în aplicația mobilă. Te rugăm să introduci numărul de înregistrare manual.';

  @override
  String get skyPreviewTitle => 'Cerul nopții deasupra ta';

  @override
  String skyPreviewTitleWithLocation(String locationName) {
    return 'Cerul nopții peste $locationName';
  }

  @override
  String get calculateNightSky => 'Calculează cerul nopții';

  @override
  String get skyPreviewCalculating => 'Îți calculăm cerul nopții';

  @override
  String skyPreviewCalculatingWithLocation(String locationName) {
    return 'Calculăm cerul nopții peste $locationName';
  }

  @override
  String get skyPreviewHint => 'Atinge o stea pentru a o descoperi';

  @override
  String get skyPreviewContinue => 'Continuă';

  @override
  String get signInTitle => 'Conectează-te';

  @override
  String get signInSubtitle => 'Salvează-ți stelele pe toate dispozitivele';

  @override
  String get signInCreateAccount => 'Creează cont';

  @override
  String get signInWelcomeBack => 'Bine ai revenit';

  @override
  String get signInWithGoogle => 'Continuă cu Google';

  @override
  String get signInWithApple => 'Continuă cu Apple';

  @override
  String get signInWithEmail => 'Continuă cu e-mail';

  @override
  String get signInOr => 'sau';

  @override
  String get signInEmail => 'E-mail';

  @override
  String get signInPassword => 'Parolă';

  @override
  String get signInForgotPassword => 'Ai uitat parola?';

  @override
  String get signInSignIn => 'Conectează-te';

  @override
  String get signInAlreadyHaveAccount => 'Ai deja un cont?';

  @override
  String get signInNoAccount => 'Nu ai cont?';

  @override
  String get signInBackToOptions => 'Toate opțiunile de conectare';

  @override
  String get signInEmailOptIn =>
      'Vreau să primesc sfaturi pentru observarea stelelor, noutăți despre funcții și oferte speciale';

  @override
  String get signInSkip => 'Continuă fără cont';

  @override
  String get starRemovedFromRegistryTitle => 'Stea eliminată din registru';

  @override
  String starRemovedFromRegistryMessage(String name) {
    return '„$name” nu mai figurează în registrul stelelor, așa că numele înregistrat nu mai este afișat pe cer.';
  }

  @override
  String get starRemovedFromRegistryHint =>
      'Poți păstra steaua în Stelele mele sau o poți glisa pentru a o șterge.';

  @override
  String get starRemovedFromRegistryBadge => 'Eliminată din registru';

  @override
  String starRemovalReason(String reason) {
    return 'Motiv: $reason';
  }

  @override
  String get binaryPairTitle => 'Pereche de stele binare';

  @override
  String get binaryPairStarA => 'Steaua A';

  @override
  String get binaryPairStarB => 'Steaua B';

  @override
  String get binaryPairSeparation => 'Distanță';

  @override
  String get binaryPairTwoNames => 'Două stele, două nume';
}

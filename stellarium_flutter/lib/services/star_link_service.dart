import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Links that open the app on a star.
///
/// The website links to `https://star-register-app.web.app/open?rn=<number>`.
/// With the app installed, iOS (universal link) and Android (app link) hand
/// that URL to the app instead of the browser; without it, the page behind the
/// URL sends the visitor to the store.
///
/// The registration number waits in [pending] until a screen that can show the
/// star takes it: the Find Your Star step looks it up like a typed number, and
/// the sky view searches for it when it is already open.
class StarLinkService {
  StarLinkService._();

  static final StarLinkService instance = StarLinkService._();

  /// Host of the links the app claims (see AndroidManifest.xml and
  /// Runner.entitlements). The web version of the app lives here too and reads
  /// the same `rn` parameter.
  static const String linkHost = 'star-register-app.web.app';

  /// Registration number from the latest link, until a screen calls [take].
  final ValueNotifier<String?> pending = ValueNotifier<String?>(null);

  StreamSubscription<Uri>? _subscription;

  /// Start listening for links. The stream also delivers the link that
  /// launched the app, so there is no separate "initial link" lookup.
  void initialize() {
    if (kIsWeb || _subscription != null) return;
    _subscription = AppLinks().uriLinkStream.listen(
      handleUri,
      onError: (Object error) => debugPrint('StarLinkService: $error'),
    );
  }

  /// Keep the registration number of [uri], if it carries one.
  @visibleForTesting
  void handleUri(Uri uri) {
    final number = registrationNumberFromUri(uri);
    debugPrint('StarLinkService: link $uri -> ${number ?? 'no star'}');
    if (number != null) pending.value = number;
  }

  /// Hand the waiting registration number to the caller, once.
  String? take() {
    final number = pending.value;
    pending.value = null;
    return number;
  }

  /// The registration number in a star link, or null for any other URL.
  ///
  /// Accepts `rn` (the parameter the web version already uses) and `star` on
  /// any path of [linkHost]. Anything that does not look like a registration
  /// number is dropped rather than searched for.
  static String? registrationNumberFromUri(Uri uri) {
    if (uri.scheme != 'https' || uri.host.toLowerCase() != linkHost) {
      return null;
    }
    final value =
        (uri.queryParameters['rn'] ?? uri.queryParameters['star'])?.trim();
    if (value == null) return null;
    final looksLikeNumber =
        RegExp(r'^[A-Za-z0-9][A-Za-z0-9-]{2,39}$').hasMatch(value) &&
            RegExp(r'\d').hasMatch(value);
    return looksLikeNumber ? value : null;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:Night_Sky_Guide/services/star_link_service.dart';

void main() {
  group('StarLinkService.registrationNumberFromUri', () {
    String? parse(String url) =>
        StarLinkService.registrationNumberFromUri(Uri.parse(url));

    test('reads the number from the website link', () {
      expect(
        parse('https://star-register-app.web.app/open?rn=13375-8293-1154068'),
        '13375-8293-1154068',
      );
    });

    test('reads it on any path, as the web version does', () {
      expect(
        parse('https://star-register-app.web.app/?rn=4218-54467-5146661'),
        '4218-54467-5146661',
      );
    });

    test('accepts the star parameter and alphanumeric numbers', () {
      expect(
        parse('https://star-register-app.web.app/open?star=72BB9B7D3'),
        '72BB9B7D3',
      );
    });

    test('trims whitespace and ignores unrelated parameters', () {
      expect(
        parse(
          'https://star-register-app.web.app/open?utm_source=shop&rn=%2013375-8293-1154068%20',
        ),
        '13375-8293-1154068',
      );
    });

    test('ignores links to other hosts and schemes', () {
      expect(
        parse('https://www.star-registration.com/open?rn=13375-8293-1154068'),
        isNull,
      );
      expect(
        parse('http://star-register-app.web.app/open?rn=13375-8293-1154068'),
        isNull,
      );
    });

    test('ignores links without a usable number', () {
      expect(parse('https://star-register-app.web.app/open'), isNull);
      expect(parse('https://star-register-app.web.app/open?rn='), isNull);
      expect(parse('https://star-register-app.web.app/open?rn=Polaris'), isNull);
      expect(
        parse('https://star-register-app.web.app/open?rn=1%3Cscript%3E'),
        isNull,
      );
      expect(
        parse('https://star-register-app.web.app/open?rn=${'1' * 60}'),
        isNull,
      );
    });
  });

  group('StarLinkService pending number', () {
    test('a star link waits until it is taken, once', () {
      final service = StarLinkService.instance;
      var notifications = 0;
      void listener() => notifications++;
      service.pending.addListener(listener);
      addTearDown(() => service.pending.removeListener(listener));

      service.handleUri(
        Uri.parse('https://star-register-app.web.app/open?rn=13375-8293-1154068'),
      );
      expect(notifications, 1);
      expect(service.take(), '13375-8293-1154068');
      expect(service.take(), isNull);
    });

    test('other links leave nothing waiting', () {
      final service = StarLinkService.instance;
      service.handleUri(Uri.parse('https://star-register-app.web.app/'));
      expect(service.pending.value, isNull);
    });
  });
}

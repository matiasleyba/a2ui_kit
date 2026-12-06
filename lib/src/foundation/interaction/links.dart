import 'package:a2ui_kit/src/catalog_options.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/foundation/url/whatwg_url.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';

final RegExp _safeUrl = RegExp('^(https?:|mailto:)', caseSensitive: false);

/// Enter activates a focused link or button, whatever the app's shortcuts.
const Map<ShortcutActivator, Intent> activateShortcuts = {
  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
};

/// The trimmed [url] when it is an http, https or mailto URL, else null:
/// CopilotKit's `safeHref`.
String? safeHref(String? url) {
  if (url == null) return null;
  final trimmed = url.trim();
  return _safeUrl.hasMatch(trimmed) ? trimmed : null;
}

/// The host name of [url], with `https://` assumed when it has no scheme:
/// CopilotKit's `hostOf` (url.ts). Null when the text is not a URL (`new
/// URL` throws, as for `http://`); a URL with no host (`file:///a`) gives
/// `""`, as `URL.hostname` does.
String? hostOf(String url) =>
    WhatwgUrl.parse(url.contains('://') ? url : 'https://$url')?.hostname;

/// The URL of the favicon of [host], from Google's favicon service:
/// CopilotKit's `faviconSrc` (url.ts).
String faviconSrc(String host) =>
    'https://www.google.com/s2/favicons?domain=${Uri.encodeComponent(host)}&sz=64';

/// The favicon of [host] from [faviconSrc], 16px square with 3px corners:
/// CopilotKit's `FaviconImage` (composites.tsx:68-78), shared by LinkCard
/// and Citation. An empty box of the same size while it loads or when it
/// fails.
class FaviconImage extends StatelessWidget {
  /// The favicon of [host].
  const FaviconImage({required this.host, super.key});

  /// The host name whose favicon is shown.
  final String host;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Image.network(
      faviconSrc(host),
      width: 16,
      height: 16,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (context, error, stackTrace) =>
          const SizedBox(width: 16, height: 16),
    ),
  );
}

/// Opens [href] if it is safe, through the catalog's [A2uiOpenUrl] or else
/// `url_launcher` (a new tab on the web).
Future<void> openSafeUrl(BuildContext context, String href) async {
  final safe = safeHref(href);
  if (safe == null) return;
  final uri = Uri.tryParse(safe);
  if (uri == null) return;
  final onOpenUrl = A2uiKitScope.maybeOf(context)?.options.onOpenUrl;
  if (onOpenUrl != null) {
    await onOpenUrl(uri);
    return;
  }
  await launchDefault(uri);
}

/// Opens a contact row's [href]: an http, https or mailto URL as
/// [openSafeUrl] does, or a `tel:` URL CopilotKit writes itself from a
/// phone number (the ProfileCard, `tel:${phone.replace(/[^+\d]/g, "")}`),
/// through the catalog's [A2uiOpenUrl] or else `url_launcher`. Anything
/// else does nothing.
Future<void> openContactUrl(BuildContext context, String href) async {
  final trimmed = href.trim();
  if (!_telUrl.hasMatch(trimmed)) {
    await openSafeUrl(context, trimmed);
    return;
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return;
  final onOpenUrl = A2uiKitScope.maybeOf(context)?.options.onOpenUrl;
  if (onOpenUrl != null) {
    await onOpenUrl(uri);
    return;
  }
  await launchDefault(uri);
}

/// A `tel:` URL of a phone number as CopilotKit writes one: digits and a
/// leading plus only.
final RegExp _telUrl = RegExp(r'^tel:\+?\d+$', caseSensitive: false);

/// Opens [uri] with `url_launcher`: in a new tab on the web, in the
/// browser or mail app elsewhere.
Future<void> launchDefault(Uri uri) async {
  await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}

/// Opens [href] as written, as [launchDefault] opens a `Uri`: a URL that a
/// Dart `Uri` would write otherwise (a backslash in its query) reaches the
/// platform unchanged, as CopilotKit's `window.open(href)` gets it.
Future<void> launchDefaultHref(String href) async {
  await launchUrlString(
    href,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}

// PORT STATUS: confidence=high todos=0 upstream=packages/shared/src/generative-ui/standard/url.ts

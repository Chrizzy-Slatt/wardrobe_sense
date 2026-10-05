import '../config/app_config.dart';

/// Normalizes image URLs so they are always reachable from the mobile device,
/// whether testing via USB reverse proxy (127.0.0.1), Emulator (10.0.2.2),
/// Wi-Fi LAN IP (192.168.x.x), or loading external CDNs (Unsplash/Cloudinary).
String? resolveImageUrl(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final url = rawUrl.trim();

  // 1. External CDN or Cloud storage URLs
  if ((url.startsWith('http://') || url.startsWith('https://')) &&
      !url.contains('localhost') &&
      !url.contains('127.0.0.1') &&
      !url.contains('10.0.2.2')) {
    return url;
  }

  // 2. Derive base host from AppConfig.current.apiBaseUrl
  final apiUri = Uri.tryParse(AppConfig.current.apiBaseUrl);
  if (apiUri == null) return url;

  final portPart = apiUri.hasPort ? ':${apiUri.port}' : '';
  final hostBase = '${apiUri.scheme}://${apiUri.host}$portPart';

  // 3. Rewrite localhost / loopback addresses to current configured API host
  if (url.startsWith('http://localhost:3000') ||
      url.startsWith('http://127.0.0.1:3000') ||
      url.startsWith('http://10.0.2.2:3000')) {
    final parsed = Uri.parse(url);
    final query = parsed.hasQuery ? '?${parsed.query}' : '';
    return '$hostBase${parsed.path}$query';
  }

  // 4. Handle relative paths like '/uploads/...' or 'uploads/...'
  if (url.startsWith('/')) {
    return '$hostBase$url';
  }

  return '$hostBase/$url';
}

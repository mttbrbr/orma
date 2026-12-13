import 'dart:async';
import 'dart:io' show Platform;

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'gps_sample.dart';

/// Testi della notifica del foreground service (Android).
typedef ForegroundTexts = ({String title, String text, String channel});

/// Sorgente di fix GPS. Astratta per poterla simulare nei test.
abstract interface class LocationSource {
  /// Fix ad alta precisione. Con [background] la registrazione continua a
  /// schermo spento (foreground service su Android, background updates su iOS).
  Stream<GpsSample> samples({required bool background, ForegroundTexts? texts});
}

class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  @override
  Stream<GpsSample> samples({required bool background, ForegroundTexts? texts}) {
    final LocationSettings settings;
    if (Platform.isAndroid) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 1),
        // Quota sul livello del mare (Android 14+), non sull'ellissoide.
        useMSLAltitude: true,
        foregroundNotificationConfig: background && texts != null
            ? ForegroundNotificationConfig(
                notificationTitle: texts.title,
                notificationText: texts.text,
                notificationChannelName: texts.channel,
                notificationIcon: const AndroidResource(
                  name: 'ic_stat_orma',
                  defType: 'drawable',
                ),
                enableWakeLock: true,
                setOngoing: true,
              )
            : null,
      );
    } else if (Platform.isIOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: background,
        showBackgroundLocationIndicator: background,
      );
    } else {
      settings = const LocationSettings(accuracy: LocationAccuracy.best);
    }
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => GpsSample(
        time: p.timestamp,
        lat: p.latitude,
        lng: p.longitude,
        accuracy: p.accuracy,
        altitude: p.hasAltitude ? p.altitude : null,
        speed: p.speed,
        speedAccuracy: p.speedAccuracy,
      ),
    );
  }
}

enum LocationAccess { granted, serviceDisabled, denied, deniedForever }

/// Permessi necessari alla registrazione.
///
/// Basta "Mentre usi l'app": il foreground service (Android) e i
/// background updates (iOS) partono con l'app aperta e continuano a
/// schermo spento senza il permesso "Sempre".
abstract final class LocationPermissions {
  static Future<LocationAccess> ensure() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return switch (p) {
      LocationPermission.always || LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  /// Android 13+: senza questo permesso la notifica del servizio non si
  /// vede (la registrazione funziona comunque).
  static Future<void> ensureNotifications() async {
    if (!Platform.isAndroid) return;
    final status = await ph.Permission.notification.status;
    if (status.isDenied) await ph.Permission.notification.request();
  }

  static Future<bool> isIgnoringBatteryOptimizations() async =>
      !Platform.isAndroid || await ph.Permission.ignoreBatteryOptimizations.isGranted;

  /// Chiede di escludere Orma dall'ottimizzazione batteria (Android).
  static Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    return (await ph.Permission.ignoreBatteryOptimizations.request()).isGranted;
  }

  static Future<bool> openAppSettings() => Geolocator.openAppSettings();

  static Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

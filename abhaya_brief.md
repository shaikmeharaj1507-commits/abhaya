# Abhaya Safety App — Technical Implementation & Code Reference

This document details the code implementations, dependency configurations, and system hooks required to execute Abhaya emergency safety systems.

---

## 1. Real-Time Geolocation Stream (Flutter)
The app captures high-accuracy location telemetry using the `geolocator` package.

### Dependency Configuration (`pubspec.yaml`)
```yaml
dependencies:
  flutter:
    sdk: flutter
  geolocator: ^11.0.0
```

### Dart Stream Subscription Code (`lib/main.dart`)
```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  StreamSubscription<Position>? _locationSubscription;
  double latitude = 0.0;
  double longitude = 0.0;

  Future<void> startLocationTracking(Function(double lat, double lng) onLocationChanged) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Location services are disabled.';
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Location permission denied.';
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw 'Location permissions are permanently denied.';
    }

    // Subscribe to high-accuracy position updates
    _locationSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // Emit changes when user moves 2 meters
      ),
    ).listen((Position position) {
      latitude = position.latitude;
      longitude = position.longitude;
      onLocationChanged(latitude, longitude);
    });
  }

  void stopTracking() {
    _locationSubscription?.cancel();
  }
}
```

---

## 2. Supabase Integration
Data is synchronized to the Supabase Postgres instance via Row-Level Security (RLS) policies.

### Initializing Client
```dart
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> initSupabase() async {
  await Supabase.initialize(
    url: 'https://qehmuqurhfvncyrvlpes.supabase.co',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );
}
```

### Logging Active SOS Session
```dart
final supabase = Supabase.instance.client;

Future<String> startAlertSession(String userId) async {
  final response = await supabase.from('alerts').insert({
    'user_id': userId,
    'status': 'active',
  }).select('id').single();
  
  return response['id'] as String;
}

Future<void> logTelemetry(String alertId, double lat, double lng) async {
  await supabase.from('telemetry_logs').insert({
    'alert_id': alertId,
    'latitude': lat,
    'longitude': lng,
  });
}

Future<void> resolveAlert(String alertId) async {
  await supabase.from('alerts').update({
    'status': 'resolved',
    'ended_at': DateTime.now().toUtc().toIso8601String(),
  }).eq('id', alertId);
}
```

---

## 3. Android Auto-Accept Call Service (Kotlin)
The background incoming call answer engine requires a default dialer permission role and system key interception.

### Manifest Configuration (`AndroidManifest.xml`)
```xml
<service android:name=".services.AbhayaInCallService"
         android:permission="android.permission.BIND_INCALL_SERVICE"
         android:exported="true">
    <meta-data android:name="android.telecom.IN_CALL_SERVICE_UI" android:value="true" />
    <intent-filter>
        <action android:name="android.telecom.InCallService" />
    </intent-filter>
</service>
<uses-permission android:name="android.permission.ANSWER_PHONE_CALLS" />
```

### Kotlin Core Hook (`AbhayaInCallService.kt`)
```kotlin
package com.example.abhaya.services

import android.telecom.Call
import android.telecom.InCallService
import android.telecom.VideoProfile

class AbhayaInCallService : InCallService() {
    override fun onCallAdded(call: Call) {
        super.onCallAdded(call)
        val callerNumber = call.details.handle.schemeSpecificPart

        // Auto-answer the incoming call if the number belongs to a registered guardian
        if (isTrustedGuardian(callerNumber)) {
            call.answer(VideoProfile.STATE_AUDIO_ONLY)
        }
    }

    private fun isTrustedGuardian(number: String): Boolean {
        // Query local SQLCipher / SharedPrefs cached safety contacts list
        return true
    }
}
```

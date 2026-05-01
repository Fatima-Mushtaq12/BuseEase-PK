import 'package:flutter/material.dart';
import 'dart:js_interop';

@JS('google.maps.importLibrary')
external JSPromise<JSObject> importLibrary(JSString libraryName);

@JS('window.google')
external JSObject? get google;

class MapWrapper extends StatefulWidget {
  final Widget child;
  const MapWrapper({super.key, required this.child});

  @override
  State<MapWrapper> createState() => _MapWrapperState();
}

class _MapWrapperState extends State<MapWrapper> {
  bool _isGoogleMapsLoaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkGoogleMaps();
  }

  Future<void> _checkGoogleMaps() async {
    try {
      // Check if google and google.maps are available
      if (google != null) {
        setState(() {
          _isGoogleMapsLoaded = true;
        });
      } else {
        // Wait a bit and retry (or rely on the script tag in index.html to finish)
        int retries = 0;
        while (google == null && retries < 10) {
          await Future.delayed(const Duration(milliseconds: 500));
          retries++;
        }
        
        if (google != null) {
          setState(() {
            _isGoogleMapsLoaded = true;
          });
        } else {
          setState(() {
            _error = "Google Maps SDK failed to load. Please check your internet connection.";
          });
        }
      }
    } catch (e) {
      setState(() {
        _error = "Error initializing Google Maps: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
    }

    if (!_isGoogleMapsLoaded) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF008BA3)), // AppTheme.primaryColor
            SizedBox(height: 16),
            Text("Initializing Map..."),
          ],
        ),
      );
    }

    return widget.child;
  }
}

import 'dart:js_interop';

@JS('performance.now')
external double _now();

/// web/index.html starts the opening as soon as the page appears, so Flutter
/// can carry on at the same point.
Duration get pageAge => Duration(milliseconds: _now().round());

import 'dart:js_interop';

@JS('open')
external JSObject? _open(String address, String target, String features);

@JS('screen.availWidth')
external int get _width;

@JS('screen.availHeight')
external int get _height;

/// Phones open a tab instead, because they have no small windows.
bool openPopup(Uri address) {
  const width = 480;
  final height = _height < 820 ? _height : 820;
  return _open(
        '$address',
        'arta-popup',
        'popup,width=$width,height=$height,'
            'left=${(_width - width) ~/ 2},top=${(_height - height) ~/ 2}',
      ) !=
      null;
}

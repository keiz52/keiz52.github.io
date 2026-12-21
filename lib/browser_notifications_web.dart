import 'dart:js_interop';

@JS('authNotificationPermission')
external JSString _permission();

@JS('authRequestNotificationPermission')
external JSPromise<JSString> _requestPermission();

@JS('authShowNotification')
external void _show(JSString title, JSString body);

String get permission {
  try {
    return _permission().toDart;
  } catch (_) {
    return 'unsupported';
  }
}

Future<String> requestPermission() async {
  try {
    return (await _requestPermission().toDart).toDart;
  } catch (_) {
    return 'unsupported';
  }
}

void show(String title, String body) {
  try {
    _show(title.toJS, body.toJS);
  } catch (_) {}
}

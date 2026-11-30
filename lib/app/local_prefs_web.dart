import 'dart:js_interop';

@JS('localStorage')
external _WebStorage? get _localStorage;

extension type _WebStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

String? readLocalPref(String key) {
  try {
    return _localStorage?.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeLocalPref(String key, String value) {
  try {
    _localStorage?.setItem(key, value);
  } catch (_) {}
}

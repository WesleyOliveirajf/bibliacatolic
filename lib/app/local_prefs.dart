import 'local_prefs_stub.dart'
    if (dart.library.js_interop) 'local_prefs_web.dart'
    as impl;

String? readLocalPref(String key) => impl.readLocalPref(key);

void writeLocalPref(String key, String value) =>
    impl.writeLocalPref(key, value);

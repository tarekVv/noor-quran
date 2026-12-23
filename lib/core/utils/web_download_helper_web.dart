import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('document')
external JSObject get _document;

@JS('window')
external JSObject get _window;

bool triggerApkDownloadImpl(String url, String fileName) {
  try {
    final anchor = _document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
    anchor.setProperty('href'.toJS, url.toJS);
    anchor.setProperty('download'.toJS, fileName.toJS);
    anchor.setProperty('rel'.toJS, 'noopener noreferrer'.toJS);
    anchor.setProperty('target'.toJS, '_blank'.toJS);
    final body = _document.getProperty<JSObject?>('body'.toJS);
    if (body != null) {
      body.callMethod<JSObject>('appendChild'.toJS, anchor);
      anchor.callMethod<JSAny?>('click'.toJS);
      anchor.callMethod<JSAny?>('remove'.toJS);
      return true;
    }
  } catch (_) {
    // Fall through to window.open.
  }
  try {
    _window.callMethod<JSAny?>(
      'open'.toJS,
      url.toJS,
      '_blank'.toJS,
      'noopener,noreferrer'.toJS,
    );
    return true;
  } catch (_) {
    return false;
  }
}

bool openDownloadPageImpl(String path) {
  try {
    _window.callMethod<JSAny?>(
      'open'.toJS,
      path.toJS,
      '_blank'.toJS,
      'noopener,noreferrer'.toJS,
    );
    return true;
  } catch (_) {
    return false;
  }
}

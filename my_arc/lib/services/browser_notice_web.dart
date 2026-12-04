import 'dart:js_interop';

@JS('myArcNotifySupported')
external JSBoolean get _supported;
@JS('myArcNotifyPermission')
external JSPromise<JSString> _request();
@JS('myArcNotify')
external JSPromise<JSBoolean> _show(
    JSString title, JSString body, JSString payload);
@JS('myArcTakeActions')
external JSPromise<JSString> _actions(JSString userId);
@JS('myArcAckAction')
external JSPromise<JSAny?> _ack(JSString receipt);

class BrowserNotice {
  static bool get supported {
    try {
      return _supported.toDart;
    } on Object {
      return false;
    }
  }

  static Future<bool> request() async {
    if (!supported) return false;
    try {
      return (await _request().toDart).toDart == 'granted';
    } on Object {
      return false;
    }
  }

  static Future<bool> show(String title, String body, String payload) async {
    if (!supported) return false;
    try {
      return (await _show(title.toJS, body.toJS, payload.toJS).toDart).toDart;
    } on Object {
      return false;
    }
  }

  static Future<String> takeActions(String userId) async {
    try {
      return (await _actions(userId.toJS).toDart).toDart;
    } on Object {
      return '[]';
    }
  }

  static Future<void> acknowledge(String receipt) async {
    try {
      await _ack(receipt.toJS).toDart;
    } on Object {/* retry on next poll */}
  }
}

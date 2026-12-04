class BrowserNotice {
  static bool get supported => false;
  static Future<bool> request() async => false;
  static Future<bool> show(String title, String body, String payload) async =>
      false;
  static Future<String> takeActions(String userId) async => '[]';
  static Future<void> acknowledge(String receipt) async {}
}

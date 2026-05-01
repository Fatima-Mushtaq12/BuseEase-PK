// Stub for js_util to allow non-web builds
class JsUtilStub {
  static dynamic callMethod(dynamic o, String m, List<dynamic> args) => throw UnimplementedError();
  static dynamic get globalThis => throw UnimplementedError();
  static Future<dynamic> promiseToFuture(dynamic promise) => throw UnimplementedError();
  static dynamic dartify(dynamic o) => throw UnimplementedError();
}

dynamic callMethod(dynamic o, String m, List<dynamic> args) => throw UnimplementedError();
dynamic get globalThis => throw UnimplementedError();
Future<dynamic> promiseToFuture(dynamic promise) => throw UnimplementedError();
dynamic dartify(dynamic o) => throw UnimplementedError();

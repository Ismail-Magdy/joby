/// How the in-memory stand-in behaves in a test.
class FakeConfig {
  const FakeConfig({this.mockState = '', this.mockDelay = Duration.zero});

  /// `empty` or `error`.
  final String mockState;
  final Duration mockDelay;
}

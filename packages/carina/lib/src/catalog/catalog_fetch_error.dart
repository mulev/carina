/// The ending one failed request got.
///
/// One subtype per ending. A surface switches on the subtypes to choose its
/// sentence and its way out; a raw exception string is never shown.
sealed class CatalogFetchError implements Exception {
  /// Names the address whose request ended this way.
  const CatalogFetchError(this.url);

  /// The address whose request failed.
  final String url;

  /// The machine that answered, for the sentence that has to name it.
  String get host => Uri.parse(url).host;

  /// The one place a status code becomes an ending.
  ///
  /// 429 counts as busy: "too many requests" is the source asking for a pause,
  /// which is what "busy right now" says. Any other non-200 is a refusal,
  /// because the source answered and would not open what was asked for. A
  /// redirect never reaches here — a transport follows them, and a loop raises
  /// the network ending.
  static CatalogFetchError fromStatus(int statusCode, String url) =>
      switch (statusCode) {
        401 => CatalogSignInRequiredError(url),
        404 || 410 => CatalogGoneError(url),
        429 || >= 500 => CatalogBusyError(url),
        _ => CatalogRefusedError(url),
      };
}

/// 5xx or 429 — the source answered, and it is busy.
final class CatalogBusyError extends CatalogFetchError {
  /// Names the address the source was busy for.
  const CatalogBusyError(super.url);
}

/// 403, or any other non-200: the source refused this one address.
final class CatalogRefusedError extends CatalogFetchError {
  /// Names the address the source refused.
  const CatalogRefusedError(super.url);
}

/// 404 or 410 — the address is gone, so the front page is the way back.
final class CatalogGoneError extends CatalogFetchError {
  /// Names the address that is gone.
  const CatalogGoneError(super.url);
}

/// 401 — the source wants credentials this app cannot yet collect.
final class CatalogSignInRequiredError extends CatalogFetchError {
  /// Names the address that wants a sign-in.
  const CatalogSignInRequiredError(super.url);
}

/// A 200 whose body is not a response this dialect can read.
final class CatalogUnreadableResponseError extends CatalogFetchError {
  /// Names the address whose body would not read.
  const CatalogUnreadableResponseError(super.url);
}

/// Nothing was reached at all — socket, name lookup, timeout.
final class CatalogNetworkError extends CatalogFetchError {
  /// Names the address nothing answered for.
  const CatalogNetworkError(super.url);
}

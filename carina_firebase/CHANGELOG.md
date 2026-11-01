# Changelog

## 0.1.0

- First release. The four Firebase-backed observability adapters —
  Crashlytics, Performance, Analytics and Remote Config — and
  `registerFirebaseObservability`, which brings Firebase up behind carina's
  guarded bootstrap. They were `package:carina/observability_firebase.dart`
  until carina 0.1.0; moving them here keeps the five Firebase plugins out of
  every app that depends on carina.

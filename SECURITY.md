# Security Policy

## Supported Versions

Carina is pre-1.0. Only the latest version published on
[pub.dev](https://pub.dev/packages/carina) is supported; fixes land there and
are not backported.

## Reporting a Vulnerability

Report privately — never in a public issue or discussion.

1. Preferred: use GitHub's **Report a vulnerability** button on the
   [Security tab](https://github.com/mulev/carina/security/advisories) of this
   repository. It opens a private advisory only the maintainers can read.
2. Fallback, if that page is unavailable to you: email m.mulev@gmail.com with
   "carina security" in the subject.

Please include the affected version, a reproduction, and the impact you
believe it has.

You will get an acknowledgement within 72 hours. Once the report is confirmed,
you will hear what the fix is and when it ships, and you will be credited in
the advisory unless you ask otherwise.

## Scope

Carina ships framework code and no business rules. A vulnerability in a
consuming application's own item kinds, entitlement predicate, service
implementations or backend is that application's to fix, not carina's — carina
takes those as injected contracts and never defines them.

In scope: anything in `lib/` that mishandles data an application passes in,
leaks it, or lets a caller escape a contract carina documents.

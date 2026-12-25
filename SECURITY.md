# Security Policy

## Reporting a Vulnerability

Please report security issues **privately**. Do not open a public issue or pull request.

- Preferred: open a private advisory through GitHub Private Vulnerability Reporting at
  <https://github.com/conduit-dart/conduit/security/advisories/new>.
- Fallback: email `j4qfrost@gmail.com`.

Include the affected package(s) and version, a description of the impact, and a minimal
reproduction if you have one. Expect an acknowledgement within about 5 business days
(best-effort; small maintainer team). We prefer coordinated disclosure on a timeline agreed
with the reporter, and we credit reporters in the advisory unless you ask us not to.

## Supported Versions

All `conduit*` packages are released together at the same version. Security fixes land on
`master` and ship in a new release of the current major version.

| Version | Supported |
| ------- | --------- |
| 8.x     | ✅ |
| < 8.0   | ❌ (upgrade; see `docs/migration/`) |

## Scope

Conduit is a server framework, so most reports are about what an application built on it
exposes by default.

**In scope** (please report):
- Anything reachable by an unauthenticated client of a Conduit application: injection (SQL,
  Cypher, header), path traversal (for example through `FileController`), SSRF, request
  smuggling, denial of service that a single client can trigger cheaply, missing authorization
  in framework-provided controllers.
- OAuth 2.0 server defects in `AuthServer`, `AuthController`, `AuthRedirectController`,
  `Authorizer` and `ManagedAuthDelegate`: token or code leakage, replay, scope escalation,
  credential handling, timing side channels.
- Defaults that expose data: schema derivation (`conduit_graphql`), serialization of
  `ManagedObject`s, error responses and logs that include secrets.
- Code generated into applications by `conduit create` templates.
- The `conduit` CLI acting on untrusted project input, and the repository's CI and release
  workflows (`.github/workflows/`, including the AI pipeline).

**Out of scope:**
- Vulnerabilities in third-party dependencies or the Dart SDK. Report those upstream; we bump
  the dependency once a fix exists.
- Issues that require a malicious application developer, or a misconfiguration in the
  application or its host (for example binding a test database to a public interface).
- Correctness bugs that cross no trust boundary; file a normal issue.

**Deployment:** run Conduit applications behind TLS and a trusted reverse proxy or on a private
network, and keep `config.yaml`, databases and uploaded content off public paths.

## Handling of secrets

- Never commit a credential (pub.dev, Docker Hub, GitHub App keys, OAuth tokens) to the
  repository. CI secrets live in GitHub Actions secrets; publishing uses OIDC trusted
  publishing.
- The TLS keys under `ci/` are throwaway test fixtures for the test suites and are excluded from
  published Docker images. They protect nothing.

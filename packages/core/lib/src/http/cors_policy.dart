import 'dart:io';

import 'package:conduit_core/src/http/http.dart';

/// Describes a CORS policy for a [Controller].
///
/// A CORS policy describes allowed origins, accepted HTTP methods and headers, exposed response headers
/// and other values used by browsers to manage XHR requests to a Conduit application.
///
/// Every [Controller] has a [Controller.policy]. By default, this value is [defaultPolicy], which is quite permissive.
///
/// Modifications to policy for a specific [Controller] can be accomplished in the initializer of the controller.
///
/// Application-wide defaults can be managed by modifying [defaultPolicy] in a [ApplicationChannel]'s constructor.
///
class CORSPolicy {
  /// Create a new instance of [CORSPolicy].
  ///
  /// Values are set to match [defaultPolicy].
  new() {
    final def = defaultPolicy;
    allowedOrigins = List.from(def.allowedOrigins);
    allowCredentials = def.allowCredentials;
    exposedResponseHeaders = List.from(def.exposedResponseHeaders);
    allowedMethods = List.from(def.allowedMethods);
    allowedRequestHeaders = List.from(def.allowedRequestHeaders);
    cacheInSeconds = def.cacheInSeconds;
  }

  new _defaults() {
    allowedOrigins = ["*"];
    // The default is `false` because the dangerous combination
    // `allowCredentials = true` + `allowedOrigins = ["*"]` effectively
    // grants credentialed cross-origin access to every requesting site
    // (CSRF surface). Apps that need credentialed CORS must opt in *and*
    // specify concrete origins; the runtime guard in [headersForRequest]
    // enforces that.
    allowCredentials = false;
    exposedResponseHeaders = [];
    allowedMethods = ["POST", "PUT", "DELETE", "GET"];
    allowedRequestHeaders = [
      "origin",
      "authorization",
      "x-requested-with",
      "x-forwarded-for",
      "content-type",
    ];
    cacheInSeconds = 86400;
  }

  /// The default CORS policy.
  ///
  /// You may modify this default policy. All instances of [CORSPolicy] are instantiated
  /// using the values of this default policy. Do not modify this property
  /// unless you want the defaults to change application-wide.
  static CORSPolicy get defaultPolicy {
    return _defaultPolicy ??= CORSPolicy._defaults();
  }

  static CORSPolicy? _defaultPolicy;

  /// List of 'Simple' CORS headers.
  ///
  /// These are headers that are considered acceptable as part of any CORS request and cannot be changed.
  static const List<String> simpleRequestHeaders = [
    "accept",
    "accept-language",
    "content-language",
    "content-type",
  ];

  /// List of 'Simple' CORS Response headers.
  ///
  /// These headers can be returned in a response without explicitly exposing them and cannot be changed.
  static const List<String> simpleResponseHeaders = [
    "cache-control",
    "content-language",
    "content-type",
    "content-type",
    "expires",
    "last-modified",
    "pragma",
  ];

  /// The list of case-sensitive allowed origins.
  ///
  /// Defaults to '*'. Case-sensitive. In the specification (http://www.w3.org/TR/cors/), this is 'list of origins'.
  late List<String> allowedOrigins;

  /// Whether or not to allow use of credentials, including Authorization and cookies.
  ///
  /// Defaults to true. In the specification (http://www.w3.org/TR/cors/), this is 'supports credentials'.
  late bool allowCredentials;

  /// Which response headers to expose to the client.
  ///
  /// Defaults to empty. In the specification (http://www.w3.org/TR/cors/), this is 'list of exposed headers'.
  ///
  ///
  late List<String> exposedResponseHeaders;

  /// Which HTTP methods are allowed.
  ///
  /// Defaults to POST, PUT, DELETE, and GET. Case-sensitive. In the specification (http://www.w3.org/TR/cors/), this is 'list of methods'.
  late List<String> allowedMethods;

  /// The allowed request headers.
  ///
  /// Defaults to authorization, x-requested-with, x-forwarded-for. Must be lowercase.
  /// Use in conjunction with [simpleRequestHeaders]. In the specification (http://www.w3.org/TR/cors/), this is 'list of headers'.
  late List<String> allowedRequestHeaders;

  /// The number of seconds to cache a pre-flight request for a requesting client.
  int? cacheInSeconds;

  /// Returns a map of HTTP headers for a request based on this policy.
  ///
  /// This will add Access-Control-Allow-Origin, Access-Control-Expose-Headers and Access-Control-Allow-Credentials
  /// depending on the this policy.
  Map<String, dynamic> headersForRequest(Request request) {
    validateConfiguration();
    final origin = request.raw.headers.value("origin");

    final headers = <String, dynamic>{};
    headers["Access-Control-Allow-Origin"] = origin;
    // The response depends on the request's Origin; without Vary a shared
    // cache can serve one origin's CORS headers to another.
    headers["Vary"] = "Origin";

    if (exposedResponseHeaders.isNotEmpty) {
      headers["Access-Control-Expose-Headers"] = exposedResponseHeaders.join(
        ", ",
      );
    }

    if (allowCredentials) {
      headers["Access-Control-Allow-Credentials"] = "true";
    }

    return headers;
  }

  /// Refuses to emit a credentialed-CORS response if [allowedOrigins] is
  /// `["*"]` or empty. Such a configuration grants credentialed access
  /// to every requesting origin (CSRF surface) — a misconfiguration the
  /// CORS spec (RFC 6454 §7.3) explicitly forbids.
  ///
  /// Called from [headersForRequest] and [preflightResponse], so the
  /// dangerous combination is caught at first use, not at construction
  /// (the policy is mutable post-construction; ctor-time validation
  /// would miss runtime mutations). Exposed publicly so callers can
  /// validate eagerly during ApplicationChannel setup.
  void validateConfiguration() {
    if (!allowCredentials) return;
    if (allowedOrigins.isEmpty || allowedOrigins.contains("*")) {
      throw StateError(
        "CORSPolicy: allowCredentials=true with a wildcard or empty "
        "allowedOrigins effectively grants credentialed cross-origin "
        "access to every site (CSRF surface). Specify exact origins, or "
        "set allowCredentials=false.",
      );
    }
  }

  /// Whether or not this policy allows the Origin of the [request].
  ///
  /// Will return true if [allowedOrigins] contains the case-sensitive Origin of the [request],
  /// or that [allowedOrigins] contains *.
  /// This method is invoked internally by [Controller]s that have a [Controller.policy].
  bool isRequestOriginAllowed(HttpRequest request) {
    if (allowedOrigins.contains("*")) {
      return true;
    }

    final origin = request.headers.value("origin");
    if (allowedOrigins.contains(origin)) {
      return true;
    }

    return false;
  }

  /// Validates whether or not a preflight request matches this policy.
  ///
  /// Will return true if the policy agrees with the Access-Control-Request-* headers of the request, otherwise, false.
  /// This method is invoked internally by [Controller]s that have a [Controller.policy].
  bool validatePreflightRequest(HttpRequest request) {
    if (!isRequestOriginAllowed(request)) {
      return false;
    }

    final method = request.headers.value("access-control-request-method");
    if (!allowedMethods.contains(method)) {
      return false;
    }

    final requestedHeaders = request.headers
        .value("access-control-request-headers")
        ?.split(",")
        .map((str) => str.trim().toLowerCase())
        .toList();
    if (requestedHeaders?.isNotEmpty ?? false) {
      final nonSimpleHeaders = requestedHeaders!.where(
        (str) => !simpleRequestHeaders.contains(str),
      );
      if (nonSimpleHeaders.any((h) => !allowedRequestHeaders.contains(h))) {
        return false;
      }
    }

    return true;
  }

  /// Returns a preflight response for a given [Request].
  ///
  /// Contains the Access-Control-Allow-* headers for a CORS preflight request according
  /// to this policy.
  /// This method is invoked internally by [Controller]s that have a [Controller.policy].
  Response preflightResponse(Request req) {
    validateConfiguration();
    final headers = {
      "Access-Control-Allow-Origin": req.raw.headers.value("origin"),
      "Access-Control-Allow-Methods": allowedMethods.join(", "),
      "Access-Control-Allow-Headers": allowedRequestHeaders.join(", "),
      "Vary": "Origin",
    };

    if (allowCredentials) {
      headers["Access-Control-Allow-Credentials"] = "true";
    }

    if (cacheInSeconds != null) {
      headers["Access-Control-Max-Age"] = "$cacheInSeconds";
    }

    return Response.ok(null, headers: headers);
  }
}

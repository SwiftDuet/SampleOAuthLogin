import Foundation

/// Why a login, or a request made with its tokens, failed.
enum LoginError: Error, Equatable, LocalizedError {
    /// The redirect's `state` isn't the one that the request sent: the answer may not be to this login.
    case stateMismatch
    /// Google answered the authorisation request with an error, such as `access_denied` when the user declined.
    case authorizationFailed(error: String, description: String?)
    /// The redirect has neither a code nor an error.
    case missingCode
    /// A request to Google failed with an HTTP status other than 200.
    case requestFailed(endpoint: String, status: Int, body: String)
    /// The ID token isn't one that this login can accept, for the reason given.
    case invalidIDToken(String)

    /// A description of the error, in English, which the windows show.
    var errorDescription: String? {
        switch self {
        case .stateMismatch:
            "The redirect's state doesn't match the request's."
        case let .authorizationFailed(error, description):
            "Google answered \(error)" + (description.map { ": \($0)" } ?? ".")
        case .missingCode:
            "The redirect has no code."
        case let .requestFailed(endpoint, status, body):
            "\(endpoint) answered HTTP \(status): \(body)"
        case let .invalidIDToken(reason):
            "The ID token is invalid: \(reason)"
        }
    }
}

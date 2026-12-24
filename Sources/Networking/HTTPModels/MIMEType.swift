// Copyright © AutoScout24 GmbH. All rights reserved. (07.02.18)

import Foundation

public enum MIMEType: String, Sendable {
    case text
    case image
    case audio
    case video
    case application
    case multipart

    public enum Subtype: String, Sendable {
        case plain = "plain"
        case html = "html"
        case json = "json"
        case eventStream = "event-stream"
        case urlencoded = "x-www-form-urlencoded"
        case form = "form-data"
        case jpeg
    }
}

import Foundation

public struct SupportService: Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var summary: String
    public var phoneDisplay: String
    public var phoneURL: URL
    public var website: URL

    public init(id: String, name: String, summary: String, phoneDisplay: String, phoneURL: URL, website: URL) {
        self.id = id
        self.name = name
        self.summary = summary
        self.phoneDisplay = phoneDisplay
        self.phoneURL = phoneURL
        self.website = website
    }
}

public enum SupportDirectory {
    public static let services: [SupportService] = [
        service(
            id: "quitline",
            name: "Quitline",
            summary: "Free support to quit smoking or vaping.",
            phoneDisplay: "13 7848",
            phone: "tel:137848",
            website: "https://www.quit.org.au/"
        ),
        service(
            id: "lifeline",
            name: "Lifeline",
            summary: "24-hour crisis support and suicide prevention.",
            phoneDisplay: "13 11 14",
            phone: "tel:131114",
            website: "https://www.lifeline.org.au/"
        ),
        service(
            id: "gambling-help",
            name: "Gambling Help Online",
            summary: "Free, confidential support for gambling harm.",
            phoneDisplay: "1800 858 858",
            phone: "tel:1800858858",
            website: "https://www.gamblinghelponline.org.au/"
        ),
        service(
            id: "beyond-blue",
            name: "Beyond Blue",
            summary: "Support for anxiety, depression, and mental health.",
            phoneDisplay: "1300 22 4636",
            phone: "tel:1300224636",
            website: "https://www.beyondblue.org.au/"
        ),
    ]

    private static func service(
        id: String,
        name: String,
        summary: String,
        phoneDisplay: String,
        phone: String,
        website: String
    ) -> SupportService {
        guard let phoneURL = URL(string: phone), let websiteURL = URL(string: website) else {
            preconditionFailure("Support link for \(name) is not a valid URL.")
        }
        return SupportService(
            id: id,
            name: name,
            summary: summary,
            phoneDisplay: phoneDisplay,
            phoneURL: phoneURL,
            website: websiteURL
        )
    }

    public static var disclaimer: String {
        "\(Brand.displayName) is not medical advice and is not a crisis service. If you need urgent help, contact one of these services or local emergency services."
    }
}

//
//  main.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import FullyIterable

@FullyIterable
enum Tab {
    case home
    case profile
    case settings
}

struct Content: FullyIterableValue {
    var title: String

    static var allCasesDefaultValue: Content {
        Content(title: "")
    }
}

struct UserProfile {
    var name: String
}

@FullyIterable
enum NetworkState {
    case idle
    case loading(progress: Double)
    case failed(message: String)
}

@FullyIterable(representativeCases: .enabled)
enum ScreenState {
    case loading
    case content(Content)
    case failure(message: String)
}

@FullyIterable
enum Destination {
    case home
    case profile(UserProfile)
    case article(id: String)
}

print("Tabs:", Tab.allCases)
print("Network:", NetworkState.allCases)
print("Screens:", ScreenState.allCases)
print(
    "Partial override:",
    ScreenState.allCases(content: Content(title: "Hello"))
)
print(
    "Explicit:",
    ScreenState.allCases(
        content: Content(title: "Hello"),
        failureMessage: "Unavailable"
    )
)
print(
    "Non-conforming associated type:",
    Destination.allCases(profile: UserProfile(name: "Ada"))
)

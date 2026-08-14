//
//  main.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import FullyIterable

@FullyIterable
enum Season {
    case spring
    case summer
    case autumn
    case winter
}

struct Temperature: FullyIterableValue {
    var celsius: Double

    static var allCasesDefaultValue: Temperature {
        Temperature(celsius: 0)
    }
}

struct Station {
    var name: String
}

@FullyIterable
enum Condition {
    case clear
    case raining(millimeters: Double)
    case unavailable(message: String)
}

@FullyIterable(representativeCases: .enabled)
enum Forecast {
    case pending
    case ready(Temperature)
    case unavailable(message: String)
}

@FullyIterable
enum Observation {
    case pending
    case recorded(Station)
    case tagged(id: String)
}

print("Seasons:", Season.allCases)
print("Conditions:", Condition.allCases)
print("Forecasts:", Forecast.allCases)
print(
    "Partial override:",
    Forecast.allCases(ready: Temperature(celsius: 22))
)
print(
    "Explicit:",
    Forecast.allCases(
        ready: Temperature(celsius: 22),
        unavailableMessage: "No data"
    )
)
print(
    "Non-conforming associated type:",
    Observation.allCases(recorded: Station(name: "Ada"))
)

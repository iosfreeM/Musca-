import Foundation
import CoreGraphics
import UIKit

enum MoscowDistrict: String, CaseIterable {
    case kremlin = "Кремль и Красная площадь"
    case moscowCity = "Москва-Сити"
    case tverskaya = "Тверская улица"
    case river = "Москворецкая набережная"
    case gorkyPark = "Парк Горького"
    case msu = "Воробьёвы горы (МГУ)"

    static func at(x: Float, z: Float) -> MoscowDistrict {
        if z > 45 && z < 115 { return .river }
        if x < -120 && z < 45 { return .moscowCity }
        if x > -20 && x < 130 && z > -110 && z <= 45 { return .kremlin }
        if x < -60 && z >= 115 { return .msu }
        if x >= 40 && z >= 115 { return .gorkyPark }
        return .tverskaya
    }
}

enum VehicleBodyStyle {
    case sedan
    case suv
    case sport
}

enum VehicleKind: String, CaseIterable {
    case kiaK5
    case hyundai
    case toyotaCamry
    case bmwM5
    case mercedes
    case changan
    case haval
    case chery
    case geely
    case opel
    case police

    var displayName: String {
        switch self {
        case .kiaK5: return "Kia K5"
        case .hyundai: return "Hyundai Sonata"
        case .toyotaCamry: return "Toyota Camry"
        case .bmwM5: return "BMW M5"
        case .mercedes: return "Mercedes-Benz E-Class"
        case .changan: return "Changan UNI-V"
        case .haval: return "Haval Jolion"
        case .chery: return "Chery Tiggo 7 Pro"
        case .geely: return "Geely Monjaro"
        case .opel: return "Opel Astra"
        case .police: return "ДПС (Патруль)"
        }
    }

    var bodyStyle: VehicleBodyStyle {
        switch self {
        case .bmwM5, .mercedes, .changan: return .sport
        case .haval, .chery, .geely: return .suv
        case .kiaK5, .hyundai, .toyotaCamry, .opel, .police: return .sedan
        }
    }

    var maxSpeed: Float {
        switch self {
        case .bmwM5: return 62.0
        case .mercedes: return 58.0
        case .changan: return 52.0
        case .kiaK5: return 49.0
        case .toyotaCamry: return 48.0
        case .police: return 52.0
        case .geely: return 46.0
        case .haval: return 43.0
        case .chery: return 44.0
        case .hyundai: return 45.0
        case .opel: return 42.0
        }
    }

    var acceleration: Float {
        switch self {
        case .bmwM5: return 36.0
        case .mercedes: return 33.0
        case .changan: return 30.0
        case .kiaK5, .toyotaCamry, .police: return 27.0
        case .geely, .haval, .chery: return 24.0
        case .hyundai, .opel: return 23.0
        }
    }

    var bodyColor: UIColor {
        switch self {
        case .kiaK5: return UIColor(red: 0.92, green: 0.93, blue: 0.96, alpha: 1)
        case .hyundai: return UIColor(red: 0.96, green: 0.78, blue: 0.14, alpha: 1)
        case .toyotaCamry: return UIColor(red: 0.11, green: 0.12, blue: 0.15, alpha: 1)
        case .bmwM5: return UIColor(red: 0.10, green: 0.34, blue: 0.78, alpha: 1)
        case .mercedes: return UIColor(red: 0.22, green: 0.24, blue: 0.28, alpha: 1)
        case .changan: return UIColor(red: 0.48, green: 0.54, blue: 0.60, alpha: 1)
        case .haval: return UIColor(red: 0.68, green: 0.14, blue: 0.18, alpha: 1)
        case .chery: return UIColor(red: 0.12, green: 0.44, blue: 0.34, alpha: 1)
        case .geely: return UIColor(red: 0.14, green: 0.24, blue: 0.44, alpha: 1)
        case .opel: return UIColor(red: 0.85, green: 0.20, blue: 0.16, alpha: 1)
        case .police: return UIColor(red: 0.94, green: 0.95, blue: 0.98, alpha: 1)
        }
    }
}

enum TuningPaint: String, CaseIterable, Codable {
    case stock
    case matteBlack
    case pearlWhite
    case mBlue
    case sportRed
    case cyberCyan
    case goldChrome
    case toxicPurple

    var title: String {
        switch self {
        case .stock: return "Завод"
        case .matteBlack: return "Чёрный мат"
        case .pearlWhite: return "Перламутр"
        case .mBlue: return "Синий M"
        case .sportRed: return "Красный"
        case .cyberCyan: return "Бирюзовый"
        case .goldChrome: return "Золото"
        case .toxicPurple: return "Фиолетовый"
        }
    }

    var uiColor: UIColor? {
        switch self {
        case .stock: return nil
        case .matteBlack: return UIColor(red: 0.08, green: 0.08, blue: 0.10, alpha: 1)
        case .pearlWhite: return UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 1)
        case .mBlue: return UIColor(red: 0.08, green: 0.36, blue: 0.88, alpha: 1)
        case .sportRed: return UIColor(red: 0.92, green: 0.12, blue: 0.15, alpha: 1)
        case .cyberCyan: return UIColor(red: 0.10, green: 0.82, blue: 0.88, alpha: 1)
        case .goldChrome: return UIColor(red: 0.92, green: 0.74, blue: 0.22, alpha: 1)
        case .toxicPurple: return UIColor(red: 0.56, green: 0.16, blue: 0.85, alpha: 1)
        }
    }
}

enum NeonColor: String, CaseIterable, Codable {
    case none
    case cyan
    case red
    case purple
    case yellow

    var title: String {
        switch self {
        case .none: return "Нет"
        case .cyan: return "Циан"
        case .red: return "Красный"
        case .purple: return "Фиолет"
        case .yellow: return "Жёлтый"
        }
    }

    var uiColor: UIColor? {
        switch self {
        case .none: return nil
        case .cyan: return .cyan
        case .red: return .red
        case .purple: return .systemPurple
        case .yellow: return .yellow
        }
    }
}

enum RimStyle: String, CaseIterable, Codable {
    case stock
    case blackMatte
    case goldSport
    case chrome
    case crimson

    var title: String {
        switch self {
        case .stock: return "Сток"
        case .blackMatte: return "Чёрные"
        case .goldSport: return "Золото"
        case .chrome: return "Хром"
        case .crimson: return "Красные"
        }
    }

    var uiColor: UIColor? {
        switch self {
        case .stock: return nil
        case .blackMatte: return UIColor(white: 0.12, alpha: 1)
        case .goldSport: return UIColor(red: 0.94, green: 0.74, blue: 0.22, alpha: 1)
        case .chrome: return UIColor(white: 0.92, alpha: 1)
        case .crimson: return UIColor(red: 0.88, green: 0.14, blue: 0.18, alpha: 1)
        }
    }
}

struct VehicleTuning: Codable, Equatable {
    var paint: TuningPaint = .stock
    var rimStyle: RimStyle = .stock
    var engineLevel: Int = 1 // 1..4
    var hasTurbo: Bool = false
    var hasSpoiler: Bool = false
    var neon: NeonColor = .none
    var tintLevel: Int = 0 // 0 = stock, 1 = dark tint
}

enum MissionID: String, CaseIterable, Codable, Identifiable {
    case cityToKremlin
    case tverskayaDrift
    case msuPickup
    case parkEscape
    case secretCases

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cityToKremlin: return "Срочный груз из Сити"
        case .tverskayaDrift: return "Ночной заезд по Тверской"
        case .msuPickup: return "Встреча у Высотки МГУ"
        case .parkEscape: return "Рейд в Парк Горького"
        case .secretCases: return "Тайники Москвы"
        }
    }

    var description: String {
        switch self {
        case .cityToKremlin:
            return "Возьмите любую машину у Москва-Сити и доставьте груз на Красную площадь."
        case .tverskayaDrift:
            return "Проедьте через 3 контрольные точки на Тверской улице и проспектах."
        case .msuPickup:
            return "Пересеките мост через Москву-реку и доберитесь до Главного здания МГУ."
        case .parkEscape:
            return "Заберите посылку в Парке Горького и уйдите от внимания ДПС."
        case .secretCases:
            return "Найдите 3 золотых кейса, спрятанных в разных районах города."
        }
    }

    var rewardMoney: Int {
        switch self {
        case .cityToKremlin: return 5000
        case .tverskayaDrift: return 8500
        case .msuPickup: return 12000
        case .parkEscape: return 15000
        case .secretCases: return 20000
        }
    }

    var checkpoints: [(Float, Float)] {
        switch self {
        case .cityToKremlin:
            return [(-190, -40), (45, -20)]
        case .tverskayaDrift:
            return [(0, -160), (-120, -160), (120, -160)]
        case .msuPickup:
            return [(-120, 80), (-170, 210)]
        case .parkEscape:
            return [(130, 180), (45, -45)]
        case .secretCases:
            return [(-210, -90), (70, -70), (160, 200)]
        }
    }
}

struct CityObstacle {
    let rect: CGRect
}

struct CitySaveData: Codable {
    var money: Int
    var hp: Int
    var completedMissions: Set<String>
    var activeMissionID: String?
    var activeCheckpointIndex: Int
    var soundEnabled: Bool
    var tunings: [String: VehicleTuning]

    static func fresh() -> CitySaveData {
        CitySaveData(
            money: 3500,
            hp: 100,
            completedMissions: [],
            activeMissionID: MissionID.cityToKremlin.rawValue,
            activeCheckpointIndex: 0,
            soundEnabled: true,
            tunings: [:]
        )
    }
}

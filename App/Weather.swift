import Foundation

enum Weather {
    private struct Response: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
        let current: Current
    }

    static func fetch(latitude: Double, longitude: Double) async throws -> (temperature: Int, condition: String) {
        // Two decimals (about 1 km) is plenty for weather.
        let lat = String(format: "%.2f", latitude)
        let lon = String(format: "%.2f", longitude)
        let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code&temperature_unit=fahrenheit")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (data, _) = try await URLSession.shared.data(for: request)
        let current = try JSONDecoder().decode(Response.self, from: data).current
        return (Int(current.temperature_2m.rounded()), describe(current.weather_code))
    }

    private static func describe(_ code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1, 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67, 80...82: return "Rain"
        case 71...77, 85, 86: return "Snow"
        case 95...99: return "Thunderstorm"
        default: return ""
        }
    }
}

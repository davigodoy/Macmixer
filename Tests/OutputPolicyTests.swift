import Foundation

@main
struct OutputPolicyTests {
    static func main() throws {
        var retry = RouteRetry(now: 100)
        for delay in [5.0, 10, 20, 40, 60, 60] {
            precondition(!retry.isDue(now: 100 + delay - 0.01))
            precondition(retry.isDue(now: 100 + delay))
            retry = RouteRetry(previous: retry, now: 100)
        }
        let denied = RouteRetry(permissionDenied: true, now: 100)
        precondition(!denied.isDue(now: 1e10))
        precondition(RouteRetry(previous: denied, now: 100).isDue(now: 105))

        let legacy = Data(#"{"volume":47,"isMuted":false,"outputUID":"phones"}"#.utf8)
        var value = try JSONDecoder().decode(AppAudioSettings.self, from: legacy)
        let fallback = value.resolveOutput(outputs: [], defaultUID: "speakers")
        precondition(fallback.targetUID == "speakers" && !fallback.settings.isMuted && fallback.notice != nil)

        value.muteOnDisconnect = true
        let saved = try JSONEncoder().encode(value)
        let restored = try JSONDecoder().decode(AppAudioSettings.self, from: saved)
        precondition(restored == value)
        let protected = restored.resolveOutput(outputs: [], defaultUID: "speakers")
        precondition(protected.settings.isMuted && protected.notice != nil && protected.settings.volume == 47)
        precondition(!restored.isMuted && restored.outputUID == "phones")
        let phones = AudioOutput(uid: "phones", name: "Headphones")
        let reconnected = restored.resolveOutput(outputs: [phones], defaultUID: "speakers")
        precondition(reconnected.targetUID == "phones" && reconnected.settings == value && reconnected.notice == nil)
        value.isMuted = true
        precondition(value.resolveOutput(outputs: [phones], defaultUID: nil).settings.isMuted)
        value.outputUID = nil
        value.isMuted = false
        let system = value.resolveOutput(outputs: [], defaultUID: "speakers")
        precondition(system.targetUID == "speakers" && !system.settings.isMuted && system.notice == nil)
        print("OutputPolicyTests passed")
    }
}

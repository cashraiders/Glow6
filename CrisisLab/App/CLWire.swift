import Foundation
import Observation

enum CLWireStatus: Equatable {
    case connecting
    case live
    case offline

    var label: String {
        switch self {
        case .connecting: "Connecting"
        case .live: "Wire Live"
        case .offline: "Offline"
        }
    }
}

struct CLPulse: Decodable, Equatable, Identifiable {
    enum Severity: String, Decodable {
        case calm
        case watch
        case stress
    }

    let id: String
    let title: String
    let summary: String
    let impact: String
    let severity: Severity

    static let offline = Self(
        id: "local-briefing",
        title: "Domestic policy outlook",
        summary: "Build a resilient economy by balancing employment, price stability and household purchasing power.",
        impact: "Local briefing",
        severity: .calm
    )
}

private struct CLWirePacket: Decodable {
    let type: String
    let protocolVersion: Int?
    let sequence: Int?
    let pulse: CLPulse?
    let requestID: String?
    let quarter: Int?
    let assessment: String?

    enum CodingKeys: String, CodingKey {
        case type, sequence, pulse, requestID, quarter, assessment
        case protocolVersion = "protocol"
    }
}

private struct CLWireCommand: Encodable {
    let type: String
    var protocolVersion: Int?
    var requestID: String?
    var scenario: String?
    var quarter: Int?
    var growth: Double?
    var inflation: Double?

    enum CodingKeys: String, CodingKey {
        case type, requestID, scenario, quarter, growth, inflation
        case protocolVersion = "protocol"
    }
}

@MainActor
@Observable
final class CLWire {
    private(set) var status: CLWireStatus = .offline
    private(set) var pulse: CLPulse = .offline
    private(set) var assessment: String?

    private let endpoint: URL
    private let session: URLSession
    private var socket: URLSessionWebSocketTask?
    private var listenTask: Task<Void, Never>?
    private var watchdogTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private var isActive = false
    private var failures = 0
    private var sequence: Int?
    private var lastInbound = ContinuousClock.now
    private var pending: CLWireCommand?

    init(endpoint: URL = CLStaticLinks.wire) {
        self.endpoint = endpoint
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 25
        config.httpShouldSetCookies = false
        session = URLSession(configuration: config)
    }

    func resume() {
        guard !isActive else { return }
        isActive = true
        failures = 0
        open()
    }

    func suspend() {
        isActive = false
        retryTask?.cancel()
        retryTask = nil
        disconnect()
        status = .offline
    }

    func reconnect() {
        isActive = true
        failures = 0
        retryTask?.cancel()
        retryTask = nil
        disconnect()
        open()
    }

    func report(_ snapshot: CLSnapshot, scenario: CLScenario) {
        assessment = nil
        let command = CLWireCommand(
            type: "quarter",
            requestID: UUID().uuidString,
            scenario: scenario.rawValue,
            quarter: snapshot.quarter,
            growth: snapshot[.growth],
            inflation: snapshot[.inflation]
        )
        pending = command
        guard status == .live, let socket else { return }
        enqueue(command, on: socket)
    }

    func clearAssessment() {
        assessment = nil
        pending = nil
    }

    private func open() {
        guard isActive, socket == nil else { return }
        status = .connecting
        sequence = nil
        lastInbound = .now
        let connection = session.webSocketTask(with: endpoint)
        connection.maximumMessageSize = 32_768
        socket = connection
        connection.resume()

        listenTask = Task { [weak self] in
            do {
                try await connection.send(Self.message(for: CLWireCommand(type: "subscribe", protocolVersion: 1)))
                while !Task.isCancelled {
                    let message = try await connection.receive()
                    self?.receive(message, from: connection)
                }
            } catch {
                self?.failed(connection)
            }
        }
        watchdogTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(22))
                while let self, self.socket === connection {
                    let deadline: Duration = self.status == .connecting ? .seconds(22) : .seconds(50)
                    guard self.lastInbound.duration(to: .now) < deadline else {
                        self.failed(connection)
                        return
                    }
                    if self.status == .live {
                        try await connection.send(Self.message(for: CLWireCommand(type: "ping")))
                    }
                    try await Task.sleep(for: .seconds(20))
                }
            } catch {
                self?.failed(connection)
            }
        }
    }

    private func receive(_ message: URLSessionWebSocketTask.Message, from connection: URLSessionWebSocketTask) {
        guard socket === connection else { return }
        let bytes: Data
        switch message {
        case .data(let data): bytes = data
        case .string(let value): bytes = Data(value.utf8)
        @unknown default: return
        }
        guard let packet = try? JSONDecoder().decode(CLWirePacket.self, from: bytes) else { return }
        lastInbound = .now

        switch packet.type {
        case "hello":
            guard packet.protocolVersion == 1, let incoming = packet.pulse else {
                failed(connection)
                return
            }
            sequence = packet.sequence
            pulse = incoming
            failures = 0
            status = .live
            if let pending { enqueue(pending, on: connection) }
        case "market":
            guard status == .live, let incoming = packet.pulse, let next = packet.sequence,
                  sequence.map({ next > $0 }) ?? true else { return }
            sequence = next
            pulse = incoming
        case "ack":
            guard let pending, packet.quarter == pending.quarter,
                  packet.requestID == nil || packet.requestID == pending.requestID else { return }
            assessment = packet.assessment
            self.pending = nil
        case "pong", "error":
            break
        default:
            break
        }
    }

    private static func message(for command: CLWireCommand) throws -> URLSessionWebSocketTask.Message {
        .string(String(decoding: try JSONEncoder().encode(command), as: UTF8.self))
    }

    private func enqueue(_ command: CLWireCommand, on connection: URLSessionWebSocketTask) {
        Task { [weak self] in
            guard self?.socket === connection else { return }
            do {
                try await connection.send(Self.message(for: command))
            } catch {
                self?.failed(connection)
            }
        }
    }

    private func disconnect() {
        let connection = socket
        socket = nil
        listenTask?.cancel()
        watchdogTask?.cancel()
        listenTask = nil
        watchdogTask = nil
        connection?.cancel(with: .goingAway, reason: nil)
    }

    private func failed(_ connection: URLSessionWebSocketTask) {
        guard socket === connection else { return }
        disconnect()
        status = .offline
        guard isActive else { return }
        failures = min(failures + 1, 6)
        let delay = min(45, 1 << failures)
        retryTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(delay))
                guard let self, self.isActive else { return }
                self.retryTask = nil
                self.open()
            } catch {}
        }
    }
}

enum CLStaticLinks {
    static let privacy = URL(string: "https://www.freeprivacypolicy.com/live/1323f3b3-2b9d-4970-a5e1-bda5c8775d7d")!

    static var backend: URL? {
        guard var endpoint = URLComponents(url: wire, resolvingAgainstBaseURL: false) else { return nil }
        endpoint.scheme = wire.scheme == "ws" ? "http" : "https"
        endpoint.path = ""
        endpoint.query = nil
        endpoint.fragment = nil
        return endpoint.url
    }

    static let wire: URL = {
        #if DEBUG
        if let configured = ProcessInfo.processInfo.environment["CRISIS_WIRE_URL"],
           let local = URL(string: configured), ["ws", "wss"].contains(local.scheme ?? "") {
            return local
        }
        #endif

        let defaultHost = "economic.economiccrisislab.com"
        let host = Bundle.main.object(forInfoDictionaryKey: "CrisisWireHost") as? String
        var endpoint = URLComponents()
        endpoint.scheme = "wss"
        endpoint.host = host?.isEmpty == false ? host : defaultHost
        endpoint.path = "/api/wire"
        return endpoint.url ?? URL(string: "wss://\(defaultHost)/api/wire")!
    }()
}

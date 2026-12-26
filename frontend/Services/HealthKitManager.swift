import Foundation
import HealthKit

/// Cuida apenas da autorização de leitura no HealthKit.
/// Se o app não tiver o entitlement do HealthKit, a autorização falha sem travar o fluxo:
/// a sincronização com o backend continua sendo solicitada.
final class HealthKitManager {
    static let shared = HealthKitManager()

    private let store = HKHealthStore()

    func solicitarAutorizacao() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }

        var tipos = Set<HKObjectType>()
        if let bpm = HKObjectType.quantityType(forIdentifier: .heartRate) { tipos.insert(bpm) }
        if let resp = HKObjectType.quantityType(forIdentifier: .respiratoryRate) { tipos.insert(resp) }
        guard !tipos.isEmpty else { return false }

        do {
            try await store.requestAuthorization(toShare: [], read: tipos)
            return true
        } catch {
            return false
        }
    }
}

import BatteryLifeCore
import Foundation

final class BatteryViewModel {
    private let provider: BatteryProviding

    private(set) var snapshot: BatterySnapshot?
    private(set) var errorMessage: String?

    var onChange: (() -> Void)?

    init(provider: BatteryProviding) {
        self.provider = provider
    }

    func refresh() {
        do {
            snapshot = try provider.snapshot()
            errorMessage = nil
        } catch let error as BatteryProviderError {
            snapshot = nil
            errorMessage = error.localizedDescription
        } catch {
            snapshot = nil
            errorMessage = error.localizedDescription
        }

        onChange?()
    }
}

import Observation

@MainActor @Observable final class AppViewModel {
    enum State {
        case loading
        case ready
        case storageFailure
    }

    var state = State.loading
}

import Foundation

/// The app, the widget and the Screen Time extensions are separate programs that change the same save.
/// Only one may read, change and write at a time, or the slower one would wipe out the other's change.
enum SaveLock {
    private static let threads = NSRecursiveLock()
    private nonisolated(unsafe) static var depth = 0

    static func run<T>(_ work: () -> T) -> T {
        threads.lock(); defer { threads.unlock() }
        depth += 1; defer { depth -= 1 }
        guard depth == 1, let path = AppGroup.lockFile?.path else { return work() }
        let file = open(path, O_CREAT | O_RDWR, 0o644)
        guard file >= 0 else { return work() }
        defer { close(file) }
        // A save takes a few milliseconds. After half a second something is wrong, and playing on matters more than waiting.
        var tries = 0
        while flock(file, LOCK_EX | LOCK_NB) != 0 && tries < 250 { usleep(2000); tries += 1 }
        AppGroup.defaults.synchronize()          // see what the last one wrote
        defer { AppGroup.defaults.synchronize(); flock(file, LOCK_UN) }   // hand over a finished save
        return work()
    }
}

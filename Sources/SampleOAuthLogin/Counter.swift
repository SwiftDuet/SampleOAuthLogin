/// A count that goes up and down by one.
struct Counter: Equatable {
    /// The count.
    private(set) var value = 0

    /// Counts one up.
    mutating func up() {
        value += 1
    }

    /// Counts one down.
    mutating func down() {
        value -= 1
    }
}

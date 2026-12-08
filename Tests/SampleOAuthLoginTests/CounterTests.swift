@testable import SampleOAuthLogin
import Testing

struct CounterTests {
    @Test func startsAtZero() {
        #expect(Counter().value == 0)
    }

    @Test func countsUpAndDown() {
        var counter = Counter()
        counter.up()
        counter.up()
        counter.down()
        #expect(counter.value == 1)
    }

    @Test func goesBelowZero() {
        var counter = Counter()
        counter.down()
        #expect(counter.value == -1)
    }
}

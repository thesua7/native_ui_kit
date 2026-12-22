/// A rectangle in the host view's coordinate space (points / logical pixels), used to anchor
/// popovers and menus to a widget.
public struct AnchorRect: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    /// Creates a rectangle.
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    func validate() throws {
        if width < 0 || height < 0 || !x.isFinite || !y.isFinite {
            throw NativeUIError.invalid("Anchor rectangles need finite coordinates and a non-negative size.")
        }
    }
}

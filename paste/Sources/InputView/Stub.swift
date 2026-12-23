public enum ChatTextInputAttribute: Equatable {
    case bold(Range<Int>), italic(Range<Int>), code(Range<Int>), strikethrough(Range<Int>), underline(Range<Int>), url(Range<Int>, String)
}
public struct Updated_ChatTextInputState: Equatable {
    public let string: String
    public let attributes: [ChatTextInputAttribute]
    public init(string: String, attributes: [ChatTextInputAttribute]) { self.string = string; self.attributes = attributes }
}

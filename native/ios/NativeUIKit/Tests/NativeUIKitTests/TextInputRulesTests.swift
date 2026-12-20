import XCTest
@testable import NativeUIKit

final class TextInputRulesTests: XCTestCase {
    private func validator(_ rules: TextInputRules, maxLength: Int? = nil) throws -> TextInputValidator {
        try TextInputValidator(rules, maxLength: maxLength)
    }

    func testRequiredTreatsWhitespaceAsEmpty() throws {
        let check = try validator(TextInputRules(required: true, requiredError: "Required"))
        XCTAssertEqual(check.check(""), .invalid("Required"))
        XCTAssertEqual(check.check("  \n"), .invalid("Required"))
        XCTAssertEqual(check.check("a"), .valid)
    }

    func testMinLengthCountsTypedCharacters() throws {
        let check = try validator(TextInputRules(minLength: 3, minLengthError: "Too short"))
        XCTAssertEqual(check.check("ab"), .invalid("Too short"))
        XCTAssertEqual(check.check("abc"), .valid)
        XCTAssertEqual(check.check(""), .valid, "Optional fields may stay empty")
    }

    func testPatternMustMatchTheWholeText() throws {
        let check = try validator(TextInputRules(pattern: "[0-9]{4}", patternError: "4 digits"))
        XCTAssertEqual(check.check("1234"), .valid)
        XCTAssertEqual(check.check("12345"), .invalid("4 digits"))
        XCTAssertEqual(check.check("a1234"), .invalid("4 digits"))
    }

    func testFirstFailingRuleWinsAndMissingErrorTextIsNil() throws {
        let rules = TextInputRules(required: true, requiredError: "Required", minLength: 5, pattern: "[a-z]+",
                                   patternError: "Letters")
        let check = try validator(rules)
        XCTAssertEqual(check.check(" "), .invalid("Required"))
        XCTAssertEqual(check.check("ABC"), .invalid(nil))
        XCTAssertEqual(check.check("ABCDE"), .invalid("Letters"))
        XCTAssertEqual(check.check("abcde"), .valid)
    }

    func testInvalidRulesAreRejected() {
        let cases: [(TextInputRules, Int?)] = [
            (TextInputRules(pattern: "(["), nil),
            (TextInputRules(minLength: -1), nil),
            (TextInputRules(minLength: 5), 4),
            (TextInputRules(required: true), nil),
            (TextInputRules(required: true, requiredError: "  "), nil)
        ]
        for (rules, maxLength) in cases {
            let request = TextInputRequest(title: "T", maxLength: maxLength, rules: rules)
            XCTAssertThrowsError(try request.validate()) { error in
                XCTAssertEqual((error as? NativeUIError)?.code, .invalidArgument)
            }
        }
    }

    @MainActor
    func testConfirmIsDisabledUntilValidAndErrorShowsAfterFirstEdit() throws {
        let rules = TextInputRules(required: true, requiredError: "Name is required", minLength: 2,
                                   minLengthError: "At least 2")
        var results: [String?] = []
        let alert = TextInputPresenter().makeController(
            TextInputRequest(title: "Name", message: "Who?", rules: rules)
        ) { results.append($0) }
        let confirm = try XCTUnwrap(alert.actions.last)
        let field = try XCTUnwrap(alert.textFields?.first)
        XCTAssertFalse(confirm.isEnabled)
        XCTAssertEqual(alert.message, "Who?", "No error before the first edit")

        field.text = "A"
        field.sendActions(for: .editingChanged)
        XCTAssertFalse(confirm.isEnabled)
        XCTAssertEqual(alert.message, "At least 2")

        field.text = "Al"
        field.sendActions(for: .editingChanged)
        XCTAssertTrue(confirm.isEnabled)
        XCTAssertEqual(alert.message, "Who?")
    }
}

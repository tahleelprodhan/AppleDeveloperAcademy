import Foundation

/// Formats money as currency with no cents when the amount is a whole number ("$10"
/// instead of "$10.00"), matching every price shown in the mockups.
enum CurrencyFormatter {
    static func string(from amount: Decimal) -> String {
        let number = amount as NSDecimalNumber
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = .current
        let isWhole = number.doubleValue.truncatingRemainder(dividingBy: 1) == 0
        formatter.maximumFractionDigits = isWhole ? 0 : 2
        formatter.minimumFractionDigits = 0
        return formatter.string(from: number) ?? "$\(amount)"
    }
}

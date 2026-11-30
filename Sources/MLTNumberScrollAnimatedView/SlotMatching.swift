struct DecimalGlyph: Equatable {
    let zero: UInt32
    let value: Int

    init?(_ character: Character) {
        guard character.unicodeScalars.count == 1,
              let scalar = character.unicodeScalars.first,
              scalar.properties.numericType == .decimal,
              let number = character.wholeNumberValue, (0...9).contains(number) else { return nil }
        zero = scalar.value - UInt32(number)
        value = number
    }
}

/// Keeps common edges and aligns the remaining characters from the right, so
/// when leading digits are added the least-significant wheels stay in place.
func matchingSlots(from old: [Character], to new: [Character]) -> [Int?] {
    var result = [Int?](repeating: nil, count: new.count)
    var first = 0
    var endOld = old.count
    var endNew = new.count
    // Keep the right edge first, including repeated digits in 11 -> 111.
    while endOld > first, endNew > first, old[endOld - 1] == new[endNew - 1] {
        endOld -= 1
        endNew -= 1
        result[endNew] = endOld
    }
    while first < endOld, first < endNew, old[first] == new[first] {
        result[first] = first
        first += 1
    }
    while endOld > first, endNew > first {
        endOld -= 1
        endNew -= 1
        if old[endOld] == new[endNew] {
            result[endNew] = endOld
        } else if let previous = DecimalGlyph(old[endOld]),
           let next = DecimalGlyph(new[endNew]), previous.zero == next.zero {
            result[endNew] = endOld
        }
    }
    return result
}

import Foundation

enum FuzzyMatcher {
    struct Match {
        let text: String
        let score: Int
    }

    /// Returns all matching entries sorted by score (best first), deduplicated.
    static func allMatches(query: String, entries: [String], prefixOnly: Bool = false) -> [Match] {
        guard !query.isEmpty else { return [] }

        let queryLower = query.lowercased()
        var results: [Match] = []
        var seen = Set<String>()

        for (index, entry) in entries.enumerated() {
            if prefixOnly {
                guard entry.lowercased().hasPrefix(queryLower) else { continue }
            }
            guard !seen.contains(entry) else { continue }
            guard let s = score(query: queryLower, candidate: entry.lowercased()) else {
                continue
            }
            seen.insert(entry)
            let recencyBonus = max(0, 100 - index)
            let prefixBonus = entry.lowercased().hasPrefix(queryLower) ? 500 : 0
            let total = s + recencyBonus + prefixBonus
            results.append(Match(text: entry, score: total))
        }

        results.sort { $0.score > $1.score }
        return results
    }

    /// fzf-style subsequence match. Returns a score, or nil if no match.
    private static func score(query: String, candidate: String) -> Int? {
        let queryChars = Array(query)
        let candidateChars = Array(candidate)
        var qi = 0
        var score = 0
        var prevMatchIndex = -2 // for consecutive bonus
        let wordBoundarySet: Set<Character> = [" ", "/", "-", "_", ".", "\n"]

        for (ci, ch) in candidateChars.enumerated() {
            guard qi < queryChars.count else { break }
            if ch == queryChars[qi] {
                // Base match
                score += 10

                // Consecutive match bonus
                if ci == prevMatchIndex + 1 {
                    score += 20
                }

                // Word boundary bonus
                if ci == 0 || wordBoundarySet.contains(candidateChars[ci - 1]) {
                    score += 15
                }

                // Start-of-string bonus
                if ci == qi {
                    score += 10
                }

                prevMatchIndex = ci
                qi += 1
            }
        }

        // All query characters must be matched
        guard qi == queryChars.count else { return nil }
        return score
    }
}

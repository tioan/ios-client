//
//  OnDemandDomains.swift
//  NetBird
//
//  Validation of the domain list used for domain-based VPN On Demand.
//

import Foundation

enum OnDemandDomains {
    /// Lower-cases and trims a domain entered by the user and drops a leading "*." or
    /// "." and a trailing ".". Returns nil for anything that is not a plain DNS name with
    /// at least one dot (NEEvaluateConnectionRule matches the name and its subdomains).
    static func normalize(_ input: String) -> String? {
        var domain = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if domain.hasPrefix("*.") { domain.removeFirst(2) }
        while domain.hasPrefix(".") { domain.removeFirst() }
        while domain.hasSuffix(".") { domain.removeLast() }
        guard !domain.isEmpty, domain.count <= 253, domain.contains(".") else { return nil }
        let labels = domain.split(separator: ".", omittingEmptySubsequences: false)
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-")
        for label in labels {
            guard !label.isEmpty, label.count <= 63,
                  !label.hasPrefix("-"), !label.hasSuffix("-"),
                  label.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        }
        return domain
    }

    /// Normalizes a stored list, dropping invalid entries and duplicates, keeping the order.
    static func normalized(_ domains: [String]) -> [String] {
        var result: [String] = []
        for domain in domains {
            if let cleaned = normalize(domain), !result.contains(cleaned) {
                result.append(cleaned)
            }
        }
        return result
    }
}

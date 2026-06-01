//
//  ElizaEngine.swift
//  Eliza
//
//  A faithful reproduction of Joseph Weizenbaum's ELIZA (1966)
//  implementing the DOCTOR script.
//

import Foundation

/// Represents a decomposition rule with its reassembly patterns
struct DecompositionRule {
    let pattern: String
    var reassemblyRules: [String]
    var reassemblyIndex: Int = 0
}

/// Represents a keyword with its priority and decomposition rules
struct Keyword {
    let word: String
    let priority: Int
    var decompositionRules: [DecompositionRule]
}

/// The ELIZA engine implementing the original 1966 DOCTOR script
@Observable
class ElizaEngine {
    
    private var keywords: [Keyword] = []
    private var preSubstitutions: [(String, String)] = []
    private var postSubstitutions: [(String, String)] = []
    private var synonyms: [String: [String]] = [:]
    private var memory: [String] = []
    private var decompositionIndices: [String: Int] = [:]
    private var reassemblyIndices: [String: Int] = [:]
    
    private let greetings = [
        "How do you do. Please tell me your problem.",
        "Please tell me what's been bothering you.",
        "Is something troubling you?"
    ]
    
    private let fallbacks = [
        "Please go on.",
        "Tell me more about that.",
        "Can you elaborate on that?",
        "I see.",
        "Very interesting.",
        "I'm not sure I understand you fully.",
        "What does that suggest to you?",
        "Do you feel strongly about discussing such things?",
        "That is interesting. Please continue.",
        "Tell me more.",
        "Does talking about this bother you?"
    ]
    
    private var fallbackIndex = 0
    
    init() {
        setupSubstitutions()
        setupKeywords()
    }
    
    func greeting() -> String {
        greetings.randomElement() ?? greetings[0]
    }
    
    func respond(to input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return "Please say something."
        }
        
        let processed = preProcess(trimmed)
        
        // Find keywords sorted by priority
        let foundKeywords = findKeywords(in: processed)
        
        // Try each keyword
        for keyword in foundKeywords {
            if let response = tryKeyword(keyword, in: processed) {
                return response
            }
        }
        
        // Try memory
        if !memory.isEmpty {
            let response = memory.removeFirst()
            return response
        }
        
        // Fall back
        return nextFallback()
    }
    
    // MARK: - Pre-processing
    
    private func preProcess(_ input: String) -> String {
        var text = input.lowercased()
        // Remove punctuation except apostrophes
        text = text.replacingOccurrences(of: "[^a-z0-9 ']", with: " ", options: .regularExpression)
        // Collapse whitespace
        text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        
        // Apply pre-substitutions
        let words = text.split(separator: " ").map(String.init)
        let substituted = words.map { word -> String in
            for (from, to) in preSubstitutions {
                if word == from { return to }
            }
            return word
        }
        return substituted.joined(separator: " ")
    }
    
    // MARK: - Post-processing (for reflected phrases)
    
    private func postProcess(_ text: String) -> String {
        let words = text.split(separator: " ").map(String.init)
        let substituted = words.map { word -> String in
            for (from, to) in postSubstitutions {
                if word == from { return to }
            }
            return word
        }
        return substituted.joined(separator: " ")
    }
    
    // MARK: - Keyword finding
    
    private func findKeywords(in text: String) -> [Keyword] {
        let words = Set(text.split(separator: " ").map(String.init))
        var found: [Keyword] = []
        
        for keyword in keywords {
            if words.contains(keyword.word) {
                found.append(keyword)
            }
        }
        
        // Sort by priority (highest first)
        found.sort { $0.priority > $1.priority }
        return found
    }
    
    // MARK: - Pattern matching
    
    private func tryKeyword(_ keyword: Keyword, in text: String) -> String? {
        for (dIdx, decomp) in keyword.decompositionRules.enumerated() {
            if let captured = matchDecomposition(decomp.pattern, in: text) {
                let key = "\(keyword.word)_\(dIdx)"
                let rIdx = reassemblyIndices[key] ?? 0
                let reassembly = decomp.reassemblyRules[rIdx % decomp.reassemblyRules.count]
                reassemblyIndices[key] = (rIdx + 1) % decomp.reassemblyRules.count
                
                // Check if it's a "goto" rule
                if reassembly.hasPrefix("goto ") {
                    let target = String(reassembly.dropFirst(5))
                    if let targetKeyword = keywords.first(where: { $0.word == target }) {
                        return tryKeyword(targetKeyword, in: text)
                    }
                }
                
                // Check if it should be stored in memory
                if reassembly.hasPrefix("memory ") {
                    let memResponse = String(reassembly.dropFirst(7))
                    let assembled = assembleResponse(memResponse, with: captured)
                    memory.append(assembled)
                    continue
                }
                
                return assembleResponse(reassembly, with: captured)
            }
        }
        return nil
    }
    
    private func matchDecomposition(_ pattern: String, in text: String) -> [String]? {
        let patternParts = pattern.split(separator: " ").map(String.init)
        let textWords = text.split(separator: " ").map(String.init)
        
        var captures: [String] = []
        return matchRecursive(patternParts: patternParts, patternIndex: 0,
                            textWords: textWords, textIndex: 0,
                            captures: &captures) ? captures : nil
    }
    
    private func matchRecursive(patternParts: [String], patternIndex: Int,
                               textWords: [String], textIndex: Int,
                               captures: inout [String]) -> Bool {
        // Base case: both exhausted
        if patternIndex >= patternParts.count && textIndex >= textWords.count {
            return true
        }
        
        // Pattern exhausted but text remains
        if patternIndex >= patternParts.count {
            return false
        }
        
        let part = patternParts[patternIndex]
        
        if part == "*" {
            // Wildcard matches zero or more words
            // Try matching 0 to remaining words
            for endIdx in textIndex...textWords.count {
                var testCaptures = captures
                let captured = textWords[textIndex..<endIdx].joined(separator: " ")
                testCaptures.append(captured)
                if matchRecursive(patternParts: patternParts, patternIndex: patternIndex + 1,
                                 textWords: textWords, textIndex: endIdx,
                                 captures: &testCaptures) {
                    captures = testCaptures
                    return true
                }
            }
            return false
        } else if part.hasPrefix("@") {
            // Synonym group
            let synName = String(part.dropFirst())
            if let synWords = synonyms[synName] {
                if textIndex < textWords.count && synWords.contains(textWords[textIndex]) {
                    return matchRecursive(patternParts: patternParts, patternIndex: patternIndex + 1,
                                        textWords: textWords, textIndex: textIndex + 1,
                                        captures: &captures)
                }
            }
            return false
        } else {
            // Literal match
            if textIndex < textWords.count && textWords[textIndex] == part {
                return matchRecursive(patternParts: patternParts, patternIndex: patternIndex + 1,
                                    textWords: textWords, textIndex: textIndex + 1,
                                    captures: &captures)
            }
            return false
        }
    }
    
    private func assembleResponse(_ template: String, with captures: [String]) -> String {
        var result = template
        for (idx, capture) in captures.enumerated() {
            let placeholder = "(\(idx + 1))"
            let reflected = postProcess(capture)
            result = result.replacingOccurrences(of: placeholder, with: reflected)
        }
        // Capitalize first letter
        if let first = result.first {
            result = first.uppercased() + result.dropFirst()
        }
        return result
    }
    
    private func nextFallback() -> String {
        let response = fallbacks[fallbackIndex % fallbacks.count]
        fallbackIndex += 1
        return response
    }
    
    // MARK: - Setup
    
    private func setupSubstitutions() {
        // Pre-substitutions: applied before pattern matching to normalize input
        preSubstitutions = [
            ("dont", "don't"),
            ("cant", "can't"),
            ("wont", "won't"),
            ("recollect", "remember"),
            ("recall", "remember"),
            ("dreamt", "dreamed"),
            ("dreams", "dream"),
            ("maybe", "perhaps"),
            ("certainly", "yes"),
            ("machine", "computer"),
            ("machines", "computer"),
            ("computers", "computer"),
            ("were", "was"),
            ("you're", "you are"),
            ("i'm", "i am"),
            ("same", "alike"),
            ("identical", "alike"),
            ("equivalent", "alike"),
        ]
        
        // Post-substitutions: applied to captured text for reflection
        postSubstitutions = [
            ("i", "you"),
            ("me", "you"),
            ("my", "your"),
            ("myself", "yourself"),
            ("am", "are"),
            ("you", "i"),
            ("your", "my"),
            ("yourself", "myself"),
            ("are", "am"),
            ("was", "were"),
            ("i'm", "you are"),
            ("you're", "i am"),
            ("mine", "yours"),
            ("yours", "mine"),
        ]
        
        // Synonyms
        synonyms = [
            "belief": ["feel", "think", "believe", "wish"],
            "family": ["mother", "mom", "father", "dad", "sister", "brother", "wife", "husband", "children", "child"],
            "desire": ["want", "need", "desire", "wish"],
            "sad": ["sad", "unhappy", "depressed", "sick", "miserable"],
            "happy": ["happy", "elated", "glad", "better", "pleased"],
            "everyone": ["everyone", "everybody", "nobody", "noone"],
        ]
    }
    
    private func setupKeywords() {
        keywords = [
            // Highest priority keywords
            Keyword(word: "sorry", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Please don't apologize.",
                    "Apologies are not necessary.",
                    "I've told you that apologies are not required.",
                    "It did not bother me. Please continue."
                ])
            ]),
            
            Keyword(word: "apologize", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto sorry"
                ])
            ]),
            
            Keyword(word: "remember", priority: 5, decompositionRules: [
                DecompositionRule(pattern: "* i remember *", reassemblyRules: [
                    "Do you often think of (2)?",
                    "Does thinking of (2) bring anything else to mind?",
                    "What else do you recollect?",
                    "Why do you remember (2) just now?",
                    "What in the present situation reminds you of (2)?",
                    "What is the connection between me and (2)?",
                ]),
                DecompositionRule(pattern: "* do you remember *", reassemblyRules: [
                    "Did you think I would forget (2)?",
                    "Why do you think I should recall (2) now?",
                    "What about (2)?",
                    "You mentioned (2).",
                ]),
            ]),
            
            Keyword(word: "forget", priority: 5, decompositionRules: [
                DecompositionRule(pattern: "* i forget *", reassemblyRules: [
                    "Can you think of why you might forget (2)?",
                    "Why can't you remember (2)?",
                    "How often do you think of (2)?",
                    "Does it bother you to forget that?",
                    "Could it be a mental block?",
                    "Are you generally forgetful?",
                ]),
                DecompositionRule(pattern: "* did you forget *", reassemblyRules: [
                    "Why do you ask?",
                    "Are you sure you told me?",
                    "Would it bother you if I forgot (2)?",
                    "Why should I recall (2) just now?",
                ]),
            ]),
            
            Keyword(word: "if", priority: 3, decompositionRules: [
                DecompositionRule(pattern: "* if *", reassemblyRules: [
                    "Do you think it's likely that (2)?",
                    "Do you wish that (2)?",
                    "What do you know about (2)?",
                    "Really, if (2)?",
                    "What would you do if (2)?",
                    "But what are the chances that (2)?",
                    "What does this speculation lead to?",
                ]),
            ]),
            
            Keyword(word: "dreamed", priority: 4, decompositionRules: [
                DecompositionRule(pattern: "* i dreamed *", reassemblyRules: [
                    "Really, (2)?",
                    "Have you ever fantasized (2) while you were awake?",
                    "Have you ever dreamed (2) before?",
                    "What does this dream suggest to you?",
                    "Do you dream often?",
                    "What persons appear in your dreams?",
                    "Do you believe that dreams have something to do with your problem?",
                ]),
            ]),
            
            Keyword(word: "dream", priority: 3, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "What does that dream suggest to you?",
                    "Do you dream often?",
                    "What persons appear in your dreams?",
                    "Do you believe that dreams have something to do with your problem?",
                ]),
            ]),
            
            Keyword(word: "perhaps", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "You don't seem quite certain.",
                    "Why the uncertain tone?",
                    "Can't you be more positive?",
                    "You aren't sure?",
                    "Don't you know?",
                ]),
            ]),
            
            Keyword(word: "name", priority: 15, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "I am not interested in names.",
                    "I've told you before, I don't care about names -- please continue.",
                ]),
            ]),
            
            Keyword(word: "hello", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "How do you do. Please state your problem.",
                    "Hi. What seems to be your problem?",
                ]),
            ]),
            
            Keyword(word: "hi", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto hello"
                ]),
            ]),
            
            Keyword(word: "computer", priority: 50, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Do computers worry you?",
                    "Why do you mention computers?",
                    "What do you think machines have to do with your problem?",
                    "Don't you think computers can help people?",
                    "What about machines worries you?",
                    "What do you think about machines?",
                ]),
            ]),
            
            Keyword(word: "am", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* am i *", reassemblyRules: [
                    "Do you believe you are (2)?",
                    "Would you want to be (2)?",
                    "Do you wish I would tell you you are (2)?",
                    "What would it mean if you were (2)?",
                ]),
                DecompositionRule(pattern: "* i am *", reassemblyRules: [
                    "Is it because you are (2) that you came to me?",
                    "How long have you been (2)?",
                    "Do you believe it is normal to be (2)?",
                    "Do you enjoy being (2)?",
                    "Do you know anyone else who is (2)?",
                ]),
            ]),
            
            Keyword(word: "are", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* are you *", reassemblyRules: [
                    "Why are you interested in whether I am (2) or not?",
                    "Would you prefer if I weren't (2)?",
                    "Perhaps I am (2) in your fantasies.",
                    "Do you sometimes think I am (2)?",
                ]),
                DecompositionRule(pattern: "* you are *", reassemblyRules: [
                    "What makes you think I am (2)?",
                    "Does it please you to believe I am (2)?",
                    "Do you sometimes wish you were (2)?",
                    "Perhaps you would like to be (2).",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Did you think they might not be (1)?",
                    "Would you like it if they were not (1)?",
                    "What if they were not (1)?",
                    "Are they always (1)?",
                ]),
            ]),
            
            Keyword(word: "your", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "* your *", reassemblyRules: [
                    "Why are you concerned over my (2)?",
                    "What about your own (2)?",
                    "Are you worried about someone else's (2)?",
                    "Really, my (2)?",
                ]),
            ]),
            
            Keyword(word: "was", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "* was i *", reassemblyRules: [
                    "What if you were (2)?",
                    "Do you think you were (2)?",
                    "Were you (2)?",
                    "What would it mean if you were (2)?",
                    "What does (2) suggest to you?",
                ]),
                DecompositionRule(pattern: "* i was *", reassemblyRules: [
                    "Were you really?",
                    "Why do you tell me you were (2) now?",
                    "Perhaps I already knew you were (2).",
                ]),
                DecompositionRule(pattern: "* was you *", reassemblyRules: [
                    "Would you like to believe I was (2)?",
                    "What suggests that I was (2)?",
                    "What do you think?",
                    "Perhaps I was (2).",
                    "What if I had been (2)?",
                ]),
            ]),
            
            Keyword(word: "i", priority: 0, decompositionRules: [
                DecompositionRule(pattern: "* i @desire *", reassemblyRules: [
                    "What would it mean to you if you got (3)?",
                    "Why do you want (3)?",
                    "Suppose you got (3) soon. What then?",
                    "What if you never got (3)?",
                    "What would getting (3) mean to you?",
                    "What does wanting (3) have to do with this discussion?",
                ]),
                DecompositionRule(pattern: "* i am * @sad *", reassemblyRules: [
                    "I am sorry to hear that you are (3).",
                    "Do you think coming here will help you not to be (3)?",
                    "I'm sure it's not pleasant to be (3).",
                    "Can you explain what made you (3)?",
                ]),
                DecompositionRule(pattern: "* i am * @happy *", reassemblyRules: [
                    "How have I helped you to be (3)?",
                    "Has your treatment made you (3)?",
                    "What makes you (3) just now?",
                    "Can you explain why you are suddenly (3)?",
                ]),
                DecompositionRule(pattern: "* i was *", reassemblyRules: [
                    "goto was"
                ]),
                DecompositionRule(pattern: "* i @belief i *", reassemblyRules: [
                    "Do you really think so?",
                    "But you are not sure you (3)?",
                    "Do you really doubt you (3)?",
                ]),
                DecompositionRule(pattern: "* i @belief *", reassemblyRules: [
                    "Do you really think so?",
                    "But you are not sure (3)?",
                    "You are not certain that (3)?",
                ]),
                DecompositionRule(pattern: "* i * you *", reassemblyRules: [
                    "Perhaps in your fantasies we (2) each other.",
                    "Do you wish to (2) me?",
                    "You seem to need to (2) me.",
                    "Do you (2) anyone else?",
                ]),
                DecompositionRule(pattern: "* i can't *", reassemblyRules: [
                    "How do you know that you can't (2)?",
                    "Have you tried?",
                    "Perhaps you could (2) now.",
                    "Do you really want to be able to (2)?",
                    "What if you could (2)?",
                ]),
                DecompositionRule(pattern: "* i don't *", reassemblyRules: [
                    "Don't you really (2)?",
                    "Why don't you (2)?",
                    "Do you wish to be able to (2)?",
                    "Does that trouble you?",
                ]),
                DecompositionRule(pattern: "* i feel *", reassemblyRules: [
                    "Tell me more about such feelings.",
                    "Do you often feel (2)?",
                    "Do you enjoy feeling (2)?",
                    "Of what does feeling (2) remind you?",
                ]),
                DecompositionRule(pattern: "* i am *", reassemblyRules: [
                    "goto am"
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "You say (1)?",
                    "Can you elaborate on that?",
                    "Do you say (1) for some special reason?",
                    "That's quite interesting.",
                ]),
            ]),
            
            Keyword(word: "you", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* you remind me of *", reassemblyRules: [
                    "What resemblance do you see between me and (2)?",
                    "What makes you think of (2)?",
                    "Could there really be some connection?",
                    "How?",
                ]),
                DecompositionRule(pattern: "* you are *", reassemblyRules: [
                    "What makes you think I am (2)?",
                    "Does it please you to believe I am (2)?",
                    "Do you sometimes wish you were (2)?",
                    "Perhaps you would like to be (2).",
                ]),
                DecompositionRule(pattern: "* you * me *", reassemblyRules: [
                    "Why do you think I (2) you?",
                    "You like to think I (2) you -- don't you?",
                    "What makes you think I (2) you?",
                    "Really, I (2) you?",
                    "Do you wish to believe I (2) you?",
                    "Suppose I did (2) you -- what would that mean?",
                    "Does someone else believe I (2) you?",
                ]),
                DecompositionRule(pattern: "* you *", reassemblyRules: [
                    "We were discussing you -- not me.",
                    "Oh, I (2)?",
                    "You're not really talking about me -- are you?",
                    "What are your feelings now?",
                ]),
            ]),
            
            Keyword(word: "yes", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "You seem to be quite positive.",
                    "You are sure.",
                    "I see.",
                    "I understand.",
                ]),
            ]),
            
            Keyword(word: "no", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* no *", reassemblyRules: [
                    "Are you saying no just to be negative?",
                    "You are being a bit negative.",
                    "Why not?",
                    "Why 'no'?",
                ]),
            ]),
            
            Keyword(word: "my", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "* my * @family *", reassemblyRules: [
                    "Tell me more about your family.",
                    "Who else in your family (4)?",
                    "Your (3)?",
                    "What else comes to mind when you think of your (3)?",
                ]),
                DecompositionRule(pattern: "* my *", reassemblyRules: [
                    "Your (2)?",
                    "Why do you say your (2)?",
                    "Does that suggest anything else which belongs to you?",
                    "Is it important to you that your (2)?",
                    "memory Let's discuss further why your (2).",
                    "memory Earlier you said your (2).",
                ]),
            ]),
            
            Keyword(word: "can", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* can you *", reassemblyRules: [
                    "You believe I can (2) don't you?",
                    "You want me to be able to (2).",
                    "Perhaps you would like to be able to (2) yourself.",
                ]),
                DecompositionRule(pattern: "* can i *", reassemblyRules: [
                    "Whether or not you can (2) depends on you more than on me.",
                    "Do you want to be able to (2)?",
                    "Perhaps you don't want to (2).",
                ]),
            ]),
            
            Keyword(word: "what", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Why do you ask?",
                    "Does that question interest you?",
                    "What is it you really want to know?",
                    "Are such questions much on your mind?",
                    "What answer would please you most?",
                    "What do you think?",
                    "What comes to mind when you ask that?",
                    "Have you asked anyone else?",
                ]),
            ]),
            
            Keyword(word: "who", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto what"
                ]),
            ]),
            
            Keyword(word: "where", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto what"
                ]),
            ]),
            
            Keyword(word: "when", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto what"
                ]),
            ]),
            
            Keyword(word: "how", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto what"
                ]),
            ]),
            
            Keyword(word: "because", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Is that the real reason?",
                    "Don't any other reasons come to mind?",
                    "Does that reason seem to explain anything else?",
                    "What other reasons might there be?",
                ]),
            ]),
            
            Keyword(word: "why", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "* why don't you *", reassemblyRules: [
                    "Do you believe I don't (2)?",
                    "Perhaps I will (2) in good time.",
                    "Should you (2) yourself?",
                    "You want me to (2)?",
                ]),
                DecompositionRule(pattern: "* why can't i *", reassemblyRules: [
                    "Do you think you should be able to (2)?",
                    "Do you want to be able to (2)?",
                    "Do you believe this will help you to (2)?",
                    "Have you any idea why you can't (2)?",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto what"
                ]),
            ]),
            
            Keyword(word: "everyone", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "* @everyone *", reassemblyRules: [
                    "Really, (2)?",
                    "Surely not (2).",
                    "Can you think of anyone in particular?",
                    "Who, for example?",
                    "Are you thinking of a very special person?",
                    "Who, may I ask?",
                    "Someone special perhaps?",
                    "You have a particular person in mind, don't you?",
                    "Who do you think you're talking about?",
                ]),
            ]),
            
            Keyword(word: "everybody", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto everyone"
                ]),
            ]),
            
            Keyword(word: "nobody", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto everyone"
                ]),
            ]),
            
            Keyword(word: "always", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Can you think of a specific example?",
                    "When?",
                    "What incident are you thinking of?",
                    "Really, always?",
                ]),
            ]),
            
            Keyword(word: "alike", priority: 10, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "In what way?",
                    "What resemblance do you see?",
                    "What does that similarity suggest to you?",
                    "What other connections do you see?",
                    "What do you suppose that resemblance means?",
                    "What is the connection, do you suppose?",
                    "Could there really be some connection?",
                    "How?",
                ]),
            ]),
            
            Keyword(word: "like", priority: 10, decompositionRules: [
                DecompositionRule(pattern: "* @belief * like *", reassemblyRules: [
                    "goto alike"
                ]),
                DecompositionRule(pattern: "* is * like *", reassemblyRules: [
                    "goto alike"
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto alike"
                ]),
            ]),
            
            Keyword(word: "different", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "How is it different?",
                    "What differences do you see?",
                    "What does that difference suggest to you?",
                    "Does that distinction seem important?",
                ]),
            ]),
            
            Keyword(word: "mother", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Tell me more about your mother.",
                    "What was your relationship with your mother like?",
                    "How do you feel about your mother?",
                    "How does this relate to your feelings today?",
                    "Good family relations are important.",
                ]),
            ]),
            
            Keyword(word: "mom", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto mother"
                ]),
            ]),
            
            Keyword(word: "father", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Tell me more about your father.",
                    "How did your father make you feel?",
                    "How do you feel about your father?",
                    "Does your relationship with your father relate to your feelings today?",
                    "Do you have trouble showing affection with your family?",
                ]),
            ]),
            
            Keyword(word: "dad", priority: 2, decompositionRules: [
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto father"
                ]),
            ]),
            
            Keyword(word: "want", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* i want *", reassemblyRules: [
                    "What would it mean to you if you got (2)?",
                    "Why do you want (2)?",
                    "Suppose you got (2) soon. What then?",
                    "What if you never got (2)?",
                    "I sometimes also want (2).",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Why do you want that?",
                    "What would it mean to you?",
                    "What would that give you?",
                ]),
            ]),
            
            Keyword(word: "need", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* i need *", reassemblyRules: [
                    "Why do you need (2)?",
                    "Would it really help you to get (2)?",
                    "Are you sure you need (2)?",
                    "What would getting (2) mean to you?",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "goto want"
                ]),
            ]),
            
            Keyword(word: "think", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* i think *", reassemblyRules: [
                    "Do you really think so?",
                    "But you are not sure (2)?",
                    "Do you doubt (2)?",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Do you really think so?",
                    "Tell me more about what you think.",
                ]),
            ]),
            
            Keyword(word: "feel", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* i feel *", reassemblyRules: [
                    "Tell me more about such feelings.",
                    "Do you often feel (2)?",
                    "Do you enjoy feeling (2)?",
                    "Of what does feeling (2) remind you?",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "Tell me more about your feelings.",
                    "What other feelings do you have?",
                ]),
            ]),
            
            Keyword(word: "wish", priority: 1, decompositionRules: [
                DecompositionRule(pattern: "* i wish *", reassemblyRules: [
                    "Why do you wish (2)?",
                    "Do you wish (2) often?",
                    "What would it mean if (2)?",
                ]),
                DecompositionRule(pattern: "*", reassemblyRules: [
                    "What does this wish suggest to you?",
                    "goto want"
                ]),
            ]),
        ]
    }
}

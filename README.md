# ELIZA

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%2026%2B%20%7C%20macOS%2016%2B-blue" alt="Platform">
  <img src="https://img.shields.io/badge/swift-6.0-orange" alt="Swift">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
</p>

<p align="center">
  A faithful reproduction of Joseph Weizenbaum's <strong>ELIZA</strong> (1966) — the world's first chatbot — wrapped in a modern iOS 26 SwiftUI interface.
</p>

---

## About

**ELIZA** was created at MIT between 1964 and 1966 by Joseph Weizenbaum. It is one of the earliest programs to attempt natural language processing and simulates a Rogerian psychotherapist using the **DOCTOR** script.

This project is a complete, faithful reimplementation of the original algorithm with all its keyword rules, pattern matching, pronoun reflection, and memory system — presented through a state-of-the-art SwiftUI chat interface.

## Features

- 🧠 **Faithful DOCTOR Script** — Full keyword/priority system with 50+ keywords, decomposition patterns, and reassembly rules matching the 1966 original
- 💬 **Modern Chat UI** — iOS 26 SwiftUI interface with message bubbles, typing indicators, and smooth animations
- 🔄 **Pronoun Reflection** — Automatic I↔you, my↔your substitution as in the original
- 📝 **Memory System** — ELIZA remembers earlier statements for later use
- 🔗 **Goto Directives** — Keywords can redirect to other keyword rules
- 📚 **Synonym Groups** — Supports family, belief, desire, emotion synonyms
- 🌐 **Cross-Platform** — Runs on iOS 26+ and macOS 16+

## Screenshots

| Chat | About |
|------|-------|
| Modern chat bubble interface with typing indicator | Historical information about ELIZA |

## Architecture

```
Eliza/
├── ElizaApp.swift        # App entry point
├── ContentView.swift     # Root view
├── ChatView.swift        # Chat UI (messages, input, typing indicator)
├── ElizaEngine.swift     # Core ELIZA algorithm & DOCTOR script
└── Assets.xcassets/      # App assets
```

### How the Engine Works

```mermaid
flowchart TD
    A[User Input] --> B[Pre-processing]
    B --> C[Keyword Extraction & Priority Sort]
    C --> D[Pattern Decomposition]
    D --> E{Match Found?}
    E -->|Yes| F[Apply Reassembly Rule]
    E -->|No| G{Memory Available?}
    G -->|Yes| H[Use Stored Response]
    G -->|No| I[Fallback Response]
    F --> J[Post-process / Reflect Pronouns]
    J --> K[Output Response]
    H --> K
    I --> K
```

### Algorithm Details

1. **Pre-processing**: Normalize input, apply substitutions (e.g., "don't" → "don't", "recall" → "remember")
2. **Keyword Search**: Find all keywords in input, sort by priority (highest first)
3. **Decomposition**: For each keyword, try decomposition patterns (with wildcards `*` and synonym groups `@`)
4. **Reassembly**: Use captured groups to fill response templates with reflected pronouns
5. **Memory**: Some rules store responses for later use when no keyword matches
6. **Goto**: Rules can redirect to another keyword's decomposition set

## Requirements

- Xcode 26+
- iOS 26+ / macOS 16+
- Swift 6.0+

## Building

1. Clone the repository
2. Open `Eliza.xcodeproj` in Xcode
3. Select your target device/simulator
4. Build and run (⌘R)

## Historical Context

Joseph Weizenbaum published ELIZA in January 1966 in the paper:

> Weizenbaum, J. (1966). "ELIZA—a computer program for the study of natural language communication between man and machine." *Communications of the ACM*, 9(1), 36–45.

Weizenbaum was surprised that people attributed human-like understanding to the program. This "ELIZA effect" — the tendency to unconsciously assume computer behaviors are analogous to human behaviors — led him to write *Computer Power and Human Reason* (1976), questioning the appropriate limits of computing.

## Credits & Acknowledgments

### Original Work

- **Joseph Weizenbaum** (1923–2008) — Creator of ELIZA at MIT, 1964–1966
- **MIT Artificial Intelligence Laboratory** — Where ELIZA was developed
- The original DOCTOR script and algorithm as published in *Communications of the ACM*, January 1966

### This Implementation

- **Baptiste Dajon** — iOS implementation and SwiftUI interface
- **GitHub Copilot** — AI pair programming assistant

### References & Inspirations

- Weizenbaum, J. (1966). "[ELIZA—a computer program for the study of natural language communication between man and machine](https://dl.acm.org/doi/10.1145/365153.365168)." *Communications of the ACM*, 9(1), 36–45.
- Weizenbaum, J. (1976). *Computer Power and Human Reason: From Judgment to Calculation*. W.H. Freeman and Company.
- [elizabot.js](http://www.masswerk.at/elizabot/) by Norbert Landsteiner — JavaScript implementation reference
- [The original ELIZA source](https://sites.google.com/view/elizagen-org/the-original-eliza) — elizagen.org archive

### Tools & Technologies

- [Swift](https://swift.org) — Programming language by Apple
- [SwiftUI](https://developer.apple.com/swiftui/) — Declarative UI framework by Apple
- [Xcode](https://developer.apple.com/xcode/) — IDE by Apple
- [GitHub Copilot](https://github.com/features/copilot) — AI coding assistant by GitHub

## Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### Areas for Contribution

- Additional keyword rules from the original DOCTOR script
- Localization / translations
- Accessibility improvements
- Additional ELIZA scripts beyond DOCTOR
- Unit tests for pattern matching

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

The original ELIZA algorithm and DOCTOR script are in the public domain as an academic publication from 1966.

---

<p align="center">
  <em>"The question is not whether intelligent machines can have any emotions but whether machines can be intelligent without any emotions."</em><br>
  — Marvin Minsky (Weizenbaum's colleague at MIT)
</p>

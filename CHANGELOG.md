# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-06-01

### Added

- Complete ELIZA engine with faithful DOCTOR script reproduction
  - 50+ keywords with priority system
  - Decomposition and reassembly pattern matching
  - Wildcard (`*`) and synonym group (`@`) support
  - Pronoun reflection (I↔you, my↔your)
  - Memory system for delayed responses
  - Goto directives between keyword rules
- Modern SwiftUI chat interface
  - Message bubbles with timestamps
  - Animated typing indicator
  - Auto-scrolling conversation
  - Keyboard-aware input bar
  - Reset conversation button
- About screen with historical context
- Cross-platform support (iOS 26+, macOS 16+)
- Open-source documentation (README, LICENSE, CONTRIBUTING)

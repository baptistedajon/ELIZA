# Contributing to ELIZA

Thank you for your interest in contributing! This project aims to be a faithful reproduction of Weizenbaum's 1966 ELIZA with a modern iOS interface.

## How to Contribute

### Reporting Bugs

- Use GitHub Issues to report bugs
- Include steps to reproduce, expected vs. actual behavior
- Include your iOS/macOS version and device

### Suggesting Enhancements

- Open an issue describing the enhancement
- Explain why it would be useful
- Consider whether it aligns with historical faithfulness

### Pull Requests

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Development Guidelines

### Code Style

- Follow Swift conventions and the [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- Use SwiftUI's declarative patterns
- Keep views small and composable
- Comment non-obvious algorithm logic

### Historical Accuracy

When adding or modifying ELIZA rules:

- Reference the original 1966 paper when possible
- Document which rules come from the original DOCTOR script vs. later additions
- Clearly mark any extensions that go beyond the original

### Testing

- Add unit tests for new pattern matching rules
- Verify that existing conversations still produce expected responses
- Test on both iOS and macOS targets

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](https://www.contributor-covenant.org/version/2/1/code_of_conduct/). By participating, you are expected to uphold this code.

## Questions?

Feel free to open an issue for any questions about contributing.

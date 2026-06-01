//
//  ChatView.swift
//  Eliza
//
//  Modern iOS 26 SwiftUI chat interface for ELIZA.
//

import SwiftUI

/// A single message in the chat
struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let timestamp: Date
    
    init(text: String, isUser: Bool) {
        self.text = text
        self.isUser = isUser
        self.timestamp = Date()
    }
}

/// The main chat view
struct ChatView: View {
    @State private var engine = ElizaEngine()
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var isTyping = false
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                chatMessages
                inputBar
            }
            .navigationTitle("ELIZA")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        resetConversation()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    infoButton
                }
            }
            #else
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        resetConversation()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    infoButton
                }
            }
            #endif
        }
        .onAppear {
            startConversation()
        }
    }
    
    // MARK: - Chat Messages
    
    private var chatMessages: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }
                    
                    if isTyping {
                        TypingIndicator()
                            .id("typing")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            #if os(iOS)
            .scrollDismissesKeyboard(.interactively)
            #endif
            .onChange(of: messages.count) {
                withAnimation(.easeOut(duration: 0.3)) {
                    if isTyping {
                        proxy.scrollTo("typing", anchor: .bottom)
                    } else if let lastMessage = messages.last {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: isTyping) {
                withAnimation(.easeOut(duration: 0.3)) {
                    if isTyping {
                        proxy.scrollTo("typing", anchor: .bottom)
                    } else if let lastMessage = messages.last {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    // MARK: - Input Bar
    
    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Type a message...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .focused($isInputFocused)
                .onSubmit {
                    sendMessage()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.gray.opacity(0.15))
                )
            
            Button(action: sendMessage) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.gray : Color.accentColor)
            }
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        )
    }
    
    // MARK: - Info Button
    
    private var infoButton: some View {
        NavigationLink {
            AboutView()
        } label: {
            Image(systemName: "info.circle")
        }
    }
    
    // MARK: - Actions
    
    private func startConversation() {
        let greeting = engine.greeting()
        messages.append(ChatMessage(text: greeting, isUser: false))
    }
    
    private func resetConversation() {
        messages.removeAll()
        startConversation()
    }
    
    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        // Add user message
        messages.append(ChatMessage(text: text, isUser: true))
        inputText = ""
        
        // Simulate typing delay
        isTyping = true
        let delay = Double.random(in: 0.5...1.5)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            let response = engine.respond(to: text)
            isTyping = false
            messages.append(ChatMessage(text: response, isUser: false))
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser { Spacer(minLength: 60) }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(message.isUser ? Color.accentColor : Color.gray.opacity(0.2))
                    )
                    .foregroundStyle(message.isUser ? .white : .primary)
                
                Text(message.timestamp, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            
            if !message.isUser { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animating = false
    
    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .offset(y: animating ? -4 : 2)
                        .animation(
                            .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.15),
                            value: animating
                        )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.gray.opacity(0.2))
            )
            
            Spacer()
        }
        .onAppear { animating = true }
    }
}

// MARK: - About View

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .center, spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.tint)
                    
                    Text("ELIZA")
                        .font(.largeTitle.bold())
                    
                    Text("1966 · Joseph Weizenbaum · MIT")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 10)
                
                GroupBox("About") {
                    Text("ELIZA is an early natural language processing program created at MIT between 1964 and 1966. It simulates a Rogerian psychotherapist by using pattern matching and substitution to process user inputs and generate responses.\n\nThis is a faithful reproduction of the original DOCTOR script, which was the most famous script used with ELIZA.")
                        .font(.body)
                }
                
                GroupBox("How It Works") {
                    Text("ELIZA works by:\n\n1. Scanning input for keywords with assigned priorities\n2. Applying decomposition rules to match sentence patterns\n3. Using reassembly rules to construct responses\n4. Reflecting pronouns (I → you, my → your)\n5. Storing phrases in memory for later use when no keyword matches")
                        .font(.body)
                }
                
                GroupBox("Historical Note") {
                    Text("Weizenbaum was surprised by the number of people who attributed human-like feelings to the program. This led him to reflect deeply on the relationship between humans and machines, and he later wrote 'Computer Power and Human Reason' (1976) discussing these concerns.")
                        .font(.body)
                }
            }
            .padding()
        }
        .navigationTitle("About ELIZA")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

#Preview {
    ChatView()
}

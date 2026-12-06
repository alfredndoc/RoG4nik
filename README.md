**Dr4gonik Hub** is an AI-powered software overlay and Lua sandbox workspace designed for Roblox. It operates as a responsive, draggable desktop/mobile/gamepad-ready window inside the game, acting as an AI scripting assistant and local script execution environment.

### What it does:
*   **AI-Powered Scripting:** Integrates with DeepSeek, OpenAI, Gemini, Groq, OpenRouter, Token Harbor, and custom OpenAI-compatible endpoints.
*   **Automated Tool-Loop (`[EXECUTE]` / `[INSPECT]`):** Tagged code blocks run in the built-in sandbox, capture `print()`/`warn()` outputs, and feed results back to the AI automatically.
*   **Unified Glass & Solid UI Architecture:** Translucent smoked glass panels with animated 3-stop backdrop gradients, luminous rim strokes, geometric vector icons, and a **Glass Shell Transparency** toggle in Settings that switches cleanly to solid opaque surfaces using the same theme tokens and layout.
*   **Accessibility & Cross-Device Support:** Supports `PreferredTextSize` & manual text scaling (`85%`–`130%`), High-Contrast mode, Reduced Motion (`ReducedMotionEnabled` + manual override), responsive mobile drawer reflow (`< 680px`), and full gamepad focus navigation.
*   **Upgraded Chat & Markdown:** Renders timestamps, role/model tags, copy actions, quick filters (`All`, `Chat`, `Tools`, `Errors`), live message search, mute notifications toggle, syntax-highlighted code blocks, and smart auto-scroll with jump-to-latest.
*   **Session & Script Persistence:** Uses executor file APIs (`readfile`, `writefile`, `listfiles`, `delfile`, `makefolder`) to persist settings, conversations, notes, and saved scripts.

### Requirements:
*   A Roblox executor with `loadstring`, `game:HttpGet`, and file I/O capabilities (`writefile`, `readfile`).
*   An API key from a supported AI provider.

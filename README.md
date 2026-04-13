# 🧠 LocalLLMChat — On-Device AI Chat for iOS

A fully private, offline-capable AI chat app for iPhone and iPad. All inference runs locally using **llama.cpp** with Metal GPU acceleration. Nothing leaves your device.

---

## ✨ Features

- **100% On-Device** — no API keys, no server, no data collection
- **Metal GPU Acceleration** — Apple Neural Engine + GPU via llama.cpp
- **5 Curated Models** — from tiny 1.5GB to powerful 4.7GB
- **Download Manager** — in-app download with progress, pause, delete
- **Multi-Conversation** — persistent chat history stored on device
- **Streaming Output** — token-by-token response like ChatGPT
- **iOS 17+ / iPadOS 17+** — SwiftUI with modern concurrency

---

## 📱 Supported Models

| Model | Size | RAM | Best For |
|-------|------|-----|----------|
| **Gemma 2 2B** ⭐ | 1.5 GB | 2.5 GB | All iPhones (iPhone 11+) |
| **Phi-3 Mini 3.8B** ⭐ | 2.2 GB | 3.0 GB | All iPhones (iPhone 12+) |
| **Llama 3.2 3B** | 2.0 GB | 3.5 GB | iPhone 12+ |
| **Mistral 7B** | 4.1 GB | 6.0 GB | iPhone 15 Pro / iPad |
| **Llama 3 8B** | 4.7 GB | 7.0 GB | iPhone 15 Pro Max / iPad Pro |

> **Recommended for most users:** Phi-3 Mini — it punches well above its size.

---

## 🛠 Setup Instructions

### Requirements
- **macOS 14+** with **Xcode 15.3+**
- **Apple Developer account** (free works for device testing)
- Physical iPhone/iPad with iOS 17+ (recommended; simulator too slow for LLMs)

### Steps

#### 1. Open the project
```bash
open LocalLLMChat.xcodeproj
```

#### 2. Add the llama.swift Package
In Xcode:
1. `File → Add Package Dependencies...`
2. Enter: `https://github.com/mattt/llama.swift`
3. Select the latest **Up to Next Major Version**
4. Add product **`LlamaSwift`** to the `LocalLLMChat` target

> The project.pbxproj already references this package. If Xcode resolves it automatically, you're done. If not, follow the steps above.

#### 3. Set your Development Team
1. Select the `LocalLLMChat` target in Xcode
2. Go to `Signing & Capabilities`
3. Set your Apple ID team

#### 4. Build & Run
- Select your iPhone as the run destination
- Press `Cmd+R`
- First build takes ~5 minutes (compiling llama.cpp)

#### 5. Download a Model
- In the app, tap **Models** tab
- Choose **Phi-3 Mini** (recommended) or **Gemma 2 2B** for smaller devices
- Tap **Download** (2-4 GB download)
- Once downloaded, tap **Load Model**
- Switch to **Chat** tab and start chatting!

---

## 🏗 Architecture

```
LocalLLMChat/
├── App/
│   └── LocalLLMChatApp.swift       # @main entry, ModelManager injection
├── Models/
│   ├── Message.swift               # Message, Conversation data models
│   └── LLMModel.swift              # Model catalog, download state
├── Views/
│   ├── ContentView.swift           # Tab navigation root
│   ├── ChatView.swift              # Chat UI, bubbles, input bar
│   └── ModelLibraryView.swift      # Model download/management UI
├── ViewModels/
│   └── ChatViewModel.swift         # Chat logic, conversation management
└── Services/
    ├── ModelManager.swift          # Download, load, inference orchestration
    ├── LlamaContext.swift          # Swift actor wrapping llama.cpp
    ├── LlamaBridge.h               # Objective-C++ header
    └── LlamaBridge.mm              # llama.cpp C++ ↔ ObjC bridge
```

### Data Flow
```
User Input → ChatViewModel → ModelManager → LlamaContext (actor)
                                                ↓
                                         LlamaBridge (ObjC++)
                                                ↓
                                         llama.cpp (C++)
                                                ↓
                                         Metal GPU (Apple Silicon)
                                                ↓
Streaming tokens ← ← ← ← ← ← ← ← ← ← ← ← ← ←
```

---

## ⚙️ Configuration

### Changing sampling parameters
Edit `LlamaBridge.mm`:
```cpp
llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.7f));  // Temperature
llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.9f, 1));  // Top-P
```

### Changing context length
Edit `LlamaBridge.mm`:
```cpp
ctxParams.n_ctx = 4096;  // Increase for longer conversations (uses more RAM)
```

### Adding a custom model
Add to `LLMModel.catalog` in `LLMModel.swift`:
```swift
LLMModel(
    id: "my-model",
    name: "My Custom Model",
    description: "...",
    sizeGB: 3.0,
    ramRequiredGB: 4.0,
    downloadURL: "https://huggingface.co/.../model.gguf",
    filename: "my-model.gguf",
    contextLength: 4096,
    recommended: false,
    tags: ["Custom"]
)
```

---

## 🔒 Privacy

- All model files stored in app's **Documents directory** on-device
- All inference runs **entirely on-device** using llama.cpp + Metal
- Conversation history stored in **UserDefaults** (local only)
- **Zero network requests** during inference
- No analytics, no telemetry, no tracking

---

## 🐛 Troubleshooting

**Build fails with "llama.h not found"**
→ Make sure you've added the llama.cpp Swift Package (Step 2 above)

**App crashes on model load**
→ The model needs more RAM than your device has. Try a smaller model (Gemma 2B or Phi-3 Mini)

**Very slow generation**
→ Make sure you're running on a real device (not simulator). Check that `n_gpu_layers = 99` is set in LlamaBridge.mm

**Download fails**
→ Check your internet connection. HuggingFace may be temporarily unavailable. Try again.

**"Module 'llama' not found"**
→ In Xcode: Product → Clean Build Folder, then rebuild

---

## 📄 License

MIT License. llama.cpp is MIT licensed. Individual models have their own licenses (check HuggingFace model cards).

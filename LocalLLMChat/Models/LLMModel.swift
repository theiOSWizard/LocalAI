import Foundation

struct LLMModel: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let description: String
    let sizeGB: Double
    let ramRequiredGB: Double
    let downloadURL: String
    let filename: String
    let contextLength: Int
    let recommended: Bool
    let tags: [String]
    
    var fileSizeString: String {
        String(format: "%.1f GB", sizeGB)
    }
    
    var ramString: String {
        String(format: "%.1f GB RAM", ramRequiredGB)
    }
    
    var isCompatible: Bool {
        let totalRAM = ProcessInfo.processInfo.physicalMemory
        let totalGB = Double(totalRAM) / 1_073_741_824
        return totalGB >= ramRequiredGB
    }
}

// MARK: - Available Models Catalog
extension LLMModel {
    static let catalog: [LLMModel] = [
        LLMModel(
            id: "phi3-mini-q4",
            name: "Phi-3 Mini 3.8B",
            description: "Microsoft's compact powerhouse. Excellent reasoning for its size. Great for all iPhones.",
            sizeGB: 2.18,
            ramRequiredGB: 3.0,
            downloadURL: "https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/Phi-3-mini-4k-instruct-q4.gguf",
            filename: "phi3-mini-q4.gguf",
            contextLength: 4096,
            recommended: true,
            tags: ["Fast", "Efficient", "All Devices"]
        ),
        LLMModel(
            id: "llama32-1b-q2",
            name: "Llama 3.2 1B",
            description: "Very small GGUF model that should fit better on smaller iPhones. Lower quality than larger models, but much easier to load.",
            sizeGB: 0.581,
            ramRequiredGB: 1.5,
            downloadURL: "https://huggingface.co/zkkdinx/Llama-3.2-1B-Instruct-Q2_K-GGUF/resolve/main/llama-3.2-1b-instruct-q2_k.gguf",

            filename: "llama32-1b-q2.gguf",
            contextLength: 8192,
            recommended: false,
            tags: ["Tiny", "581 MB", "GGUF"]
        ),
        LLMModel(
            id: "qwen35-0.8b-q5ks",
            name: "Qwen 3.5 0.8B",
            description: "Compact Qwen GGUF model with a good size-to-quality balance for smaller devices.",
            sizeGB: 0.569,
            ramRequiredGB: 1.5,
            downloadURL: "https://huggingface.co/unsloth/Qwen3.5-0.8B-GGUF/resolve/main/Qwen3.5-0.8B-Q5_K_S.gguf",
            filename: "qwen35-0.8b-q5ks.gguf",
            contextLength: 4096,
            recommended: true,
            tags: ["569 MB", "Compact", "GGUF"]
        ),
        LLMModel(
            id: "bonsai-8b",
            name: "Bonsai 8B",
            description: "Compact Bonsai GGUF model with a relatively small download size for an 8B-class model.",
            sizeGB: 1.16,
            ramRequiredGB: 3.0,
            downloadURL: "https://huggingface.co/prism-ml/Bonsai-8B-gguf/resolve/main/Bonsai-8B.gguf",
            filename: "bonsai-8b.gguf",
            contextLength: 4096,
            recommended: false,
            tags: ["1.16 GB", "GGUF", "Compact"]
        ),
        LLMModel(
            id: "gemma2-2b-q4",
            name: "Gemma 2 2B",
            description: "Google's Gemma 2 — tiny but surprisingly capable. Best for older devices.",
            sizeGB: 1.5,
            ramRequiredGB: 2.5,
            downloadURL: "https://huggingface.co/bartowski/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q4_K_M.gguf",
            filename: "gemma2-2b-q4.gguf",
            contextLength: 8192,
            recommended: false,
            tags: ["Tiny", "Low RAM", "All Devices"]
        ),
        
        LLMModel(
            id: "llama32-3b-q4",
            name: "Llama 3.2 3B",
            description: "Meta's latest efficient model. Well-balanced performance and speed.",
            sizeGB: 2.02,
            ramRequiredGB: 3.5,
            downloadURL: "https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF/resolve/main/Llama-3.2-3B-Instruct-Q4_K_M.gguf",
            filename: "llama32-3b-q4.gguf",
            contextLength: 8192,
            recommended: true,
            tags: ["Balanced", "Fast", "iPhone 12+"]
        ),
        LLMModel(
            id: "mistral-7b-q4",
            name: "Mistral 7B",
            description: "Powerful 7B model with great instruction following. Needs 6GB+ RAM.",
            sizeGB: 4.37,
            ramRequiredGB: 6.0,
            downloadURL: "https://huggingface.co/TheBloke/Mistral-7B-Instruct-v0.2-GGUF/resolve/main/mistral-7b-instruct-v0.2.Q4_K_M.gguf",
            filename: "mistral-7b-q4.gguf",
            contextLength: 8192,
            recommended: false,
            tags: ["Powerful", "iPhone Pro", "iPad"]
        ),
        LLMModel(
            id: "llama3-8b-q4",
            name: "Llama 3 8B",
            description: "Meta's flagship 8B — best quality but needs a capable device.",
            sizeGB: 4.92,
            ramRequiredGB: 7.0,
            downloadURL: "https://huggingface.co/bartowski/Meta-Llama-3-8B-Instruct-GGUF/resolve/main/Meta-Llama-3-8B-Instruct-Q4_K_M.gguf",
            filename: "llama3-8b-q4.gguf",
            contextLength: 8192,
            recommended: false,
            tags: ["High Quality", "iPhone 15 Pro", "iPad Pro"]
        )
    ]
}

enum ModelDownloadState: Equatable {
    case notDownloaded
    case downloading(progress: Double)
    case downloaded
    case loading
    case loaded
    case error(String)
}

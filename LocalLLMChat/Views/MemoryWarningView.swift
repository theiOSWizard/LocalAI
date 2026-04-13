import SwiftUI

/// Shown inline when loading a model that may be tight on RAM
struct MemoryWarningBanner: View {
    let model: LLMModel
    let availableGB: Double

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "memorychip")
                .foregroundStyle(.orange)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text("RAM may be tight")
                    .font(.caption.weight(.semibold))
                Text(String(format: "%.1f GB available, model needs %.1f GB",
                            availableGB, model.ramRequiredGB))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

/// Full-screen RAM warning sheet before heavy model loads
struct MemoryWarningSheet: View {
    let model: LLMModel
    let available: Double
    let onProceed: () -> Void
    let onCancel: () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.orange)
                    .padding(.top, 32)

                VStack(spacing: 12) {
                    Text("Low Available RAM")
                        .font(.title2.bold())

                    Text("**\(model.name)** requires approximately **\(model.ramString)** but only **\(String(format: "%.1f GB", available))** appears free.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Text("Loading may cause the app to be terminated by iOS. Close other apps first to free memory.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                VStack(spacing: 12) {
                    Button(action: {
                        onProceed()
                        dismiss()
                    }) {
                        Text("Load Anyway")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(action: {
                        onCancel()
                        dismiss()
                    }) {
                        Text("Cancel")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray6))
                            .foregroundStyle(.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 24)

                Spacer()
            }
            .navigationTitle("Memory Warning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { onCancel(); dismiss() }
                }
            }
        }
    }
}

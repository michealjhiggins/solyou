import SolyouCore
import SwiftUI

struct SupportResourcesView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView(animated: false)
            List {
                Section {
                    Text(SupportDirectory.disclaimer)
                        .font(.subheadline)
                        .foregroundStyle(Palette.ink.color)
                        .padding(.vertical, 4)
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section {
                    ForEach(SupportDirectory.services) { service in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(service.name)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Palette.ink.color)
                            Text(service.summary)
                                .font(.subheadline)
                                .foregroundStyle(Palette.muted.color)
                            HStack(spacing: 16) {
                                Link(service.phoneDisplay, destination: service.phoneURL)
                                Link("Website", destination: service.website)
                            }
                            .font(.subheadline.weight(.medium))
                            .tint(Palette.gold.color)
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Text("Australian services")
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Support")
        .navigationBarTitleDisplayMode(.inline)
    }
}

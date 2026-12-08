//
//  DataSourceView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct DataSourceView: View {

    let name: String
    let url: String

    var body: some View {

        if let sourceURL = URL(string: url) {

            Link(destination: sourceURL) {

                HStack(spacing: 6) {

                    Image(systemName: "info.circle")

                    Text("Source : \(name)")

                    Image(
                        systemName: "arrow.up.right"
                    )
                    .font(.caption2)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }
}

#Preview {
    DataSourceView(
        name: "NASA POWER",
        url: "https://power.larc.nasa.gov/"
    )
}

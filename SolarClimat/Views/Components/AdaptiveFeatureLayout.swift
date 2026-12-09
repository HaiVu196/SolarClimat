//
//  AdaptiveFeatureLayout.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI

struct AdaptiveFeatureLayout<
    Controls: View,
    Content: View
>: View {

    @Environment(\.dynamicTypeSize)
    private var dynamicTypeSize

    private let controls: Controls

    private let content: Content

    init(
        @ViewBuilder controls: () -> Controls,
        @ViewBuilder content: () -> Content
    ) {

        self.controls = controls()

        self.content = content()
    }

    var body: some View {

        GeometryReader { geometry in

            let isWide = geometry.size.width >= 820
                && !dynamicTypeSize.isAccessibilitySize

            let layout = isWide

                ? AnyLayout(
                    HStackLayout(
                        alignment: .top,
                        spacing: 24
                    )
                )

                : AnyLayout(
                    VStackLayout(
                        alignment: .leading,
                        spacing: 20
                    )
                )

            ScrollView {

                layout {

                    controls
                        .frame(
                            width: isWide ? 300 : nil
                        )
                        .frame(
                            maxWidth: isWide ? 300 : .infinity,
                            alignment: .leading
                        )

                    content
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                }
                .frame(
                    maxWidth: isWide ? 1120 : 700
                )
                .padding(16)
                .frame(
                    maxWidth: .infinity,
                    alignment: .center
                )
            }
        }
    }
}

//
//  FireSearchResult.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct FireSearchResult: Sendable {

    let detections: [FireDetection]

    let boundingBoxes: [BoundingBox]

    let queries: [FireQuery]

    var requestCount: Int {

        boundingBoxes.count * queries.count
    }

    var sources: [FireSource] {

        FireSource.allCases.filter { source in

            queries.contains {
                $0.source == source
            }
        }
    }
}

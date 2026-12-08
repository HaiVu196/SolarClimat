//
//  LoadState.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//

import Foundation

enum LoadState<Value> {

    case idle

    case loading

    case loaded(Value)

    case failed(String)
}

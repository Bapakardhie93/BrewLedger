//
//  BrewLedgerApp.swift
//  BrewLedger
//
//  Created by Bapakardhie Pacarnya Yaya on 29/05/26.
//

import SwiftUI

@main
struct BrewLedgerApp: App {

    @StateObject
    private var session =
        SessionManager()

    @StateObject
    private var heartbeat =
        HeartbeatViewModel()

    var body: some Scene {

        WindowGroup {

            Group {
                if session.isLoggedIn {

                    ContentView()

                } else {

                    LoginView()
                }
            }
            .environmentObject(
                session
            )
            .task(id: session.isLoggedIn) {
                guard session.isLoggedIn else { return }
                await heartbeat.run(session: session)
            }
        }
    }
}

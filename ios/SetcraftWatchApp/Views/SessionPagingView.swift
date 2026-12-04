import SwiftUI

struct SessionPagingView: View {
    @EnvironmentObject var workoutManager: WorkoutManager
    @State private var selectedTab: Int = 1 // Default to ExerciseDetailView
    @State private var showExerciseList: Bool = false
    
    var body: some View {
        Group {
            if let snapshot = workoutManager.snapshot, !snapshot.items.isEmpty {
                // Check if rest is active
                if let rest = workoutManager.rest, rest.isActive {
                    RestTimerView(rest: rest)
                } else {
                    TabView(selection: $selectedTab) {
                        ControlsView()
                            .tag(0)
                        
                        ExerciseDetailView(onOpenList: { showExerciseList = true })
                            .tag(1)
                        
                        MetricsView()
                            .tag(2)
                    }
                    .tabViewStyle(.page)
                    .sheet(isPresented: $showExerciseList) {
                        ExerciseListView(items: snapshot.items, activeIndex: workoutManager.activeItemIndex) { itemId in
                            showExerciseList = false
                            workoutManager.selectExercise(itemId: itemId)
                        }
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.system(size: 32))
                        .foregroundColor(Color(red: 0.4, green: 0.85, blue: 0.69))
                    Text("Ready to train")
                        .font(.headline)
                    // Tell people (and App Review) exactly how to begin:
                    // this companion app mirrors a workout started on iPhone.
                    Text("On iPhone, open Setcraft, go to Train and tap Start workout. Your sets, rest timer and heart rate appear here.")
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal)
                }
            }
        }
    }
}


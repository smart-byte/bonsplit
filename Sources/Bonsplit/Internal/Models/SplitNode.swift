import Foundation

/// Represents a pane with its computed bounds in normalized coordinates (0-1)
struct PaneBounds {
    let pane: PaneState
    var paneId: PaneID {
        pane.id
    }

    let bounds: CGRect
}

/// Recursive structure representing the split tree
/// - pane: A leaf node containing a single pane with tabs
/// - split: A branch node containing two children with a divider
indirect enum SplitNode: Identifiable, Equatable {
    case pane(PaneState)
    case split(SplitState)

    var id: UUID {
        switch self {
        case let .pane(state):
            state.id.id
        case let .split(state):
            state.id
        }
    }

    /// Find a pane by its ID
    func findPane(_ paneId: PaneID) -> PaneState? {
        switch self {
        case let .pane(state):
            state.id == paneId ? state : nil
        case let .split(state):
            state.first.findPane(paneId) ?? state.second.findPane(paneId)
        }
    }

    func findTab(_ tabId: TabID) -> (PaneState, Int)? {
        switch self {
        case let .pane(state):
            state.tabs.firstIndex { $0.id == tabId.id }.map { (state, $0) }
        case let .split(state):
            state.first.findTab(tabId) ?? state.second.findTab(tabId)
        }
    }

    var allPaneIds: [PaneID] {
        var ids: [PaneID] = []
        forEachPane { ids.append($0.id) }
        return ids
    }

    var allPanes: [PaneState] {
        var panes: [PaneState] = []
        forEachPane { panes.append($0) }
        return panes
    }

    private func forEachPane(_ visit: (PaneState) -> Void) {
        switch self {
        case let .pane(state):
            visit(state)
        case let .split(state):
            state.first.forEachPane(visit)
            state.second.forEachPane(visit)
        }
    }

    static func == (lhs: SplitNode, rhs: SplitNode) -> Bool {
        lhs.id == rhs.id
    }

    /// Compute normalized bounds (0-1) for all panes in the tree
    /// - Parameter availableRect: The rect available for this subtree (starts as unit rect)
    /// - Returns: Panes with their computed bounds in display order.
    func computePaneBounds(in availableRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)) -> [PaneBounds] {
        var result: [PaneBounds] = []
        appendBounds(in: availableRect, to: &result)
        return result
    }

    private func appendBounds(in availableRect: CGRect, to result: inout [PaneBounds]) {
        switch self {
        case let .pane(paneState):
            result.append(PaneBounds(pane: paneState, bounds: availableRect))

        case let .split(splitState):
            let dividerPos = splitState.dividerPosition
            let firstRect: CGRect
            let secondRect: CGRect

            switch splitState.orientation {
            case .horizontal: // Side-by-side: first=LEFT, second=RIGHT
                firstRect = CGRect(x: availableRect.minX, y: availableRect.minY,
                                   width: availableRect.width * dividerPos, height: availableRect.height)
                secondRect = CGRect(x: availableRect.minX + availableRect.width * dividerPos, y: availableRect.minY,
                                    width: availableRect.width * (1 - dividerPos), height: availableRect.height)
            case .vertical: // Stacked: first=TOP, second=BOTTOM
                firstRect = CGRect(x: availableRect.minX, y: availableRect.minY,
                                   width: availableRect.width, height: availableRect.height * dividerPos)
                secondRect = CGRect(x: availableRect.minX, y: availableRect.minY + availableRect.height * dividerPos,
                                    width: availableRect.width, height: availableRect.height * (1 - dividerPos))
            }

            splitState.first.appendBounds(in: firstRect, to: &result)
            splitState.second.appendBounds(in: secondRect, to: &result)
        }
    }
}

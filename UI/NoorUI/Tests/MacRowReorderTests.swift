import UIKit
import XCTest
@testable import NoorUI

@MainActor
final class MacRowReorderTests: XCTestCase {
    // MARK: Internal

    override func setUp() async throws {
        try await super.setUp()
        rows = Rows()
        let layout = UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped))
        list = UICollectionView(frame: CGRect(x: 0, y: 0, width: 400, height: 600), collectionViewLayout: layout)
        list.register(UICollectionViewListCell.self, forCellWithReuseIdentifier: "row")
        list.dataSource = rows
        window = UIWindow(frame: list.frame)
        window.addSubview(list)
        window.isHidden = false
        list.layoutIfNeeded()
    }

    override func tearDown() async throws {
        window.isHidden = true
        window = nil
        list = nil
        rows = nil
        try await super.tearDown()
    }

    func test_draggingARowPastTheNext_movesIt() throws {
        let sut = try install()

        try sut.begin(at: center(ofRow: 0))
        try sut.move(to: CGPoint(x: 0, y: center(ofRow: 1).y + 10))
        sut.end()

        XCTAssertEqual(rows.items, ["b", "a", "fixed"])
    }

    func test_draggingARowFarPastTheSection_putsItAtTheEnd() throws {
        let sut = try install()

        try sut.begin(at: center(ofRow: 0))
        sut.move(to: CGPoint(x: 0, y: 5000))
        sut.end()

        XCTAssertEqual(rows.items, ["b", "fixed", "a"])
    }

    func test_aRowThatCannotMove_stays() throws {
        let sut = try install()

        try sut.begin(at: center(ofRow: 2))
        try sut.move(to: center(ofRow: 0))
        sut.end()

        XCTAssertEqual(rows.items, ["a", "b", "fixed"])
    }

    func test_install_addsOneGesture() throws {
        _ = try install()
        _ = try install()

        XCTAssertEqual(list.gestureRecognizers?.filter { $0 is MacRowReorderGestureRecognizer }.count, 1)
    }

    // MARK: Private

    private var rows: Rows!
    private var list: UICollectionView!
    private var window: UIWindow!

    private func install() throws -> MacRowReorderGestureRecognizer {
        MacRowReorderGestureRecognizer.install(in: list)
        return try XCTUnwrap(list.gestureRecognizers?.compactMap { $0 as? MacRowReorderGestureRecognizer }.first)
    }

    private func center(ofRow row: Int) throws -> CGPoint {
        try XCTUnwrap(list.layoutAttributesForItem(at: IndexPath(item: row, section: 0))).center
    }
}

private final class Rows: NSObject, UICollectionViewDataSource {
    var items = ["a", "b", "fixed"]

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: "row", for: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, canMoveItemAt indexPath: IndexPath) -> Bool {
        items[indexPath.item] != "fixed"
    }

    func collectionView(_ collectionView: UICollectionView, moveItemAt source: IndexPath, to destination: IndexPath) {
        items.insert(items.remove(at: source.item), at: destination.item)
    }
}

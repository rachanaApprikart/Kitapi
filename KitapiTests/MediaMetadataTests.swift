import XCTest
@testable import Kitapi

final class MediaMetadataTests: XCTestCase {
    func testWildcardAndUnknownImageTypesKeepImageURL() throws {
        for (value, expected) in [("image/*", Mimetype.imageAny), ("image/avif", .unknown), ("application/x-future", .unknown)] {
            let data = try JSONSerialization.data(withJSONObject: image(mimetype: value))
            let result = try JSONDecoder().decode(ProfilePicture.self, from: data)
            XCTAssertEqual(result.mimetype, expected)
            XCTAssertEqual(result.url, "https://example.com/goal.png")
        }
    }

    func testKnownTypesStillDecodeAndEncodeWithTheirOriginalValues() throws {
        let knownTypes: [Mimetype] = [
            .imageAny, .imageJPEG, .imageJPG, .imagePNG, .imageWebP, .imageSVG,
            .videoMP4, .videoMPEG, .videoQuickTime, .videoXMSVideo, .videoWebM,
            .audioMPEG, .audioMP3, .audioWAV, .audioWAVE, .audioXWAV, .audioAAC,
            .audioM4A, .audioXM4A, .audioOGG, .audioWebM, .audioFLAC, .unknown
        ]
        for type in knownTypes {
            let data = try JSONEncoder().encode(type.rawValue)
            XCTAssertEqual(try JSONDecoder().decode(Mimetype.self, from: data), type)
            let encoded = try JSONEncoder().encode(type)
            XCTAssertEqual(try JSONDecoder().decode(String.self, from: encoded), type.rawValue)
        }
    }

    func testMissingAndNullMimeTypesRemainOptional() throws {
        for json in [#"{"url":"https://example.com/goal.png"}"#, #"{"url":"https://example.com/goal.png","mimetype":null}"#] {
            let result = try JSONDecoder().decode(ProfilePicture.self, from: Data(json.utf8))
            XCTAssertNil(result.mimetype)
            XCTAssertNotNil(result.url)
        }
    }

    func testInvalidMetadataTypesAreNotSilentlySwallowed() throws {
        let data = Data(#"{"mimetype":123}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(ProfilePicture.self, from: data)) { error in
            guard case DecodingError.typeMismatch = error else {
                return XCTFail("Expected a type mismatch, received \(error)")
            }
        }
    }

    func testGoalsResponseRetainsGiftAndMilestoneWithWildcardOrFutureMimeType() throws {
        for mimetype in ["image/*", "image/avif"] {
            let json: [String: Any] = [
                "success": true, "message": "Goals fetched successfully",
                "data": [
                    "child": ["id": "child-1", "name": "Test Child", "coinBalance": 20],
                    "goals": goals(mimetype: mimetype),
                    "pagination": ["limit": 100, "offset": 0, "total": 2, "totalPages": 1],
                    "filters": ["sortBy": "createdAt", "sortOrder": "ASC", "status": "all", "type": "all"]
                ]
            ]
            let data = try JSONSerialization.data(withJSONObject: json)
            let result = try JSONDecoder().decode(GetAllGoalResponse.self, from: data)
            XCTAssertTrue(result.success)
            XCTAssertEqual(result.data.goals.count, 2)
            XCTAssertEqual(result.data.goals[1].title, "Cycle")
            XCTAssertEqual(result.data.goals[1].image?.url, "https://example.com/goal.png")
        }
    }

    func testAnalyticsResponseRetainsCoinsCountsAndGoalsWithWildcardOrFutureMimeType() throws {
        for mimetype in ["image/*", "image/avif"] {
            let json: [String: Any] = [
                "success": true,
                "data": [
                    "childInfo": ["id": "child-1", "name": "Test Child", "profilePicture": NSNull()],
                    "coinStats": ["currentBalance": 20, "totalEarned": 40, "totalSpent": 20],
                    "choreCounts": ["completed": 5, "overdue": 0, "pending": 0, "rejected": 1, "total": 8, "upcoming": 2],
                    "chorePercentages": ["completed": 62.5, "overdue": 0, "pending": 0, "rejected": 12.5, "total": 8, "upcoming": 25],
                    "currentGoals": goals(mimetype: mimetype),
                    "recentTransactions": [],
                    "generatedAt": "2026-12-30T10:36:44.550Z"
                ]
            ]
            let data = try JSONSerialization.data(withJSONObject: json)
            let result = try JSONDecoder().decode(AnalyticsResponse.self, from: data)
            XCTAssertTrue(result.success)
            XCTAssertEqual(result.data.coinStats?.currentBalance, 20)
            XCTAssertEqual(result.data.choreCounts?.completed, 5)
            XCTAssertEqual(result.data.chorePercentages?.completed, 62.5)
            XCTAssertEqual(result.data.currentGoals.count, 2)
            XCTAssertEqual(result.data.currentGoals[1].image?.url, "https://example.com/goal.png")
        }
    }

    private func image(mimetype: String) -> [String: Any] {
        ["url": "https://example.com/goal.png", "mimetype": mimetype,
         "filename": "goal.png", "originalName": "goal.png", "size": 6175]
    }

    private func goals(mimetype: String) -> [[String: Any]] {
        [
            ["id": "milestone-1", "title": "100 Coins Milestone", "goalType": "milestone",
             "status": "pending", "image": NSNull(), "milestoneAmount": 100,
             "progressPercentage": 20, "progressDetails": ["currentCoins": 20, "targetCoins": 100, "coinsText": "20/100 Coins"]],
            ["id": "gift-1", "title": "Cycle", "goalType": "gift", "status": "pending",
             "image": image(mimetype: mimetype), "milestoneAmount": NSNull(), "progressPercentage": 33,
             "progressDetails": ["completedTasks": 1, "totalTasks": 3, "tasksText": "1/3 Chores"]]
        ]
    }
}

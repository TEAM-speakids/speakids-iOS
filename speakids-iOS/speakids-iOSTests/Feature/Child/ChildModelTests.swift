//
//  ChildModelTests.swift
//  speakids-iOSTests
//
//  Created by h2e on 12/27/26.
//

import Testing

@testable import speakids_iOS

struct ChildModelTests {
    private let jiwoo = ChildModel(id: 1, name: "김지우")
    private let hajun = ChildModel(id: 2, name: "이하준")

    @Test
    func findsChildByFullName() {
        #expect([jiwoo, hajun].mentioned(in: "김지우 밥 먹었어요") == [jiwoo])
    }

    @Test
    func findsChildByNameWithoutSurname() {
        #expect([jiwoo, hajun].mentioned(in: "지우가 밥을 먹었어요") == [jiwoo])
    }

    @Test
    func findsChildWhenNameIsSpaced() {
        #expect([jiwoo, hajun].mentioned(in: "지 우 밥 먹었어요") == [jiwoo])
    }

    @Test
    func returnsChildrenInSpokenOrder() {
        #expect([jiwoo, hajun].mentioned(in: "하준이랑 지우 같이 놀았어요") == [hajun, jiwoo])
    }

    @Test
    func returnsChildOnceWhenMentionedTwice() {
        #expect([jiwoo, hajun].mentioned(in: "지우 밥 먹고 지우 잤어요") == [jiwoo])
    }

    @Test
    func returnsNothingWhenNoChildIsMentioned() {
        #expect([jiwoo, hajun].mentioned(in: "오늘 날씨 좋아요").isEmpty)
    }

    @Test
    func returnsNothingWhenThereAreNoChildren() {
        #expect([ChildModel]().mentioned(in: "지우 밥 먹었어요").isEmpty)
    }

    @Test
    func ignoresNameWithoutSurnameWhenTwoChildrenShareIt() {
        let parkJiwoo = ChildModel(id: 3, name: "박지우")

        #expect([jiwoo, parkJiwoo].mentioned(in: "지우 밥 먹었어요").isEmpty)
        #expect([jiwoo, parkJiwoo].mentioned(in: "김지우 밥 먹었어요") == [jiwoo])
    }

    @Test
    func findsSimilarNameWhenOneJamoDiffers() {
        #expect([jiwoo, hajun].mentioned(in: "지오 밥 먹었어요") == [jiwoo])
        #expect([jiwoo, hajun].mentioned(in: "하춘이 잤어요") == [hajun])
    }

    @Test
    func ignoresNameThatDiffersTooMuch() {
        #expect([jiwoo, hajun].mentioned(in: "민수 밥 먹었어요").isEmpty)
    }

    @Test
    func prefersExactNameOverSimilarName() {
        #expect([jiwoo, hajun].mentioned(in: "지우랑 하춘이 놀았어요") == [jiwoo])
    }

    @Test
    func findsTwoCharacterNameOnlyByFullName() {
        let sol = ChildModel(id: 3, name: "이솔")

        #expect([sol].mentioned(in: "이솔 잤어요") == [sol])
        #expect([sol].mentioned(in: "솔이 잤어요").isEmpty)
    }

    @Test
    func addsCalledSuffixToHintsWhenNameEndsWithFinalConsonant() {
        #expect(hajun.recognitionHints == ["이하준", "이하준이", "하준", "하준이"])
    }

    @Test
    func keepsHintsAsNamesWhenNameEndsWithoutFinalConsonant() {
        #expect(jiwoo.recognitionHints == ["김지우", "지우"])
    }
}
